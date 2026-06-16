# E2E Workflow Auditing & Seeding Framework

## Executive Summary

This framework provides a systematic approach to discover, audit, and seed E2E test data with production-quality mock data. It prevents the misses encountered during the Alumni Standalone E2E seed refactoring by enforcing rigorous pre-flight validation at every level.

---

## Part 1: Misses from Current Seeding Session

### 1.1 Database Schema Misses

| Miss | Impact | Root Cause | Prevention |
|------|--------|------------|------------|
| **"My Company" duplicate** | Unique constraint violation | `ensure_employer_company()` function defaulted to "My Company" when `company_name` was null | Pre-flight audit: Check all default values in functions/triggers |
| **Job status constraint** | Check constraint violation | Used invalid status "open" instead of "active/closed/draft" | Schema validation: Enumerate all valid values before seeding |
| **Company name length** | Check constraint violation | `jobs.company_name` max 23 chars, seed data exceeded this | Column length audit: Check all VARCHAR/TEXT length constraints |
| **RLS blocking profile updates** | Authorization error | Attempted to set `is_approved` field which RLS blocks | RLS policy audit: Identify protected fields before seeding |
| **Trigger blocking company delete** | Operation not permitted | `sync_jobs_denorm_on_company_update` prevented company renames | Trigger dependency audit: Map all triggers before operations |

### 1.2 Workflow Dependency Misses

| Miss | Impact | Root Cause | Prevention |
|------|--------|------------|------------|
| **Auth users created on every run** | Duplicate users, non-idempotent | No fixed user pool, created new users each seed | Fixed user pool: Pre-create and verify Auth users |
| **Profile upsert bypassed** | No profile data seeded | RLS blocked all profile updates, no fallback | Fallback strategy: Have service-role bypass or skip gracefully |
| **Job seeding required employer context** | Insert failures | Jobs require authenticated employer session (RLS) | Context audit: Identify which tables require user context |
| **Email queue schema mismatch** | Event seeding blocked | `email_queue.recipient_email` vs expected column | Cross-table audit: Validate related table schemas |

### 1.3 Data Quality Misses

| Miss | Impact | Root Cause | Prevention |
|------|--------|------------|------------|
| **Generic company names** | Not production-realistic | Used "E2E TechCorp" without context | Contextual naming: Use domain-based, role-specific names |
| **No relationship context** | Hard to understand why data exists | Jobs, applications, alerts created without narrative | Narrative seeding: Document why each entity exists |
| **Missing field validations** | Invalid data inserted | Didn't validate all fields against schema | Field-level audit: Validate every field before insert |

---

## Part 2: Workflow Discovery Process

### 2.1 Hierarchy of Workflow Discovery

```
Feature (e.g., Jobs)
├── Module (e.g., Job Posting)
│   ├── Sub-feature (e.g., Create Job)
│   │   ├── Page (e.g., /jobs/create)
│   │   │   ├── Section (e.g., Job Details)
│   │   │   │   ├── Field (e.g., title)
│   │   │   │   ├── Field (e.g., description)
│   │   │   │   └── Field (e.g., company_name)
│   │   │   └── Section (e.g., Requirements)
│   │   │       └── Field (e.g., required_skills)
│   │   └── Action (e.g., Submit)
│   └── Sub-feature (e.g., Edit Job)
└── Module (e.g., Job Applications)
    └── ...
```

### 2.2 Discovery Checklist per Level

#### Feature Level
- [ ] What business problem does this feature solve?
- [ ] What user personas are involved?
- [ ] What are the core user journeys?
- [ ] What are the success metrics?

#### Module Level
- [ ] What database tables are involved?
- [ ] What API endpoints are used?
- [ ] What UI routes/pages exist?
- [ ] What are the module dependencies?

#### Sub-feature Level
- [ ] What is the specific user action?
- [ ] What are the preconditions?
- [ ] What are the postconditions?
- [ ] What are the edge cases?

