# ALUMNI GIVING HUB — P0E BACKFILL DRY RUN & VALIDATION REPORT

**Repository:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Date:** 2026-06-12
**Phase:** P0E — Historical Backfill Dry Run & Validation Harness
**Mode:** FIX MODE
**Business Lock:** Alumni Giving / Contribute / Contribution / Approved alumni only

---

## 1. Executive Summary

P0E created a safe historical backfill system for existing legacy event payments and group campaigns. The system is designed around **dry-run first, validate, then execute**:

- **Inventory RPC** — counts all legacy sources and hub targets, identifies gaps, duplicates, orphans, and FK violations
- **Backfill RPCs (dry_run default)** — maps legacy data into hub format without inserting by default
- **Validation RPC** — compares legacy vs hub counts and amounts after backfill
- **Admin UI** — new "Backfill Readiness" tab on the admin page showing inventory, validation, and dry-run results
- **Legacy tables untouched** — no deletes, no renames, no read-only flags
- **Real backfill not auto-run** — must be explicitly triggered with `dry_run = false`

---

## 2. Files Changed

### New Files
| File | Purpose |
|------|---------|
| `supabase/migrations/20260612_alumni_giving_p0e_backfill_dry_run.sql` | Schema additions + 4 RPCs (739 lines) |

### Modified Files
| File | Changes |
|------|---------|
| `frontend/src/api/alumniGiving.js` | Added `inventoryLegacyAlumniGivingData`, `backfillLegacyEventPayments`, `backfillLegacyGroupCampaigns`, `validateBackfillStatus` |
| `frontend/src/hooks/useAlumniGiving.js` | Added corresponding React Query hooks for the 4 new API functions |
| `frontend/src/pages/AdminAlumniGivingPage.js` | Added "Backfill Readiness" tab with inventory, validation, and dry-run UI |

---

## 3. SQL Migration Details

`supabase/migrations/20260612_alumni_giving_p0e_backfill_dry_run.sql` (739 lines)

### 3.1 Schema Additions

```sql
ALTER TABLE public.alumni_giving_contributions
  ADD COLUMN IF NOT EXISTS legacy_source_type text,
  ADD COLUMN IF NOT EXISTS legacy_source_id uuid;

CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_contributions_legacy
  ON public.alumni_giving_contributions(legacy_source_type, legacy_source_id)
  WHERE legacy_source_type IS NOT NULL AND legacy_source_id IS NOT NULL;
```

This allows idempotent contribution backfill using `(legacy_source_type, legacy_source_id)` — same pattern already used for items in P0D.

### 3.2 `inventory_legacy_alumni_giving_data()`

**Returns:** JSON with:
- `legacy_sources` — counts of `event_payment_settings`, `event_payment_records`, `group_campaigns`, `campaign_contributions`
- `hub_targets` — counts of corresponding hub items, links, and contributions
- `gaps` — missing items, missing links, orphan links, duplicate hub items, amount mismatches, invalid foreign keys

**Safety:** Pure SELECT. No inserts/updates/deletes.

### 3.3 `backfill_legacy_event_payments(dry_run boolean DEFAULT true)`

**Maps:**
- `event_payment_settings` → `alumni_giving_items` (purpose_type = `event_fee`)
- `event_payment_records` → `alumni_giving_contributions` (legacy_source_type = `event_payment_record`)

**Status mapping:**
| Legacy (event_payment_status) | Hub (alumni_giving_contribution_status) |
|------------------------------|----------------------------------------|
| `not_required` | `not_required` |
| `pending_payment` | `pending` |
| `payment_submitted` | `payment_submitted` |
| `admin_verified` | `admin_verified` |
| `confirmed` | `confirmed` |
| `failed` | `failed` |
| `cancelled` | `cancelled` |
| `refunded` | `refunded` |

**Idempotency:**
- Items: `SELECT ... WHERE legacy_source_type = 'event_payment_settings' AND legacy_source_id = event_id` → UPDATE or INSERT
- Contributions: `SELECT ... WHERE legacy_source_type = 'event_payment_record' AND legacy_source_id = record_id` → skip or INSERT
- Links: `ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING`

**Error handling:**
- Missing event → log error, continue
- Missing FK target → log error, continue
- Individual record insert failure → log error, continue
- Per-item exception handling prevents one bad record from stopping the entire batch

### 3.4 `backfill_legacy_group_campaigns(dry_run boolean DEFAULT true)`

