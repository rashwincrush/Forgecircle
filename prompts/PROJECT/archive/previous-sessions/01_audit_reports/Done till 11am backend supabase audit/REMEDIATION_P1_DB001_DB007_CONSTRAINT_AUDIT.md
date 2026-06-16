# REMEDIATION_P1_DB001_DB007_CONSTRAINT_AUDIT

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Audit Date:** June 7, 2026
**Purpose:** Audit database business constraints and document existing violations

---

## EXECUTIVE SUMMARY

| Rule | Description | Violations Found | Constraint Possible? | Fix Approach |
|------|-------------|------------------|----------------------|--------------|
| DB-001 | Jobs inactive/rejected with active applications | **16** | No (existing data) | Trigger guard for future + data review |
| DB-002 | Groups with only one admin | **5** | No (existing data) | Trigger guard for future + data review |
| DB-003 | Rejected events with RSVPs | 0 | Yes | Add guard if needed |
| DB-004 | Event date rules | N/A | N/A | Not applicable — historical events allowed |
| DB-005 | Mentorship requests from self | 0 | Yes | Add CHECK constraint |
| DB-006 | Duplicate active mentorships | 0 | Yes | Add partial unique index |
| DB-007 | Withdrawn applications after offer | 0 | Yes | Add trigger guard |

---

## DB-001: Jobs Inactive/Rejected with Active Applications

**Violation Count:** 16

**Query:**
```sql
SELECT COUNT(*) FROM public.jobs j
WHERE EXISTS (
  SELECT 1 FROM public.job_applications ja 
  WHERE ja.job_id = j.id 
    AND ja.status NOT IN ('withdrawn', 'rejected', 'declined')
)
AND (j.is_active = false OR j.is_approved = false OR j.is_rejected = true);
```

**Impact:** 16 jobs have active/pending applications but the job itself is inactive, unapproved, or rejected. Applicants may be applying to dead jobs.

**Fix Approach:**
1. Cannot add hard constraint due to 16 existing violations.
2. Add a `BEFORE UPDATE` trigger on `jobs` to prevent deactivating/rejecting a job with active applications.
3. Document the 16 jobs for admin review.

**Migration:** `20260607_p1_db001_prevent_job_invalidate_with_active_apps.sql`

---

## DB-002: Groups with Only One Admin

**Violation Count:** 5

**Query:**
```sql
SELECT COUNT(*) FROM (
  SELECT g.id FROM public.groups g
  JOIN public.group_members gm ON gm.group_id = g.id
  WHERE gm.role = 'admin' AND gm.status = 'active'
  GROUP BY g.id HAVING COUNT(*) = 1
) x;
```

**Impact:** 5 groups have only one admin. If that admin leaves, the group has no admin.

**Fix Approach:**
1. Cannot add hard constraint due to 5 existing violations.
2. Add a `BEFORE DELETE` trigger on `group_members` to prevent removing the last admin.
3. Document the 5 groups for admin review.

**Migration:** `20260607_p1_db002_prevent_last_admin_removal.sql`

---

## DB-003: Rejected Events with RSVPs

**Violation Count:** 0

**Status:** No violations found. No action needed unless future violations expected.

**Fix Approach:** Add a soft-delete or status guard if the UI supports canceling events rather than hard-deleting.

---

## DB-004: Event Date Rules

**Status:** Not applicable. The application allows historical events (past events for reference).

**Fix Approach:** None. Date rules should be enforced at the application level for new events only.

---

## DB-005: Mentorship Requests from Self

**Violation Count:** 0

**Fix Approach:** Add a `CHECK` constraint to prevent `mentee_id = mentor_id`.

```sql
ALTER TABLE public.mentorship_requests
ADD CONSTRAINT mentorship_requests_no_self_request
CHECK (mentee_id <> mentor_id);
```

---

## DB-006: Duplicate Active Mentorships

**Violation Count:** 0

**Fix Approach:** Add a partial unique index to prevent duplicate active relationships.

```sql
CREATE UNIQUE INDEX idx_mentorship_relationships_unique_active
ON public.mentorship_relationships (mentor_id, mentee_id)
WHERE status = 'active' AND end_date IS NULL;
```

---

## DB-007: Withdrawn Applications After Offer

**Violation Count:** 0

**Fix Approach:** Add a `BEFORE UPDATE` trigger on `job_applications` to prevent status change to `withdrawn` if an offer exists.

```sql
CREATE OR REPLACE FUNCTION public.prevent_withdraw_after_offer()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.status = 'withdrawn' AND OLD.status != 'withdrawn' THEN
    IF EXISTS (SELECT 1 FROM public.offer_letters WHERE application_id = NEW.id) THEN
      RAISE EXCEPTION 'Cannot withdraw application after an offer has been sent';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_prevent_withdraw_after_offer
BEFORE UPDATE ON public.job_applications
FOR EACH ROW
EXECUTE FUNCTION public.prevent_withdraw_after_offer();
```

---

## MIGRATION PLAN

### Migration: `20260607_p1_db001_db007_business_constraints.sql`

Contents:
1. DB-001: Trigger to prevent job invalidation with active applications
2. DB-002: Trigger to prevent last admin removal
3. DB-005: CHECK constraint on mentorship_requests
4. DB-006: Partial unique index on mentorship_relationships
5. DB-007: Trigger to prevent withdraw after offer

### Rollback: `20260607_p1_db001_db007_business_constraints_rollback.sql`

Contents:
1. Drop DB-001 trigger
2. Drop DB-002 trigger
3. Drop DB-005 CHECK constraint
4. Drop DB-006 partial unique index
5. Drop DB-007 trigger

---

**Status:** AUDIT COMPLETE — 2 rules have existing violations (DB-001, DB-002), 4 rules are clean and can be constrained (DB-003, DB-005, DB-006, DB-007), DB-004 is N/A.
