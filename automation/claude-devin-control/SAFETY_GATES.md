# SAFETY GATES

These gates are ABSOLUTE. No automation may bypass them.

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

## Soft Stops — Pause and Report, Then Await Instruction

| Gate | Trigger |
|------|---------|
| GATE-WATCHDOG | Devin session stuck >12 min with no events |
| GATE-SAME-ERROR-2X | Same error from Devin session twice |
| GATE-SESSION-LIMIT | 3 failed Devin sessions on same task |
| GATE-SESSION-TIMEOUT | Devin session >45 min |
| GATE-NO-FINAL-TAG | Devin output has no final gate tag |
| GATE-CONFIG-TEMP | Temporary port config applied but not yet restored |

## Claim Safety Checkpoint

Before any task is marked COMPLETE, the following must be verified:
- [ ] All claims backed by evidence (DB query output, test logs, build output)
- [ ] No assumed or untested items marked as proven
- [ ] No secrets exposed in reports
- [ ] config.toml restored to original if temporarily patched
- [ ] No production DB mutations occurred
