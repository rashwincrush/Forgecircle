# ForgeCircle B2F Traceability — Applied Playbook Handoff

**Date:** 2026-07-29  
**Mode:** Auto-pilot Discovery (read-only, no code or schema changes)  
**Rulebooks:** `b2f_traceability_playbook`, `b2f_traceability_rulebook` (Founder OS Library V1)  
**Personas:** BackendTraceabilityEngineer, FrontendTraceabilityEngineer, TraceabilityGraphArchitect, RLSPolicyAuditor, V429SystemArchaeologist, CanonicalTraceRecordDesigner, V433ObservabilityAuditOS, TestToCodeTraceabilityResearcher

## Confluence Report

- **Parent:** [ForgeCircle B2F Traceability Report — Applied Playbook](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/5800038/ForgeCircle+B2F+Traceability+Report+Applied+Playbook)
- **Phase 1-2:** [Repository & Contract Surface](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/5603389/B2F+Phase+1-2+Repository+Contract+Surface)
- **Phase 3:** [Static Trace Linkage](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/5603368/B2F+Phase+3+Static+Trace+Linkage)
- **Phase 6:** [Security & Taint Traceability](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/5701681/B2F+Phase+6+Security+Taint+Traceability)
- **Phase 9:** [Evidence Packaging & Gates](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/5701660/B2F+Phase+9+Evidence+Packaging+Gates)

## Headline Metrics

| Metric | Value | B2F Label |
|---|---|---|
| DB functions (unique) | 991 (1034 total incl. overloads) | PROVEN |
| DB tables | 256 | PROVEN |
| Frontend RPC call sites | 430 / 336 unique RPCs | PROVEN |
| Frontend `.from()` call sites | 564 / 126 unique tables | PROVEN |
| Direct mutation call sites | 39 / 24 tables | PROVEN |
| Feature catalog features | 30 / 117 routes / 106 RPCs / 87 tables | PROVEN |
| RPCs called but not in feature catalog | 242 | GAP |
| Tables called but not in feature catalog | 74 | GAP |
| Cataloged RPCs not called by frontend | 12 | GAP |
| DB functions not called by frontend | 681 | UNKNOWN |
| Tables not called by frontend | 159 | UNKNOWN |
| Tables with RLS enabled | 255 / 1 disabled | PROVEN |
| RLS-enabled tables with no policies | 0 | PROVEN |
| Total RLS policies | 1010 | PROVEN |

## No-Trace-No-Ship Gate

- 242 RPCs and 74 tables called from the frontend are not represented in `feature_catalog`.
- No OpenTelemetry / `traceparent` instrumentation found in the frontend.
- `_phase_d_cutover_manifest` has RLS disabled in the public schema.
- No documented RLS policy automated tests found.

## Handoff for Fix Mode

1. Sync `feature_catalog` with actual frontend contract surface.
2. Remove or document the 12 cataloged RPCs with no frontend caller.
3. Triage 681 uncalled DB functions and 159 uncalled tables for dead code / admin-only / missing UI.
4. Enable RLS on `_phase_d_cutover_manifest` or remove it from the public schema.
5. Add OpenTelemetry / traceparent propagation to frontend and PostgREST.
6. Add RLS policy automated tests.
7. Run `pnpm lint` and `pnpm build` before any code changes.

## Local Evidence Artifacts

Stored in `apps/reports/`:

- `b2f-traceability-2026-07-29-applied-playbook-report.json`
- `b2f-traceability-2026-07-29-frontend-calls.json`
- `b2f-traceability-2026-07-29-feature-catalog.json`
- `b2f-traceability-2026-07-29-db-functions.json`
- `b2f-traceability-2026-07-29-db-tables.json`
- `b2f-traceability-2026-07-29-db-rls.json`
- `b2f-traceability-2026-07-29-summary.json`

## Rollback Notes

This work was read-only. No code, schema, or data changes were made. Safe to discard `/tmp` working files; evidence has been copied to `apps/reports/`.
