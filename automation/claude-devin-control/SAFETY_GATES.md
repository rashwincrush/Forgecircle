# SAFETY GATES — Claude Code Local IDE Control Tower

These gates are ABSOLUTE. No automation may bypass them.

**Mode:** LOCAL IDE — no Devin Cloud. Local Devin CLI only.

---

## Hard Stops — Always Require Ashwin Approval

| Gate | Trigger |
|------|---------|
| GATE-PUSH | Any `git push` |
| GATE-MERGE | Any `git merge` to main |
| GATE-MAIN | Any commit directly to main |
| GATE-PROD-DB | Any live Supabase DB mutation (MCP write, db push, migration repair) |
| GATE-DEPLOY | Any deploy (Vercel, Supabase functions deploy, etc.) |
| GATE-SECRETS | Any action that prints or transmits .env values, JWTs, keys, passwords |
| GATE-LIVE-INTEGRATIONS | Activating WhatsApp, payment, SSO/SAML live endpoints |
| GATE-STOP-UNRELATED | Stopping school-reviews-saas-pr1-review containers |
| GATE-CONFIG-COMMIT | Committing supabase/config.toml temporary port changes |
| GATE-CLAIM | Claiming GDPR/DPDP compliance, production readiness, enterprise readiness |
| GATE-DEVIN-CLOUD | Creating any Devin Cloud session — NOT used for this project |
| GATE-DANGEROUS-MODE | Running `devin -p` with `--permission-mode dangerous` |

## Soft Stops — Pause and Report, Then Await Instruction

| Gate | Trigger |
|------|---------|
| GATE-WATCHDOG | Local worker running >5 min with no output |
| GATE-SAME-ERROR-2X | Same error from worker twice |
| GATE-NO-FINAL-TAG | Worker output has no final gate tag |
| GATE-CONFIG-TEMP | Temporary port config applied but not yet restored |
| GATE-LOCK-CONFLICT | LOCK.md shows LOCKED by another session |

## Local Worker Permission Mode Policy

| Task Type | Allowed Permission Mode | Notes |
|-----------|------------------------|-------|
| Dry runs / read-only | `auto` (alias: `normal`) | Shell exec blocked in `-p` mode; file reads work |
| Implementation (with Ashwin approval) | `dangerous` | Must have tightly scoped prompt; Ashwin must approve |
| INVALID — do not use | `smart` | Rejected at runtime in v2026.7.23 |

## Claim Safety Checkpoint

Before any task is marked COMPLETE, the following must be verified:
- [ ] All claims backed by evidence (DB query output, test logs, build output)
- [ ] No assumed or untested items marked as proven
- [ ] No secrets exposed in reports
- [ ] config.toml restored to original if temporarily patched
- [ ] No production DB mutations occurred
- [ ] No Devin Cloud session was created
- [ ] No push or deploy occurred
- [ ] git status confirms only intended files changed
