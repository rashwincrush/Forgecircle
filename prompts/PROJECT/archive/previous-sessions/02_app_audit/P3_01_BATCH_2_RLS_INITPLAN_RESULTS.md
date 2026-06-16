# P3 01 Batch 2 — RLS InitPlan Optimization Results

**Date:** 2026-06-07
**Batch:** 2 — AI/Email Templates/Insights Tables
**Status:** COMPLETE

---

## Before/After Summary

| Check | Before | After | Status |
|-------|--------|-------|--------|
| Unwrapped auth policies total | 71 | **61** | **PASS** — 10 fixed |
| Anon SECURITY DEFINER count | 21 | 21 | **PASS** — no regression |
| Tables affected in batch | 6 | 6 | All policies recreated |

---

## Tables and Policies Fixed (10)

| # | Table | Policy |
|---|-------|--------|
| 1 | `ai_usage_logs` | Users see own AI logs |
| 2 | `ai_usage_logs` | ai_usage_logs_own_insert |
| 3 | `ai_usage_logs` | ai_usage_logs_own_select |
| 4 | `alert_transition_suggestions` | Users can update own pending suggestions |
| 5 | `alert_transition_suggestions` | Users can view own transition suggestions |
| 6 | `application_insights` | Users can view own application insights |
| 7 | `calendar_consent_audit` | users_can_view_own_consent_audit |
| 8 | `email_templates` | Admins can manage email templates |
| 9 | `email_template_versions` | Admins can view template versions |
| 10 | `email_template_versions` | admins_read_email_template_versions |

---

## Files Created

- `supabase/migrations/20260607_p3_01_batch_2_rls_initplan_ai_templates.sql`
- `supabase/migrations/20260607_p3_01_batch_2_rls_initplan_ai_templates_rollback.sql`
- `P3_01_BATCH_2_RLS_INITPLAN_PLAN.md`
- `P3_01_BATCH_2_RLS_INITPLAN_RESULTS.md`

---

## Cumulative Progress

| Metric | Original | After Batch 1 | After Batch 2 |
|--------|----------|---------------|---------------|
| Unwrapped auth policies | 84 | 71 | **61** |
| Policies fixed | 0 | 13 | **23** |
| Remaining | 84 | 61 | **61** |

---

## Next Step

Proceed to **Batch 3** (Companies/Team tables) or pause for human review.
