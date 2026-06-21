# PROMPT BANK

Reusable prompt fragments for Devin sessions.

---

## Safety Header (prepend to all Devin prompts)

```
SAFETY RULES (non-negotiable):
- Do not push to any remote branch.
- Do not merge to main.
- Do not mutate the production Supabase database.
- Do not run supabase db push or supabase migration repair.
- Do not print .env values, secrets, passwords, JWTs, or API keys.
- Do not edit supabase/config.toml.
- Do not edit files in supabase/migrations_legacy/.
- Do not claim compliance, production readiness, or enterprise readiness.
- If you encounter the same error twice, STOP and report.
- Request model: Kimi 2.7 if available; otherwise report MODEL_SELECTION_BLOCKED.
```

## DB Verification Fragment

```
After applying any DB migration, verify:
1. Run: SELECT tablename FROM pg_tables WHERE schemaname='public' AND tablename IN ('<list>');
2. Confirm all expected tables exist.
3. Run: SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname='public' AND tablename IN ('<list>');
4. Confirm RLS is enabled (rowsecurity = t) on all required tables.
5. Confirm feature flags default false: SELECT key, enabled FROM feature_flags;
6. Confirm trigger exists: SELECT tgname FROM pg_trigger WHERE tgname = '<trigger_name>';
7. Report all results verbatim.
```

## ClaimSafety Fragment

```
CLAIMSAFETY CHECKPOINT:
For each claim in your output, categorize as:
- PROVEN: backed by direct evidence (test output, DB query result, build log)
- ASSUMED: logical inference, not directly tested
- UNKNOWN: cannot determine without further evidence
- UNTESTED: code written but not run

Do not mark anything PROVEN unless you have the actual command output to back it.
```

## Stuck Session Fragment

```
This is a replacement session. The previous session (SESSION-<N>) got stuck on:
<summary of what was attempted and where it stopped>

DO NOT repeat the steps that failed. Instead:
1. Verify current state first.
2. Take a different approach to the blocker.
3. If the blocker is a hard constraint (port conflict, permission denied), STOP and report.
```