#### Page Level
- [ ] What is the page URL/route?
- [ ] What components are rendered?
- [ ] What forms exist?
- [ ] What validations are enforced?

#### Field Level
- [ ] What is the field name in DB?
- [ ] What is the data type?
- [ ] What are the constraints (NOT NULL, UNIQUE, CHECK, FK)?
- [ ] What are the valid values (enum, regex)?
- [ ] What is the UI label?
- [ ] What validation rules exist in UI?
- [ ] Is the field protected by RLS?
- [ ] Does the field have a default value?
- [ ] Is the field computed/generated?

---

## Part 3: Prerequisite Audit Checklist

### 3.1 UI Prerequisites

Before seeding data for a workflow:

- [ ] **Route exists**: Page is accessible at expected URL
- [ ] **Auth required**: Identify if login is needed
- [ ] **Role required**: Identify which roles can access
- [ ] **Components rendered**: All form fields are visible
- [ ] **Validations working**: Client-side validations enforced
- [ ] **API endpoints**: Backend endpoints are reachable
- [ ] **Error handling**: Error states are handled gracefully

### 3.2 Backend Prerequisites

Before seeding data for a workflow:

- [ ] **Tables exist**: All required tables are created
- [ ] **Columns exist**: All required columns are present
- [ ] **Constraints defined**: All constraints are properly set
- [ ] **Indexes exist**: Performance indexes are in place
- [ ] **RLS policies**: Policies are defined and tested
- [ ] **Triggers defined**: Triggers are in place (documented)
- [ ] **Functions defined**: Functions are accessible
- [ ] **Foreign keys**: Referential integrity is enforced
- [ ] **Default values**: Defaults are appropriate for E2E
- [ ] **Enum values**: Valid values are documented

### 3.3 Data Prerequisites

Before seeding data for a workflow:

- [ ] **Auth users exist**: Required users are pre-created
- [ ] **Profiles exist**: User profiles are set up
- [ ] **Reference data**: Lookup tables are populated
- [ ] **Dependencies met**: Parent records exist before children
- [ ] **Unique constraints**: No conflicts with existing data
- [ ] **E2E run ID**: All records tagged with run ID for cleanup

---

## Part 4: Production-Quality Mock Data Standards

### 4.1 Data Context Requirements

Every seeded entity must answer:

1. **Who**: Which user persona created this?
2. **What**: What is this entity representing?
3. **When**: When was this created (relative timeline)?
4. **Where**: What context (location, company, group)?
5. **Why**: Why does this exist in the system?

### 4.2 Realism Standards

#### User Profiles
- **Names**: Realistic names matching role (e.g., "Rajesh Kumar" for alumni)
- **Emails**: Domain-appropriate emails (e.g., `alumni@iitm.ac.in`)
- **Companies**: Real company names or plausible E2E names
- **Locations**: Real Indian cities with context
- **Skills**: Industry-relevant skills
- **Experience**: Realistic years of experience

#### Jobs
- **Titles**: Real job titles (not "Test Job 1")
- **Companies**: Match employer profile company
- **Descriptions**: Multi-sentence, realistic descriptions
- **Requirements**: Specific, role-appropriate requirements
- **Salary**: Market-appropriate ranges in INR
- **Locations**: Real cities where jobs exist

#### Events
- **Titles**: Descriptive, event-appropriate
- **Descriptions**: What attendees will learn/do
- **Venues**: Real venue types or specific locations
- **Dates**: Realistic future/past dates
- **Tags**: Relevant categories

#### Groups
- **Names**: Descriptive, not generic
- **Descriptions**: Purpose of the group
- **Privacy**: Clearly public/private with rationale
- **Rules**: Group-specific rules if applicable

### 4.3 Relationship Standards

- **Parent-child**: Every child references valid parent
- **Many-to-many**: Junction tables properly populated
- **Timestamps**: Logical chronological order
- **Status flows**: Status transitions are valid
- **Ownership**: Clear ownership (created_by, posted_by)

### 4.4 Data Volume Standards

