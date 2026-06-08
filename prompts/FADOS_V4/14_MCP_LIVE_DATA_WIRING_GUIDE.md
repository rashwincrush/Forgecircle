
# 14 - MCP LIVE DATA WIRING GUIDE

## V3 CONTEXT-AWARE OPERATING RULE

All prompts in this package now operate under the mandatory Thread / Memory / Project Context Scan protocol. Before asking for missing information, the active OS must inspect available thread history, memory, attached files, repo context, handoff packets, and MCP/live evidence. If relevant context exists, it must be used explicitly and not re-requested. If live MCP evidence contradicts remembered context, live evidence wins and the contradiction must be reported.


## Purpose

This file converts the MCP registry from a reference document into active operating instructions for the 13 master prompts.

## Primary Activation Map

| Prompt | MCP Activation | Primary Evidence |
|---|---|---|
| 02 Product Design / UIUX | `@UIUXAudit` | PostHog events/funnels, Datadog frontend errors/performance, browser preview |
| 03 Product Architecture | `@DatabaseAudit`, `@PerfTrace`, `@ReleaseReadiness` | Supabase schema/RLS/storage, Datadog metrics/logs, CI/deploy state |
| 08 Code Validation / Debug | `@DebugDeep`, `@DatabaseAudit`, `@SecurityAudit` | Datadog logs/traces/metrics, PostHog behavior, Supabase DB/storage/RLS |
| 09 Operations Strategy | `@IncidentCommander`, `@AutomationArchitect` | logs, metrics, workflows, operational evidence |
| 10 Handover | `@ReleaseReadiness` | deploy state, test results, monitoring, documentation evidence |
| 12 Credibility Audit | `@ClaimVerifier` | source files, runtime evidence, MCP telemetry, contradictions |

## MCP Query Playbooks

### @DebugDeep

1. Search Datadog logs for exact error, route, service, status code.
2. Analyze logs to group top stack traces and frequency.
3. Search Datadog events for deploys/config changes in same time window.
4. Pull metrics/traces for latency, throughput, CPU/memory, error rate.
5. Query PostHog user events leading to the error.
6. Query Supabase/storage/RLS if the issue touches auth, DB, upload, or permissions.
7. Inspect repo and recent changes.
8. Produce root cause + minimal fix + validation + rollback.

### @DatabaseAudit

1. Identify tables, functions, triggers, migrations, storage buckets.
2. Check role matrix and expected actions.
3. Use Supabase MCP/direct SQL to verify actual schema/policies.
4. Test SELECT/INSERT/UPDATE/DELETE per role where safe.
5. Identify missing policies, broad policies, tenant leaks, storage mismatch.
6. Produce remediation plan with rollback.

### @UIUXAudit

1. Query PostHog for funnel start/completion/drop-off.
2. Query person-events for failed journeys.
3. Check feature flags and segment exposure.
4. Query Datadog frontend errors/performance for same route/time.
5. Inspect UI visually and through browser preview.
6. Produce friction diagnosis and premium redesign plan.

## Fallback Rule

If MCP is not available, output must say:

```md
MCP status: Not available / not configured in this session.
Audit mode: STATIC-ONLY.
Confidence impact: [explain what cannot be proven without live telemetry].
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
