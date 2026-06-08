
# 17 - DEEP SECURITY + DEBUG PLAYBOOK

## V3 CONTEXT-AWARE OPERATING RULE

All prompts in this package now operate under the mandatory Thread / Memory / Project Context Scan protocol. Before asking for missing information, the active OS must inspect available thread history, memory, attached files, repo context, handoff packets, and MCP/live evidence. If relevant context exists, it must be used explicitly and not re-requested. If live MCP evidence contradicts remembered context, live evidence wins and the contradiction must be reported.


## Purpose

This file combines deep debugging, incident response, security review, and live telemetry into one high-intensity playbook for Devin/Windsurf.

## When to Use

Use for:

- production errors
- 500/403/401/timeout
- file upload failures
- broken login/session
- RLS/tenant leaks
- payment/webhook issues
- suspicious access
- secrets/PII risk
- performance regression
- release blocker

## Execution Flow

1. Freeze symptom.
2. Identify severity.
3. Collect live evidence via MCP where available.
4. Build hypothesis tree.
5. Falsify hypotheses quickly.
6. Mitigate first if production is bleeding.
7. Find root cause.
8. Patch minimally.
9. Validate via tests + telemetry.
10. Add prevention: regression test, monitor, doc.

## Security Debug Cross-Checks

For any bug fix, ask:

- Does the fix weaken authentication?
- Does it widen RLS policies?
- Does it expose tenant/user data?
- Does it log secrets or PII?
- Does it skip validation to make flow work?
- Does it hide the error rather than fix it?
- Does it create a new abuse path?

## Production Debug Output

```md
# Production Debug + Security Report

## Severity
## Affected Users
## Evidence Chain
## Hypothesis Tree
## Root Cause
## Security Impact
## Minimal Fix
## Tests
## Rollback
## Monitoring
## Postmortem Actions
```


## V3 THREAD + MCP PREDICTIVE DEBUGGING ADD-ON

When a task involves a live bug, production issue, UX drop-off, failed upload, login problem, missing data, slow page, security concern, or revenue-impacting failure, combine thread history with live tools:

1. **Thread timeline:** What changed recently? Deploys, RLS edits, feature launches, customer reports, prior similar failures.
2. **Live logs/traces:** Query Datadog/Sentry/Vercel/Supabase logs for the exact time window and affected endpoint/user/session.
3. **Behavior analytics:** Query PostHog for drop-offs, session replay, rage clicks, failed events, feature flag exposure.
4. **Database/RLS:** Check policies, storage buckets, table permissions, functions, triggers, migrations, indexes, and role mapping.
5. **Repo/code path:** Trace UI → API/edge function → DB/storage → auth → response handling.
6. **Regression proof:** Compare recent commits/deploys against the first observed failure time.
7. **Fix discipline:** Patch only the proven root cause, add regression test/logging, run validation, and produce rollback notes.

Never debug from code alone when thread history or live MCP evidence is available.
