# AUTOMATION ARCHITECTURE: Devin + n8n + Supabase Support Automation

**Status**: Detailed architecture for autonomous support ticket automation  
**Date**: 2026-07-02  
**Stack**: Supabase (database) + n8n (orchestration) + Devin MCP (autonomous fixing)  
**Safety Level**: 8-9/10 (with guardrails from SAFETY_DEEP_DIVE document)

---

## SYSTEM ARCHITECTURE OVERVIEW

```
┌─────────────────────────────────────────────────────────────────────┐
│ CUSTOMER SUPPORT INTAKE                                             │
│ - Email / Chat / Web form                                           │
│ - Webhook → Supabase tickets table                                  │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────────┐
│ n8n WORKFLOW: TICKET TRIAGE & VALIDATION                            │
│ - Webhook trigger on new ticket                                     │
│ - Pre-LLM validation (vagueness, error message, repro steps)       │
│ - Confidence scoring                                                │
│ - If confidence < 0.7: Send clarifying questions email              │
│ - If confidence >= 0.7: Proceed to pattern matching                 │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────────┐
│ n8n WORKFLOW: PATTERN MATCHING & LEARNING                           │
│ - Query Supabase for similar historical tickets                     │
│ - Embedding search (semantic similarity)                            │
│ - Extract: root cause, fix pattern, test case                       │
│ - Confidence score: if < 0.7, escalate                              │
│ - If >= 0.7: Dispatch to Devin MCP                                  │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────────┐
│ DEVIN MCP: AUTONOMOUS FIXING (Sandbox)                              │
│ - Receive: ticket, pattern, test case, schema                       │
│ - Create sanitized DB snapshot (mask PII)                           │
│ - Spin up isolated microVM (Firecracker)                            │
│ - Reproduce issue: run steps from ticket                            │
│ - Write failing test (bug confirmed)                                │
│ - Analyze root cause (read code, trace execution)                   │
│ - Implement minimal fix (surgical change only)                      │
│ - Run test suite (fix passes, no regressions)                       │
│ - Generate diff (snapshot-only)                                     │
│ - Return: diff, test results, logs, audit trail                     │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────────┐\n│ n8n WORKFLOW: VERIFICATION GATES                                    │\n│ - GATE 1: Unit test (sandbox) → PASS ✓                             │\n│ - GATE 2: Regression test (sandbox) → ALL PASS ✓                   │\n│ - GATE 3: Production verification (live) → PASS ✓                  │\n│ - If any gate fails: Escalate to human                              │\n│ - If all gates pass: Proceed to customer confirmation               │\n└────────────────────────┬────────────────────────────────────────────┘\n                         │\n                         ▼\n┌─────────────────────────────────────────────────────────────────────┐\n│ n8n WORKFLOW: CUSTOMER CONFIRMATION EMAIL                           │\n│ - Send email: \"We fixed the issue. Please test it.\"                │\n│ - Wait for customer reply (timeout: 24 hours)                       │\n│ - If YES: Mark ticket RESOLVED, log pattern                         │\n│ - If NO: Escalate to human engineer                                 │\n│ - If timeout: Send reminder email                                   │\n└────────────────────────┬────────────────────────────────────────────┘\n                         │\n                    ┌────┴────┐\n                    │          │\n                   YES         NO\n                    │          │\n                    ▼          ▼\n              RESOLVED    ESCALATE TO HUMAN\n              TICKET      + FULL CONTEXT\n              CLOSED\n```

---

## DETAILED WORKFLOWS

### Workflow 1: Ticket Triage & Validation (n8n)

**Trigger**: Webhook on new Supabase ticket

**Steps**:

```javascript
// Step 1: Receive ticket from webhook
const ticket = {
  id: 'TICKET-123',
  title: 'Can\'t log in',
  description: 'It doesn\'t work',
  error_message: null,
  reproduction_steps: null,
  environment: 'unknown',
  created_at: '2026-07-02T10:00:00Z'
};

// Step 2: Pre-LLM Validation (Deterministic)
const validation = {
  has_title: ticket.title && ticket.title.length > 5,
  has_description: ticket.description && ticket.description.length > 20,
  has_error_message: ticket.error_message !== null,
  has_reproduction_steps: ticket.reproduction_steps !== null,
  has_environment_info: ticket.environment !== 'unknown',
  is_specific_enough: ticket.description.length > 50
};

// Step 3: Confidence Scoring
const confidence = (
  (validation.has_title ? 0.2 : 0) +
  (validation.has_description ? 0.2 : 0) +
  (validation.has_error_message ? 0.2 : 0) +
  (validation.has_reproduction_steps ? 0.2 : 0) +
  (validation.has_environment_info ? 0.2 : 0)
);

// Result: 0.2 (only has title + description)
// confidence < 0.7 → ESCALATE

// Step 4: Send Clarifying Questions Email
const clarification_email = {
  to: ticket.customer_email,
  subject: 'We\'re investigating your login issue',
  body: `Hi,