- **Minimum**: Seed enough for happy path
- **Maximum**: Don't overwhelm test environment
- **Variety**: Include different states (active, closed, pending)
- **Distribution**: Realistic distribution across users

---

## Part 5: Automated Schema Validation Workflow

### 5.1 Pre-Seed Validation Script

```typescript
// Schema validation before seeding
interface SchemaValidationResult {
  table: string;
  column: string;
  issues: string[];
  severity: 'error' | 'warning' | 'info';
}

async function validateSchemaForWorkflow(workflow: string): Promise<SchemaValidationResult[]> {
  const results: SchemaValidationResult[] = [];
  
  // 1. Check table exists
  // 2. Check columns exist
  // 3. Check constraints
  // 4. Check RLS policies
  // 5. Check triggers
  // 6. Check functions
  // 7. Check enum values
  // 8. Check foreign keys
  
  return results;
}
```

### 5.2 Validation Steps

1. **Table Existence**
   ```sql
   SELECT table_name FROM information_schema.tables 
   WHERE table_schema = 'public' AND table_name = ?;
   ```

2. **Column Existence & Types**
   ```sql
   SELECT column_name, data_type, is_nullable, column_default
   FROM information_schema.columns
   WHERE table_name = ?;
   ```

3. **Constraints**
   ```sql
   SELECT conname, contype, pg_get_constraintdef(oid)
   FROM pg_constraint
   WHERE conrelid = 'public.tablename'::regclass;
   ```

4. **Check Constraints (Valid Values)**
   ```sql
   SELECT pg_get_constraintdef(oid)
   FROM pg_constraint
   WHERE conrelid = 'public.jobs'::regclass AND contype = 'c';
   ```

5. **RLS Policies**
   ```sql
   SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
   FROM pg_policies
   WHERE tablename = ?;
   ```

6. **Triggers**
   ```sql
   SELECT trigger_name, event_manipulation, event_object_table, action_statement
   FROM information_schema.triggers
   WHERE event_object_table = ?;
   ```

7. **Foreign Keys**
   ```sql
   SELECT
     tc.table_name, kcu.column_name,
     ccu.table_name AS foreign_table_name,
     ccu.column_name AS foreign_column_name
   FROM information_schema.table_constraints AS tc
   JOIN information_schema.key_column_usage AS kcu
     ON tc.constraint_name = kcu.constraint_name
   JOIN information_schema.constraint_column_usage AS ccu
     ON ccu.constraint_name = tc.constraint_name
   WHERE tc.constraint_type = 'FOREIGN KEY' AND tc.table_name = ?;
   ```

### 5.3 Validation Report Format

```json
{
  "workflow": "jobs_lifecycle",
  "validation_date": "2026-06-05T10:00:00Z",
  "status": "passed",
  "tables_validated": ["jobs", "job_applications", "job_alerts"],
  "issues": [],
  "warnings": [
    {
      "table": "job_alerts",
      "column": "criteria",
      "message": "JSONB column structure not validated",
      "severity": "warning"
    }
  ],
  "recommendations": [
    "Document job_alerts.criteria JSON schema",
    "Add check constraint for job status values"
  ]
}
```

---

## Part 6: Workflow Auditor Tool

### 6.1 Auditor Architecture

```
┌─────────────────────────────────────────────────────────┐
│              Workflow Auditor Tool                       │
├─────────────────────────────────────────────────────────┤
│  1. Discovery Layer                                     │
│     - Scan routes (frontend/src/)                       │
│     - Scan components (frontend/src/components/)        │
│     - Scan database schema (Supabase)                   │
│     - Scan API endpoints (backend/)                     │
├─────────────────────────────────────────────────────────┤
│  2. Mapping Layer                                       │
│     - Map routes to pages                              │
│     - Map pages to components                          │
│     - Map components to forms                           │
│     - Map forms to database tables                      │
├─────────────────────────────────────────────────────────┤
│  3. Validation Layer                                   │
│     - Validate field mappings                          │
│     - Validate constraints                             │
│     - Validate RLS policies                            │
│     - Validate triggers                                 │
├─────────────────────────────────────────────────────────┤
│  4. Reporting Layer                                    │
│     - Generate audit report                            │
│     - Identify gaps                                    │
│     - Recommend fixes                                  │
└─────────────────────────────────────────────────────────┘
```

