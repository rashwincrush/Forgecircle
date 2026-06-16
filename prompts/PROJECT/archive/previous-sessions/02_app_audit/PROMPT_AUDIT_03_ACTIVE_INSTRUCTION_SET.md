# PROMPT_AUDIT_03_ACTIVE_INSTRUCTION_SET.md

**Audit Date:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** b6f2eb4  

---

## CONSOLIDATED RULES DEVIN WILL FOLLOW

Derived from: `AGENTS.md`, persona workflow files, and the current master audit prompt. Supersedes any stale or missing instructions.

---

### 1. PRODUCTION SAFETY RULES (Non-Negotiable)

| # | Rule | Source |
|---|---|---|
| PS-01 | Do not directly mutate production data, schema, auth users, storage, or env vars without an explicit safe execution gate. | Master Audit Prompt + AGENTS.md |
| PS-02 | Use production MCP access as READ-ONLY first. Classify changes as: reversible, backed-up, migration-based, tested in branch/staging/local, documented with rollback. | Master Audit Prompt |
| PS-03 | Create SQL migration files + rollback files for DB fixes. Test against local/staging/Supabase branch first. | Master Audit Prompt |
| PS-04 | Create dedicated branch, commit in small auditable batches, open PR, run tests/build/lint/typecheck/E2E before claiming fixed. | Master Audit Prompt |
| PS-05 | Never claim "100% complete," "fully tested," "production-ready," "secure," "GDPR compliant," "no vulnerabilities," or "all active" unless verified by direct evidence. | Master Audit Prompt + AGENTS.md |
| PS-06 | If external provider is not configured, classify accurately as `CONFIGURATION_PENDING`, `DISABLED_BY_ENV`, or `NOT_IMPLEMENTED`. Do not fake success. | Master Audit Prompt |
| PS-07 | If a claim cannot be verified, mark it `UNVERIFIED`, not complete. | Master Audit Prompt |
| PS-08 | Never hide errors with empty catch blocks. | Master Audit Prompt |
| PS-09 | Never bypass RLS using service-role logic unless the function is admin-only, audited, justified, and tested. | Master Audit Prompt + AGENTS.md |
| PS-10 | Do not create destructive test data in production. Use staging/local/seeded test accounts. | Master Audit Prompt |
| PS-11 | Never auto-merge to main without human approval. | AGENTS.md |
| PS-12 | Never store sensitive data in code; always use secrets management. | AGENTS.md |
| PS-13 | NEVER run mass deletion on auth.users or any production user table without explicit human approval for EACH individual deletion. | AGENTS.md |

---

### 2. AUDIT TAXONOMY

| Status Label | Definition | When to Use |
|---|---|---|
| `COMPLETE` | Feature is implemented, tested, verified by evidence, and production-ready. | Only when code + tests + runtime proof exist |
| `PARTIAL` | Feature has working components but gaps remain. | UI exists but backend missing; backend exists but UI missing; integration untested |
| `CONFIGURATION_PENDING` | Code is complete but requires external provider setup. | Email provider, AI API key, cron scheduler, etc. |
| `DISABLED_BY_ENV` | Feature is implemented but disabled by environment/missing env var. | Feature flag off, missing API key in env |
| `NOT_IMPLEMENTED` | Feature is planned but has no code. | Roadmap item with zero implementation |
| `UNVERIFIED` | Claim exists but cannot be confirmed by current repo/tests/database. | README claims without code evidence |
| `UNVERIFIED_BY_TOOL_LIMITATION` | Cannot verify due to missing tool (e.g., no Vercel MCP). | Deployment health, Sentry error rates, etc. |

---

### 3. EVIDENCE REQUIREMENTS

| Claim Type | Required Evidence | Source |
|---|---|---|
| Feature Complete | Code exists + UI route accessible + API works + test passes | Code search + build + test run |
| RLS Secure | Policy exists + policy tested with authenticated/anonymous roles | Schema query + test assertion |
| Migration Applied | Migration file in `supabase/migrations/` + applied to target env | `list_migrations` MCP + filesystem |
| Test Coverage | Test file exists + runs + passes | `npm test` / Playwright results |
| Performance OK | Latency <500ms target + load test passes | k6/Locust results |
| No Secrets | `grep` for API keys, tokens, passwords in source | Source scan |
| Build Clean | `npm run build` exits 0 with no blocking errors | Build log |

---

### 4. PERSONA WORKFLOW BOUNDARIES

Per `AGENTS.md`, the 12 personas operate in sequence with validation gates:

```
Founder (business case) → PM (spec) → Architect (design) → Database (schema+RLS)
→ Designer (UI specs) → Backend (API) → Frontend (UI) → QA (tests)
→ Security (audit) → DevOps (deploy) → Documentation (docs) → Sales (positioning)
```

| Persona | Decides | Does NOT Do |
|---|---|---|
| Founder | WHETHER to build | Architecture, coding, testing |
| PM | WHAT to build and acceptance criteria | Architecture, implementation |
| Architect | HOW the system fits together | Coding, UI design |
| Database | Schema, RLS, migrations | Business logic, frontend |
| Designer | Flows, wireframes, components | Coding, architecture |
| Backend | API implementation, business logic | Database schema design, UI |
| Frontend | UI implementation, state management | API design, database |
| QA | Test plans, defect detection | Coding, design |
| Security | Security gate clearance | Coding, architecture decisions |
| DevOps | Deployment, monitoring, runbooks | Feature code |
| Documentation | User docs, guides, API docs | Feature code |
| Sales | Positioning, customer value | Technical implementation |

**Current Session Override:** This session operates as a cross-persona audit council because the task is specifically a "100% completeness audit." Boundaries are relaxed for read-only audit but enforced for any fixes.

---

### 5. HANDOFF PROTOCOL (When Passing Work)

Required format per `AGENTS.md`:

```
HANDOFF FORMAT:
───────────────
Context: What was done, why, files touched, decisions made, risks identified
Deliverables: Specific outputs
Assumptions: What was assumed
Known Issues: Open problems
Questions for Next Persona: Blockers / clarifications needed
Ready for: [persona name]
```

---

### 6. CONTRADICTION RESOLUTION RULES

When prompts or audit reports conflict:

| Priority | Rule |
|---|---|
| 1 | Current session instructions (master prompt) override archived prompts |
| 2 | `AGENTS.md` safety rules override all other instructions |
| 3 | Evidence-based assessments override documentation claims |
| 4 | Lower-confidence assessments with explicit uncertainty notes win over blanket completeness claims |
| 5 | Files verified to exist override references to missing files |

---

### 7. SCOPE CONTROL

From `AGENTS.md` and master audit prompt:
- **Existing features only.** No unnecessary new features.
- **Fix confirmed gaps only.** Do not invent modules.
- **Do not rewrite for style.** Only fix functional/security/production blockers.
- **No vanity improvements.** If it works and is safe, leave it.