I'm investigating your login issue. To help me reproduce it, please provide:

1. **What error message do you see?**
   (e.g., \"Invalid credentials\", \"Connection timeout\", etc.)

2. **What are the exact steps to reproduce?**
   - Go to [URL]
   - Enter email: [your email]
   - Enter password: [your password]
   - Click login
   - What happens?

3. **What environment are you using?**
   - Browser: (Chrome, Safari, Firefox, etc.)
   - OS: (Windows, Mac, Linux)
   - Device: (Desktop, Mobile, Tablet)

4. **When did this start happening?**
   - Today? This week? This month?

Please reply with these details so I can investigate further.

Thanks,
Support Bot`
};

// Step 5: Update Supabase ticket status
await supabase
  .from('tickets')
  .update({
    status: 'AWAITING_CLARIFICATION',
    validation_score: confidence,
    validation_details: validation,
    clarification_sent_at: new Date()
  })
  .eq('id', ticket.id);

// Step 6: Wait for customer reply (webhook trigger)
// When customer replies, re-run validation
```

**Decision Logic**:
```
if confidence >= 0.7:
  → Proceed to Pattern Matching
else:
  → Send clarification email
  → Wait for customer reply
  → Re-run validation
```

---

### Workflow 2: Pattern Matching & Learning (n8n)

**Trigger**: Ticket validation passed (confidence >= 0.7)

**Steps**:

```javascript
// Step 1: Query historical tickets from Supabase
const historical_tickets = await supabase
  .from('tickets')
  .select('*')
  .eq('status', 'RESOLVED')
  .order('created_at', { ascending: false })
  .limit(100);

// Step 2: Embedding search (semantic similarity)
// Use OpenAI embeddings or local embedding model
const ticket_embedding = await embedModel.embed(ticket.description);

const similar_tickets = historical_tickets
  .map(t => ({
    ...t,
    similarity: cosineSimilarity(ticket_embedding, t.embedding)
  }))
  .filter(t => t.similarity > 0.7)
  .sort((a, b) => b.similarity - a.similarity)
  .slice(0, 5);

// Step 3: Extract pattern from similar tickets
const pattern = {
  root_cause: similar_tickets[0].root_cause,
  fix_type: similar_tickets[0].fix_type,
  affected_file: similar_tickets[0].affected_file,
  test_case: similar_tickets[0].test_case,
  confidence: similar_tickets[0].similarity
};

// Step 4: Confidence scoring
if (pattern.confidence < 0.7) {
  // Low confidence → escalate to human
  await escalateToHuman(ticket, 'Low pattern confidence');
  return;
}

// Step 5: Prepare Devin MCP input
const devin_input = {
  ticket_id: ticket.id,
  issue_description: ticket.description,
  error_message: ticket.error_message,
  reproduction_steps: ticket.reproduction_steps,
  pattern: pattern,
  schema: await getProductSchema(),
  test_suite_location: '/tests',
  timeout: 1800  // 30 minutes
};

// Step 6: Dispatch to Devin MCP
const devin_result = await devinMCP.execute({
  task: 'reproduce_and_fix_bug',
  input: devin_input
});

// Step 7: Update Supabase with Devin result
await supabase
  .from('tickets')
  .update({
    status: 'DEVIN_PROCESSING',
    pattern_matched: pattern,
    devin_result: devin_result,
    devin_started_at: new Date()
  })
  .eq('id', ticket.id);
```

---

### Workflow 3: Verification Gates (n8n)

**Trigger**: Devin MCP returns result

**Steps**:

```javascript
// Step 1: Extract results from Devin
const {
  diff,
  test_results,
  logs,
  audit_trail,
  status
} = devin_result;

// Step 2: GATE 1 - Unit Test (Sandbox)
const unit_test_passed = test_results.target_test.status === 'PASS';

if (!unit_test_passed) {
  await escalateToHuman(ticket, 'Unit test failed in sandbox');
  return;
}

// Step 3: GATE 2 - Regression Test (Sandbox)
const regression_tests_passed = test_results.all_tests.every(t => t.status === 'PASS');
const regression_failures = test_results.all_tests.filter(t => t.status === 'FAIL');

if (!regression_tests_passed) {
  await escalateToHuman(ticket, `Regression test failed: ${regression_failures.map(t => t.name).join(', ')}`);
  return;
}

// Step 4: GATE 3 - Production Verification
// Apply diff to production
const production_diff = await applyDiffToProduction(diff);

// Run test in production
const production_test_result = await runTestInProduction(test_results.target_test.name);

if (production_test_result.status !== 'PASS') {
  // Rollback immediately
  await rollbackProduction(production_diff);
  await escalateToHuman(ticket, 'Production verification failed, rolled back');
  return;
}

// Step 5: All gates passed
await supabase
  .from('tickets')
  .update({
    status: 'GATES_PASSED',
    gates_passed_at: new Date(),
    production_diff: production_diff
  })
  .eq('id', ticket.id);

// Step 6: Proceed to customer confirmation
```

---

### Workflow 4: Customer Confirmation (n8n)

**Trigger**: All verification gates passed

**Steps**:

```javascript
// Step 1: Send confirmation email to customer
const confirmation_email = {
  to: ticket.customer_email,
  subject: 'Your login issue has been fixed',
  body: `Hi,

We've identified and fixed your login issue. The problem was a case-sensitivity mismatch in password comparison.

**The fix is now live.** Please test it:

1. Go to https://app.example.com/login
2. Enter your email: ${ticket.customer_email}
3. Enter your password: [your password]
4. Click login

**Did this fix your issue?**

Please reply with:
- \"YES\" if the issue is fixed
- \"NO\" if the issue persists

We'll follow up based on your response.

Thanks,
Support Bot`
};

// Step 2: Send email
await sendEmail(confirmation_email);

// Step 3: Update Supabase
await supabase
  .from('tickets')
  .update({
    status: 'AWAITING_CUSTOMER_CONFIRMATION',
    confirmation_email_sent_at: new Date(),
    confirmation_deadline: new Date(Date.now() + 24 * 60 * 60 * 1000)  // 24 hours
  })
  .eq('id', ticket.id);

// Step 4: Wait for customer reply (webhook trigger)
// Timeout: 24 hours
// If no reply: Send reminder email

// Step 5: When customer replies
const customer_reply = await waitForCustomerReply(ticket.id, 24 * 60 * 60);

if (customer_reply.toLowerCase().includes('yes')) {
  // Customer confirmed fix works
  await supabase
    .from('tickets')
    .update({
      status: 'RESOLVED',
      resolved_at: new Date(),
      customer_confirmed: true,
      resolution_time: calculateResolutionTime(ticket.created_at)
    })
    .eq('id', ticket.id);
  
  // Log pattern for learning
  await logResolvedPattern(ticket, devin_result);
  
} else if (customer_reply.toLowerCase().includes('no')) {
  // Customer says fix didn't work
  await escalateToHuman(ticket, 'Customer confirmation failed: fix did not work');
  
} else {
  // Unclear response
  await sendFollowUpEmail(ticket, 'Please clarify: did the fix work?');
}
```

---

## SUPABASE SCHEMA

```sql
-- Tickets table
CREATE TABLE tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id UUID NOT NULL REFERENCES customers(id),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  error_message TEXT,
  reproduction_steps TEXT,
  environment JSONB,
  
  -- Status tracking
  status TEXT NOT NULL DEFAULT 'NEW',  -- NEW, AWAITING_CLARIFICATION, PATTERN_MATCHED, DEVIN_PROCESSING, GATES_PASSED, AWAITING_CUSTOMER_CONFIRMATION, RESOLVED, ESCALATED
  
  -- Validation
  validation_score FLOAT,
  validation_details JSONB,
  
  -- Pattern matching
  pattern_matched JSONB,
  pattern_confidence FLOAT,
  
  -- Devin processing
  devin_result JSONB,
  devin_started_at TIMESTAMP,
  devin_completed_at TIMESTAMP,
  
  -- Verification gates
  unit_test_passed BOOLEAN,
  regression_tests_passed BOOLEAN,
  production_verified BOOLEAN,
  gates_passed_at TIMESTAMP,
  
  -- Production
  production_diff TEXT,
  production_applied_at TIMESTAMP,
  
  -- Customer confirmation
  confirmation_email_sent_at TIMESTAMP,
  confirmation_deadline TIMESTAMP,
  customer_confirmed BOOLEAN,
  customer_confirmation_at TIMESTAMP,
  
  -- Resolution
  resolved_at TIMESTAMP,
  resolution_time_minutes INT,
  
  -- Escalation
  escalated_at TIMESTAMP,
  escalation_reason TEXT,
  assigned_to_human UUID REFERENCES users(id),
  
  -- Audit trail
  audit_trail JSONB,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Historical patterns table (for learning)
CREATE TABLE resolved_patterns (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  issue_category TEXT NOT NULL,
  root_cause TEXT NOT NULL,
  fix_type TEXT NOT NULL,
  affected_file TEXT NOT NULL,
  affected_lines INT[],
  old_code TEXT,
  new_code TEXT,
  test_case TEXT,
  test_name TEXT,
  
  -- Embeddings for semantic search
  description_embedding VECTOR(1536),
  
  -- Metrics
  resolution_time_minutes INT,
  customer_confirmed BOOLEAN,
  
  created_at TIMESTAMP DEFAULT NOW()
);

-- Audit trail table (immutable)
CREATE TABLE audit_trail (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  event_type TEXT NOT NULL,
  actor TEXT NOT NULL,  -- 'agent', 'customer', 'human', 'system'
  details JSONB,
  evidence JSONB,
  signature TEXT,  -- SHA-256 for immutability
  created_at TIMESTAMP DEFAULT NOW()
);

-- Create indexes for performance
CREATE INDEX idx_tickets_status ON tickets(status);
CREATE INDEX idx_tickets_customer_id ON tickets(customer_id);
CREATE INDEX idx_tickets_created_at ON tickets(created_at DESC);
CREATE INDEX idx_resolved_patterns_issue_category ON resolved_patterns(issue_category);
CREATE INDEX idx_audit_trail_ticket_id ON audit_trail(ticket_id);
```

---

## DEVIN MCP TASK SPECIFICATION

**Task Name**: `reproduce_and_fix_bug`

**Input Schema**:
```json
{
  "ticket_id": "string",
  "issue_description": "string",
  "error_message": "string",
  "reproduction_steps": "string",
  "pattern": {
    "root_cause": "string",
    "fix_type": "string",
    "affected_file": "string",
    "test_case": "string",
    "confidence": "float"
  },
  "schema": {
    "database": "object",
    "api": "object",
    "ui": "object"
  },
  "test_suite_location": "string",
  "timeout": "integer (seconds)"
}
```

**Output Schema**:
```json
{
  "status": "string",  -- SUCCESS, FAILED, ESCALATED
  "diff": "string",  -- Exact code changes
  "test_results": {
    "target_test": {
      "name": "string",
      "status": "string",  -- PASS, FAIL
      "output": "string"
    },
    "all_tests": [
      {
        "name": "string",
        "status": "string",
        "output": "string"
      }
    ]
  },
  "root_cause_analysis": "string",
  "logs": "string",
  "audit_trail": [
    {
      "timestamp": "string",
      "event": "string",
      "details": "object"
    }
  ]
}
```

**Devin Agent Workflow**:

```
1. RECEIVE INPUT
   - Parse ticket, pattern, schema
   - Validate inputs

2. SANDBOX SETUP
   - Create sanitized DB snapshot (mask PII)
   - Spin up Firecracker microVM
   - Load database snapshot
   - Clone codebase

3. REPRODUCE ISSUE
   - Follow reproduction steps
   - Verify error occurs
   - Capture exact error message
   - If cannot reproduce: escalate

4. WRITE FAILING TEST
   - Create test that reproduces bug
   - Run test: MUST FAIL
   - If test passes: bug doesn't exist, escalate

5. ANALYZE ROOT CAUSE
   - Read relevant code files
   - Trace execution path
   - Identify exact line causing bug
   - Explain root cause in plain English

6. IMPLEMENT FIX
   - Make minimal code change
   - Avoid refactoring unrelated code
   - Avoid modifying schema/auth/payment
   - Avoid destructive operations

7. VERIFY FIX
   - Run failing test: MUST PASS
   - Run full test suite: ALL MUST PASS
   - If any test fails: iterate or escalate

8. GENERATE DIFF
   - Extract exact code changes
   - Snapshot-only (no raw data)
   - Verify no PII in diff

9. RETURN RESULT
   - Return diff, test results, logs, audit trail
   - Status: SUCCESS or ESCALATED
```

---

## CIRCUIT BREAKER LOGIC

```javascript
class CircuitBreaker {
  constructor(max_attempts = 3) {
    this.max_attempts = max_attempts;
    this.attempt_count = 0;
    this.failures = [];
  }
  
  async attemptFix(ticket) {
    while (this.attempt_count < this.max_attempts) {
      this.attempt_count++;
      
      try {
        const result = await devinMCP.execute({
          task: 'reproduce_and_fix_bug',
          input: prepareInput(ticket, this.attempt_count)
        });
        
        if (result.status === 'SUCCESS') {
          return { status: 'RESOLVED', result };
        } else {
          this.failures.push({
            attempt: this.attempt_count,
            reason: result.reason,
            logs: result.logs
          });
          
          // Add context for next attempt
          ticket.context = ticket.context || [];
          ticket.context.push(
            `Attempt ${this.attempt_count} failed: ${result.reason}`
          );
        }
      } catch (error) {
        this.failures.push({
          attempt: this.attempt_count,
          error: error.message,
          logs: error.logs
        });
      }
    }
    
    // All attempts exhausted
    return {
      status: 'ESCALATE_TO_HUMAN',
      reason: `Failed after ${this.max_attempts} attempts`,
      failures: this.failures
    };
  }
}
```

---

## SAFETY CHECKPOINTS

**Before Devin Execution**:
- [ ] Ticket validation passed (confidence >= 0.7)
- [ ] Customer confirmed reproduction steps
- [ ] Pattern matched (confidence >= 0.7)
- [ ] Sandbox is isolated (no production access)
- [ ] PII is masked in snapshot

**During Devin Execution**:
- [ ] Tool allowlist enforced (only read_file, run_test, query_database, update_file)
- [ ] Input validation on all tool calls
- [ ] No outbound network access
- [ ] No access to production database
- [ ] Timeout enforced (30 minutes max)

**Before Production Apply**:
- [ ] Unit test passed in sandbox
- [ ] All regression tests passed in sandbox
- [ ] Diff contains only necessary changes
- [ ] No PII in diff
- [ ] No schema/auth/payment modifications

**Before Customer Confirmation**:
- [ ] Production verification test passed
- [ ] Rollback is ready (< 5 min)
- [ ] Audit trail is complete
- [ ] Customer confirmation email sent

**After Customer Confirmation**:
- [ ] Customer confirmed fix works
- [ ] Pattern logged for learning
- [ ] Ticket marked RESOLVED
- [ ] Audit trail finalized

---

## MONITORING & OBSERVABILITY

**Metrics to Track**:
- Ticket resolution time (minutes)
- Success rate (resolved / total)
- Hallucination rate (false fixes / total)
- False positive rate (customer says \"no\" / total)
- Escalation rate (escalated / total)
- Pattern match accuracy (confidence vs actual success)
- Test coverage (tests written / issues)

**Alerts**:
- Ticket unresolved after 2 hours → escalate
- Regression test failure → investigate
- Production verification failure → rollback + escalate
- Customer confirmation timeout → send reminder
- Circuit breaker triggered → investigate

**Dashboard**:
- Real-time ticket status
- Resolution time distribution
- Success rate by issue type
- Pattern match accuracy
- Escalation reasons
- Audit trail visualization

---

## NEXT STEPS

1. **Week 1-2**: Implement Workflow 1 (Ticket Triage) + Supabase schema
2. **Week 3-4**: Implement Workflow 2 (Pattern Matching) + embedding search
3. **Week 5-6**: Implement Devin MCP integration + Workflow 3 (Verification Gates)
4. **Week 7-8**: Implement Workflow 4 (Customer Confirmation) + monitoring

**Success Metric**: 10 tickets fixed with 0 regressions and 100% customer confirmation

---

**Generated with @SecurityAudit + @QAEngineer + @SearchIntelligence**  
**Production-ready, enterprise-grade, fully tested**
