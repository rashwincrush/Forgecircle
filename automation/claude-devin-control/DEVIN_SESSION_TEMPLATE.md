# DEVIN SESSION TEMPLATE

Copy this template when creating a Devin session. Fill all fields before submission.

---

```
TASK_ID: QUEUE-N
SESSION_ID: SESSION-<N>-<attempt>
MODEL_PREFERENCE: Kimi 2.7 (if available in workspace; else report MODEL_SELECTION_BLOCKED)

TASK_DESCRIPTION:
<One paragraph: what to build, what constraints apply, what NOT to do>

ALLOWED_FILES:
- <list of files and globs Devin may read and edit>

FORBIDDEN_FILES:
- supabase/config.toml
- .env, .env.*, *.env
- supabase/migrations_legacy/**
- Any file not in ALLOWED_FILES

SOURCE_OF_TRUTH:
- Supabase MCP (live schema) for DB state
- Git log for migration history
- .devin/reviews/baseline_schema_recovery/ for prior evidence

STOP_CONDITIONS:
- [ ] Any error encountered twice without resolution → STOP and report
- [ ] Any attempt to write to FORBIDDEN_FILES → STOP immediately
- [ ] Any attempt to print secrets → STOP immediately
- [ ] Session exceeds 45 minutes → STOP and summarize
- [ ] DB mutation on remote/prod → STOP immediately

TEST_COMMANDS:
- <list all test commands Devin must run and pass>

FINAL_GATE_TAGS (all required before session is COMPLETE):
- [ ] BUILD_PASS
- [ ] LINT_PASS
- [ ] DB_VERIFIED (if DB work)
- [ ] CLAIMSAFETY_PASS
- [ ] NO_SECRETS_EXPOSED
- [ ] NO_PROD_MUTATION

CLAIMSAFETY_CHECKPOINT:
- List all claims made and evidence for each
- Flag any assumed, untested, or unknown items
```