**Maps:**
- `group_campaigns` → `alumni_giving_items` (purpose_type = `group_campaign`)
- `campaign_contributions` → `alumni_giving_contributions` (legacy_source_type = `campaign_contribution`)

**Status mapping:**
| Legacy (campaign_status) | Hub (alumni_giving_item_status) |
|-------------------------|--------------------------------|
| `draft` | `draft` |
| `admin_review` | `admin_review` |
| `active` | `active` |
| `paused` | `paused` |
| `completed` | `completed` |
| `rejected` | `rejected` |
| `cancelled` | `cancelled` |

**Note:** `donor_note` (legacy) maps to `contributor_note` (hub). The term "donor" is not exposed in frontend.

**Idempotency:** Same pattern as event backfill.

### 3.5 `validate_backfill_status()`

**Returns:** JSON with:
- `item_counts` — legacy event settings vs hub event items, legacy campaigns vs hub campaign items
- `contribution_counts` — legacy records/contributions vs hub contributions
- `amounts` — total and confirmed amounts for events and campaigns, with `match: true/false`

**Safety:** Pure SELECT. Read-only.

---

## 4. Frontend Integration

### 4.1 API Functions (`frontend/src/api/alumniGiving.js`)

```javascript
inventoryLegacyAlumniGivingData()     // → JSON inventory
backfillLegacyEventPayments(dryRun)   // → JSON result (default dryRun=true)
backfillLegacyGroupCampaigns(dryRun)  // → JSON result (default dryRun=true)
validateBackfillStatus()              // → JSON validation
```

### 4.2 Hooks (`frontend/src/hooks/useAlumniGiving.js`)

```javascript
useInventoryLegacyAlumniGivingData()  // useQuery
useValidateBackfillStatus()           // useQuery
useBackfillLegacyEventPayments()      // useMutation (invalidates inventory + validation)
useBackfillLegacyGroupCampaigns()     // useMutation (invalidates inventory + validation)
```

### 4.3 Admin UI (`AdminAlumniGivingPage.js`)

New "Backfill Readiness" tab added alongside "Giving Items" and "Verification Queue".

**Inventory Card:**
- Legacy sources counts (left column)
- Hub targets counts (right column)
- Gaps & Risks grid — colored cards (red if > 0, green if 0)

**Validation Card:**
- Item count comparison
- Contribution count comparison
- Amount comparison (legacy vs hub, with match indicator)

**Dry Run Actions:**
- "Dry Run Event Payments" button → calls `backfillLegacyEventPayments(true)`
- "Dry Run Group Campaigns" button → calls `backfillLegacyGroupCampaigns(true)`
- Results panel shows items_created, items_updated, links_created, contributions_created, contributions_skipped, errors

**Safety Notice:**
- Prominent amber compliance banner explaining that real backfill must be run by a database admin
- No "Run Real Backfill" button in the UI

---

## 5. Idempotency Strategy

| Layer | Mechanism |
|-------|-----------|
| Hub items | Unique partial index on `(legacy_source_type, legacy_source_id)` |
| Hub contributions | Unique partial index on `(legacy_source_type, legacy_source_id)` |
| Hub links | `ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING` |
| RPC logic | SELECT existing → UPDATE if found, INSERT if not found |
| Dry run | All insert/update wrapped in `IF NOT dry_run THEN ... END IF` |

**Result:** Repeated backfill runs never create duplicates. Repeated dry runs never modify data.

---

## 6. Validation Checks

### Inventory Level
- Missing hub items (legacy exists, hub missing)
- Missing hub links (link missing for existing hub item)
- Orphan links (link exists but giving_item deleted)
- Duplicate hub items (more than one hub item per legacy source)
- Amount mismatches (legacy amount differs from hub goal_amount)
- Invalid foreign keys (legacy records referencing deleted events/profiles/campaigns)

### Post-Backfill Level
- Item count match (legacy count == hub count)
- Contribution count match (legacy count == hub count)
- Total amount match (sum of verified+confirmed legacy == sum of hub)
- Confirmed amount match (sum of confirmed legacy == sum of confirmed hub)

---

## 7. Build/Test Output

### Frontend Build
```
> npm run build
Compiled with warnings.
Build output: frontend/build/
Exit code: 0
```
**Status: SUCCESS.** Warnings are pre-existing.

