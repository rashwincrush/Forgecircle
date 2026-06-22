# PROMPT BANK — Claude Code Local IDE Control Tower

Reusable prompt fragments for local Devin CLI sessions.
**Mode:** Local CLI only — `devin -p "..." --permission-mode <mode> --model <model>`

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
- Report all final gate tags before stopping.
```

---

## Local CLI Invocation Reference

### Read-only / dry-run tasks:
```bash
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p "<prompt>" \
  --permission-mode auto \
  --model kimi-k2.7
```

### Implementation tasks (requires Ashwin approval):
```bash
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p "<prompt>" \
  --permission-mode dangerous \
  --model kimi-k2.7
```

### Long prompts (>500 chars) — use prompt-file with -p:
```bash
echo "your long prompt" > /tmp/devin_prompt.txt
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p --prompt-file /tmp/devin_prompt.txt \
  --permission-mode auto \
  --model kimi-k2.7
rm /tmp/devin_prompt.txt
```

---

## Validated Models (local, 2026-06-22)

| Model | Use case |
|-------|----------|
| `kimi-k2.7` | **Default for this project** (Ashwin preference; locally available) |
| `kimi-k2.6` | Previous Kimi version |
| `claude-sonnet-4.6` | Claude Sonnet (fast, capable) |
| `claude-opus-4.8` | Claude Opus (most capable Claude) |
| `swe-1.6` | Software engineering specialist |
| `swe-1.6-fast` | Software engineering, faster |
| `deepseek-v4-pro` | Alternative coding model |
| `adaptive` | Let Devin choose model |

**Note on permission modes:** Valid values are `auto` (alias: `normal`) and `dangerous`.
The value `smart` is documented in help text but is INVALID at runtime in v2026.7.23.

---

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

---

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

---

## Stuck Worker Fragment

```
Previous attempt got stuck on:
<summary of what was attempted and where it stopped>

DO NOT repeat the steps that failed. Instead:
1. Verify current state first (git status, ls of affected files).
2. Take a different approach to the blocker.
3. If the blocker is a hard constraint (port conflict, permission denied, schema mismatch), STOP and report.
```
