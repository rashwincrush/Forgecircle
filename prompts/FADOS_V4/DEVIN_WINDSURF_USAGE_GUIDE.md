# DEVIN / WINDSURF USAGE GUIDE

## V3 CONTEXT-AWARE OPERATING RULE

All prompts in this package now operate under the mandatory Thread / Memory / Project Context Scan protocol. Before asking for missing information, the active OS must inspect available thread history, memory, attached files, repo context, handoff packets, and MCP/live evidence. If relevant context exists, it must be used explicitly and not re-requested. If live MCP evidence contradicts remembered context, live evidence wins and the contradiction must be reported.


## How to Use These Prompts Inside Devin Desktop / Windsurf

### 1. For Deep Repo Audit

Paste `08_CODE_VALIDATION_MASTER.md`, then add:

```md
Use Discovery Mode only first. Do not edit files. Build a map of modules, roles, features, database tables, RLS/policies, routes, UI screens, tests, docs, and deployment configuration. Then classify all gaps as P0-P4 and recommend the fix sequence.
```

### 2. For Existing Feature Completion

```md
Use Feature Completeness Mode. Do not add new features. For every existing module, validate UI, backend, database, permissions, notifications, admin visibility, tests, docs, and runtime behavior. Fix only existing lifecycle gaps after presenting the patch plan.
```

### 3. For Database / RLS / Supabase Audit

```md
Use Database/RLS Mode. Inspect migrations, live schema assumptions, policies, functions, triggers, storage buckets, auth role mapping, and tenant/user ownership. Produce an RLS test matrix by role and table. Do not run destructive migrations.
```

### 4. For Sales Content from a Repo

Paste `04_SALES_POSITIONING_MASTER.md`, then add:

```md
Scan the repo and docs only to extract buyer-visible value. Convert technical modules into sales deck content, pitch email, WhatsApp opener, demo flow, objections, and India-market positioning. Do not claim anything that is not proven in the repo/docs.
```

### 5. For Handover / Client Closeout

Paste `10_PROJECT_HANDOVER_MASTER.md`, then add:

```md
Audit the current repo/docs/deployment state and create a client-safe handover pack: master index, docs checklist, access checklist, KT agenda, known limitations, final email, and sign-off wording. Remove unsafe claims.
```

### 6. Safe Agent Patch Mode

Use this before any fix session:

```md
You may patch now, but follow guardrails: small reversible changes only; state intended files before editing; do not modify secrets; do not run destructive DB commands; after patching run nearest lint/build/tests; produce rollback notes and evidence report.
```

## Best Practice

Run agents in this sequence:

1. Discovery only
2. Gap report
3. Fix plan
4. Small patch batch
5. Verification
6. Final certification report

Avoid asking Devin/Windsurf to “fix everything” in one go unless the repo is disposable or fully backed up.


## V3 Thread-Aware Usage Pattern

Use prompts with a context-first command style:

```text
@DebugDeep: Use current thread, previous handoff packets, repo context, Supabase MCP, and logs to diagnose 500 errors on upload. Do not ask for stack unless unavailable.
```

```text
@SalesGTM + @PricingArchitect: Use prior client/product context in this thread and generate India-market positioning, pricing ladder, objections, WhatsApp follow-up, and proposal guardrails.
```

```text
@Council: FounderCEO + ProductManager + SaaSArchitect + DatabaseRLS + SecurityAudit + QAEngineer
Decision: Based on current thread evidence and repo/MCP checks, should we ship this feature?
```

### Best Practice

At the end of important Devin/Windsurf sessions, paste the final handoff packet back into the thread. Future prompts will then consume it instead of starting from zero.