### 6.2 Auditor Output

```markdown
# Workflow Audit Report: Jobs Lifecycle

## Discovery Summary
- **Routes Found**: 5 (/jobs, /jobs/create, /jobs/:id, /jobs/:id/edit, /jobs/:id/apply)
- **Pages Found**: 5
- **Components Found**: 12
- **Database Tables**: 3 (jobs, job_applications, job_alerts)

## Field Mapping
| UI Field | DB Column | Table | Data Type | Constraints | Validated |
|----------|-----------|-------|-----------|-------------|-----------|
| Job Title | title | jobs | text | NOT NULL | ✅ |
| Company | company_name | jobs | varchar(255) | NOT NULL, max 23 | ⚠️ |
| Description | description | jobs | text | NOT NULL | ✅ |
| Status | status | jobs | varchar(20) | CHECK (active,closed,draft) | ✅ |

## Issues Found
1. **company_name length mismatch**: UI allows 255 chars, DB limits to 23
2. **Missing field**: UI has "work_mode" but DB has "job_type"
3. **RLS Policy**: Jobs table has RLS that blocks service-role inserts

## Recommendations
1. Fix company_name length constraint or add UI validation
2. Align field naming between UI and DB
3. Use authenticated employer context for job inserts
```

---

## Part 7: Step-by-Step Seeding Process

### Phase 1: Discovery (Before Any Code)

1. **Identify Workflow**
   - Name the workflow (e.g., "Jobs Lifecycle")
   - List user personas involved
   - Define success criteria

2. **Map UI Flow**
   - Walk through the UI manually
   - Document each page/route
   - Document each form/field
   - Document validations

3. **Map Database Schema**
   - List all tables involved
   - List all columns with types
   - Document all constraints
   - Document RLS policies
   - Document triggers/functions

4. **Map API Endpoints**
   - List all endpoints used
   - Document request/response schemas
   - Document authentication requirements

### Phase 2: Audit (Before Seeding)

1. **Run Schema Validation**
   - Execute automated schema validator
   - Review all issues
   - Fix critical issues before proceeding

2. **Run Prerequisite Check**
   - Verify Auth users exist
   - Verify profiles exist
   - Verify reference data exists
   - Verify dependencies are met

3. **Run Context Validation**
   - Verify employer has company_name
   - Verify student has graduation_year
   - Verify alumni has verification_status

### Phase 3: Seed Design (Before Coding)

1. **Design Data Narrative**
   - Write story for each entity
   - Document relationships
   - Document timeline

2. **Design Mock Data**
   - Create realistic data per standards
   - Ensure all constraints satisfied
   - Tag with e2e_run_id

3. **Design Seed Order**
   - Topological sort by dependencies
   - Handle circular dependencies
   - Plan for idempotency

### Phase 4: Implementation (Coding)

1. **Implement Seed Functions**
   - One function per entity type
   - Use upsert for idempotency
   - Add detailed logging
   - Add error handling

2. **Implement Context Switching**
   - Use authenticated context where needed
   - Use service role where allowed
   - Document why each approach used

3. **Implement Validation**
   - Pre-flight checks before inserts
   - Post-flight verification after inserts
   - Rollback on failure

### Phase 5: Verification (After Seeding)

1. **Run Data Verification**
   - Count records per table
   - Verify relationships
   - Verify constraints

2. **Run UI Verification**
   - Login as each persona
   - Navigate to seeded data
   - Verify display correctness

3. **Run Cleanup Verification**
   - Test cleanup by e2e_run_id
   - Verify no orphaned records
   - Verify no constraint violations

---

## Part 8: Prevention Checklist

