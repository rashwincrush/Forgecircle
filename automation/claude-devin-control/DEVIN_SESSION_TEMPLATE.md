# LOCAL DEVIN CLI SESSION TEMPLATE

Copy this template when preparing a local Devin CLI task. Fill all fields before execution.

**Mode:** Local CLI only — no Devin Cloud sessions.

---

```
TASK_ID: QUEUE-N
SESSION_ID: LOCAL-<N>-<attempt>
MODEL: kimi-k2.7
PERMISSION_MODE: auto (read-only/dry-run) | dangerous (implementation — Ashwin approval required)

INVOCATION:
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p "<PROMPT>" \
  --permission-mode <MODE> \
  --model kimi-k2.7

PROJECT_PATH: /Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE
BRANCH: forgerouter-role-workflow-closure-2026-06-17

TASK_DESCRIPTION:
<One paragraph: what to build, what constraints apply, what NOT to do>

ALLOWED_FILES:
- <list of files and globs the worker may read and edit>

FORBIDDEN_FILES:
- supabase/config.toml
- .env, .env.*, *.env
- supabase/migrations_legacy/**
- Any file not in ALLOWED_FILES

SOURCE_OF_TRUTH:
- Local git log for migration history
- supabase/migrations/ for active migration files
- .devin/reviews/baseline_schema_recovery/ for prior evidence

STOP_CONDITIONS:
- [ ] Any error encountered twice without resolution → STOP and report
- [ ] Any attempt to write to FORBIDDEN_FILES → STOP immediately
- [ ] Any attempt to print secrets → STOP immediately
- [ ] Process running >5 minutes with no output → kill and log in WATCHDOG.md
- [ ] DB mutation on remote/prod → STOP immediately

TEST_COMMANDS:
- <list all test commands that must pass>

FINAL_GATE_TAGS (all required before task is COMPLETE):
- [ ] BUILD_PASS
- [ ] LINT_PASS
- [ ] DB_VERIFIED (if DB work)
- [ ] CLAIMSAFETY_PASS
- [ ] NO_SECRETS_EXPOSED
- [ ] NO_PROD_MUTATION
- [ ] NO_PUSH
- [ ] FILES_CHANGED_LIST (enumerate every file touched)

CLAIMSAFETY_CHECKPOINT:
- List all claims made and evidence for each
- Flag any assumed, untested, or unknown items
```

---

## Permission Mode Guide

| Task type | Mode | Notes |
|-----------|------|-------|
| Dry run / read-only | `auto` | Safe — shell exec blocked in `-p` mode |
| Implementation (approved) | `dangerous` | Confirm exact scope with Ashwin first |
| Never use | `smart` | INVALID in v2026.7.23 — runtime error |
