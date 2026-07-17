# FADOS Approval Gate — ForgeCircle Gate 3 Core Importer

**Run ID:** 2026-07-18-0130
**Status:** Discovery / Hardening complete. Fix Mode paused pending explicit approval.

## What the autopilot has completed
- Stage 1 — Scope Gate: target = Gate 3 core data importer
- Stage 2 — Current Work Preservation Gate: no destructive in-progress work
- Stage 3 — Legacy Artifact Gate: stale FADOS docs archived, canonical V4 source untouched
- Stage 4 — Discovery: `FADOS_DISCOVERY_REPORT.md` written
- Stage 5 — Reverse Engineering: skipped (Discovery sufficient)
- Stage 6 — Missing Layers: `FADOS_MISSING_LAYERS_REPORT.md`, `FADOS_ENTERPRISE_GAP_REGISTER.md`, `FADOS_INVARIANT_LEDGER.md` written
- Stage 7 — Invariant Ledger: included in Stage 6
- Stage 8 — Hardening Plan: `FADOS_HARDENING_PLAN.md` and `FADOS_FIX_QUEUE.md` written
- Stage 9 — Fix Queue: 5 P0, 7 P1, 17 P2, 5 P3 items

## P0 fix queue summary (what Fix Mode would execute first)

| # | P0 Fix | Why it is P0 |
|---|---|---|
| 1 | Build backend import/ETL engine (parse CSV, apply mapping, validate, handle duplicates, batch insert) | Module cannot import data without it |
| 2 | Create `import_batches`, `import_batch_rows`, `import_errors` tables linked to `csv_import_history` | Required for dry-run, rollback, audit |
| 3 | Reconcile `validation_mode` / `duplicate_strategy` DB `CHECK` constraints with UI values | Non-default UI options currently fail DB insert |
| 4 | Build `dry_run_import(batch_id)` endpoint/RPC returning validation/duplicate report | Required safety gate before executing import |
| 5 | Tenant-scope `csv_import_history`, `csv_files` metadata, and target tables | Cross-tenant leakage risk |

## Risks if Fix Mode proceeds
- Large schema/RLS changes touching `csv_import_history`, `csv_files` policies, and target tables.
- New Supabase Edge Function or RPC with `service_role` / SECURITY DEFINER privileges.
- Potential conflict with `multi_tenant_enabled=false` (tenant scoping only effective when flag is true).
- Live DB verification required for `csv_files` storage policies and `get_table_columns` grants.

## Required approval
To proceed to Fix Mode and begin the P0 batch, reply with exactly:

**`Approve Fix Mode for this batch.`**

Any other message or request will be treated as a pause / not approved.