### Before Seeding Any Workflow

- [ ] Schema audit completed and passed
- [ ] Prerequisite audit completed and passed
- [ ] Field mapping documented
- [ ] Constraints documented
- [ ] RLS policies documented
- [ ] Triggers documented
- [ ] Data narrative written
- [ ] Mock data designed
- [ ] Seed order planned
- [ ] Idempotency strategy defined
- [ ] Cleanup strategy defined

### During Seeding

- [ ] Using authenticated context where required
- [ ] Using service role only where allowed
- [ ] All fields validated before insert
- [ ] All constraints satisfied
- [ ] All relationships valid
- [ ] e2e_run_id on all records
- [ ] Detailed logging enabled
- [ ] Error handling in place

### After Seeding

- [ ] Data verification passed
- [ ] UI verification passed
- [ ] Cleanup verification passed
- [ ] Audit report generated
- [ ] Lessons learned documented

---

## Part 9: Tool Recommendations

### Schema Audit Tools
- **Supabase CLI**: `supabase db diff` for schema changes
- **pgAdmin**: Visual schema inspection
- **Custom MCP tools**: Use Supabase MCP for schema queries

### Data Seeding Tools
- **TS-node**: For TypeScript seed scripts
- **Supabase Client**: For direct DB operations
- **Supabase Admin API**: For Auth user management

### Validation Tools
- **Custom schema validator**: As defined in Part 5
- **Workflow auditor**: As defined in Part 6
- **Playwright**: For UI verification

---

## Part 10: Lessons Learned from Alumni Standalone

### What Went Wrong

1. **Assumed schema without validation**
   - Didn't check constraints before seeding
   - Didn't validate enum values
   - Didn't check column lengths

2. **Assumed service role bypasses everything**
   - RLS blocked profile updates even with service role
   - Needed authenticated context for jobs

3. **Didn't account for triggers**
   - Triggers created "My Company" automatically
   - Triggers blocked company deletions

4. **Didn't have fixed user pool**
   - Created new Auth users each run
   - Non-idempotent, caused conflicts

### What We Fixed

1. **Fixed Auth user pool**
   - Pre-created 11 fixed users
   - Seed only verifies existence

2. **Fixed schema validation**
   - Added pre-flight checks
   - Validated constraints before insert

3. **Fixed context switching**
   - Use authenticated employer for jobs
   - Use service role for admin operations

4. **Fixed trigger handling**
   - Documented all triggers
   - Dropped problematic triggers
   - Will recreate with fixes

### What We Should Do Next

1. **Implement automated schema validator**
2. **Implement workflow auditor tool**
3. **Document all workflows systematically**
4. **Create seed data narrative library**
5. **Add pre-flight validation to all seed scripts**

---

## Appendix: Quick Reference

### Common Constraint Types

| Type | SQL Example | Validation Method |
|------|--------------|-------------------|
| NOT NULL | `column_name text NOT NULL` | Check for null values |
| UNIQUE | `UNIQUE (column_name)` | Check for duplicates |
| CHECK | `CHECK (status IN ('active','closed'))` | Enumerate valid values |
| FOREIGN KEY | `REFERENCES parent_table(id)` | Verify parent exists |
| VARCHAR LENGTH | `VARCHAR(23)` | Check string length |

### Common RLS Issues

| Issue | Symptom | Solution |
|-------|---------|----------|
| Protected fields | "Cannot change approval fields" | Use separate admin SQL/RPC |
| Row ownership | "No rows returned" | Use authenticated context |
| Policy blocks all | "Permission denied" | Check policy definition |

### Common Trigger Issues

| Issue | Symptom | Solution |
|-------|---------|----------|
| Auto-creation | Duplicate entries | Disable or modify trigger |
| Blocking updates | "Cannot update" | Drop or modify trigger |
| Circular dependency | Stack overflow | Refactor trigger logic |

---

**Document Version**: 1.0  
**Last Updated**: 2026-06-05  
**Maintained By**: E2E Testing Team