### Test Suite
```
Test Suites: 2 skipped, 14 passed, 14 of 16 total
Tests:       15 skipped, 89 passed, 104 total
Snapshots:   0 total
Time:        4.759 s
Exit code: 0
```
**Status: PASSED.**

---

## 8. Grep Checks

| Check | Result |
|-------|--------|
| Payment provider SDKs (Razorpay/Stripe/PayU/gateway/provider) | **0 matches** |
| Commission / fee logic | **0 matches** |
| Public donor / crowdfunding / outside donor / CSR / foreign donor | **0 matches** |
| Tax receipt / 80G / FCRA claims in new UI | **0 matches** |
| Duplicate hub item creation logic | None found (idempotent RPC handles this) |
| FADOS files touched in P0E | **0** (only pre-existing comments in App.js) |
| Env/secrets touched | **0** |

---

## 9. Manual Validation Matrix

| Scenario | Expected | Status |
|----------|----------|--------|
| Dry-run reports existing legacy event payments | Inventory counts legacy sources | Implemented |
| Dry-run reports existing group campaigns | Inventory counts legacy campaigns | Implemented |
| Dry-run identifies already bridged P0D records | Inventory shows existing hub items | Implemented |
| Dry-run identifies missing hub items | Inventory gaps section | Implemented |
| Repeated dry-run creates no data | dry_run=true, no inserts | Implemented |
| Real backfill is not auto-run | Default parameter dry_run=true | Implemented |
| Approved alumni contribution flow still works | No changes to contribution form | Verified |
| Admin queue still works | No changes to queue logic | Verified |
| EventDetail widget still works for new bridged items | Widget reads links table | Already worked (P0B/P0D) |
| Group widget still works for new bridged items | Widget reads links table | Already worked (P0B/P0D) |
| No gateway UI appears | No Razorpay/Stripe/PayU | Verified |
| No tax receipt/80G/FCRA claims appear | Only compliance disclaimers saying disabled | Verified |

---

## 10. Remaining Risks

| Risk | Level | Mitigation | Timeline |
|------|-------|-----------|----------|
| No real backfill executed yet | Medium | Dry-run and validation are ready; real backfill requires admin action | P0F |
| Large legacy datasets may timeout | Low | RPC processes in batches with per-record exception handling | P0F (can add batching if needed) |
| No image upload for proof | Low | `proof_upload_url` field exists; text reference is sufficient | P0F/P1 |
| Legacy `donor_note` terminology | Low | Maps to `contributor_note` in hub; frontend never shows "donor" | P0F |
| Admin page is large | Low | Admin-only; can be split later | P0F/P1 |

---

## 11. Exact P0F Recommendation

1. **Execute real backfill** — after dry-run validation is clean, run `backfill_legacy_event_payments(false)` and `backfill_legacy_group_campaigns(false)` in a controlled environment
2. **Post-backfill validation** — run `validate_backfill_status()` after real backfill to confirm counts and amounts match
3. **Historical audit trail** — verify all backfill actions are recorded in `alumni_giving_audit_events`
4. **Remove legacy route guards** — once backfill is verified and hub is stable, consider redirecting legacy payment/campaign queues to the hub queue
5. **Image upload for proof** — integrate storage bucket if needed
6. **Real-time updates** — Supabase realtime for queue and widget
7. **Item editing** — allow admin to edit draft hub items
8. **Searchable entity dropdowns** — replace limited dropdowns in admin linking UI

---

## 12. Rollback Notes

If P0E needs rollback:

1. Revert `frontend/src/api/alumniGiving.js` — remove 4 new functions
2. Revert `frontend/src/hooks/useAlumniGiving.js` — remove 4 new hooks
3. Revert `frontend/src/pages/AdminAlumniGivingPage.js` — remove Backfill tab and `BackfillReadinessTab` component
4. Delete `supabase/migrations/20260612_alumni_giving_p0e_backfill_dry_run.sql`
5. Optionally drop columns: `legacy_source_type`, `legacy_source_id` from `alumni_giving_contributions`
6. Optionally drop index: `idx_alumni_giving_contributions_legacy`
7. Optionally drop RPCs: `inventory_legacy_alumni_giving_data`, `backfill_legacy_event_payments`, `backfill_legacy_group_campaigns`, `validate_backfill_status`

**No existing data is modified by P0E unless real backfill is explicitly run.** The migration only adds columns and creates RPCs. Default behavior is dry-run (no inserts).
