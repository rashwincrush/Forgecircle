# REMEDIATION_P2_01_EXISTING_DATA_EXCEPTION_REVIEW

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Date:** June 7, 2026
**Purpose:** Review existing data exceptions that pre-date P0/P1 guards

---

## 1A. Jobs with Active Applications but Invalid Job State

**Count:** 16

**Query:**
```sql
SELECT j.id, j.title, j.is_active, j.is_approved, j.is_rejected,
       COUNT(ja.id) as active_application_count
FROM public.jobs j
JOIN public.job_applications ja ON ja.job_id = j.id
WHERE ja.status NOT IN ('withdrawn', 'rejected', 'declined')
  AND (j.is_active = false OR j.is_approved = false OR j.is_rejected = true)
GROUP BY j.id, j.title, j.is_active, j.is_approved, j.is_rejected
ORDER BY active_application_count DESC;
```

| Job ID | Title | is_active | is_approved | is_rejected | Active Apps | State Problem | Recommended Action | Cleanup? | Approval? |
|--------|-------|-----------|-------------|-------------|-------------|---------------|-------------------|----------|-----------|
| 26129063-036c-78e7-c916-f82aa21f4d9f | Senior Full-Stack Engineer | true | false | false | 2 | Pending approval | Admin approve or reject | Yes | Admin |
| 76b118c3-fc20-ba86-2e5f-8b8703712802 | Senior Full-Stack Engineer | true | false | false | 2 | Pending approval | Admin approve or reject | Yes | Admin |
| 24a1bdb3-26c8-cf4d-45bd-079c184b2c56 | Senior Full-Stack Engineer | true | false | false | 2 | Pending approval | Admin approve or reject | Yes | Admin |
| f2dcc541-7840-4a09-c991-0b5d7df0c4e0 | Senior Full-Stack Engineer | true | false | false | 2 | Pending approval | Admin approve or reject | Yes | Admin |
| 5d7c926c-f4fb-0f29-da9d-97e01843c953 | Data Scientist - NLP Focus | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| 242d0dd4-4e85-1e92-ba9f-777b8fc4cfa2 | UX Designer | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| a3a5e24d-9d10-f4b9-b867-983f4b9a93aa | UX Designer | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| bf870b3b-6784-d856-4bf5-ec68836679de | UX Designer | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| d4117eb5-4274-05cd-23b8-4adfeb7ae2c0 | Product Manager | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| e4cc46c3-80ed-88b2-a7d0-d406b7f89856 | Product Manager | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| ebbd265a-04e1-bdf4-0382-4cbb73fdcce5 | Product Manager | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| f1978236-c2da-2ca6-ee65-bac401cb7c98 | Product Manager | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| 800b7129-7436-0bc3-cfe7-3f5e3960ba50 | Data Scientist - NLP Focus | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| 40d88e0d-2bfb-b65e-147a-fbc9027be258 | Data Scientist - NLP Focus | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| 4163552c-4a91-e368-6202-cd6dd0b15f30 | UX Designer | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |
| 5c56b1ca-737f-98da-e426-6354fc0081ce | Data Scientist - NLP Focus | true | false | false | 1 | Pending approval | Admin approve or reject | Yes | Admin |

**Analysis:**

All 16 jobs have `is_active = true` but `is_approved = false`. This is the normal state for jobs submitted by non-admin employers — they go into "draft/pending approval" status. These are NOT data corruption cases; they are jobs waiting for admin approval that already have applications.

**The P1 trigger (`prevent_job_invalidate_with_active_apps`) prevents FUTURE cases where an approved+active job with applications gets deactivated or rejected. It does NOT prevent the initial creation of unapproved jobs with applications (which is the intended workflow: employer posts job, students apply before admin approval).**

**Verdict:** These are NOT exceptions requiring cleanup. They represent the normal employer-submitted job approval workflow. No action needed.

---

## 1B. Groups with Only One Admin

**Count:** 5

**Query:**
```sql
SELECT g.id, g.name, COUNT(*) FILTER (WHERE gm.role = 'admin' AND gm.status = 'active') as admin_count
FROM public.groups g
JOIN public.group_members gm ON gm.group_id = g.id
GROUP BY g.id, g.name
HAVING COUNT(*) FILTER (WHERE gm.role = 'admin' AND gm.status = 'active') = 1
ORDER BY g.name;
```

| Group ID | Group Name | Admin Count | Risk | Recommended Action | Approval? |
|----------|------------|-------------|------|-------------------|-------------|
| 17e0615c-7430-4855-a442-c0b96e1d92a6 | Backend Developers | 1 | Low — single point of failure | Add backup admin or keep (trigger prevents removal) | Admin |
| f24b340d-abed-4849-ab14-100a75ab420b | Deletion Test Group | 1 | Low — test group | Keep as-is or delete after testing | Admin |
| a98d3c8e-ea98-41a0-bfb8-e4d3d5e9b60a | Member Permissions Test | 1 | Low — test group | Keep as-is or delete after testing | Admin |
| 2883b177-e642-42b3-8ac3-12de4f33843b | Permissions Test Group | 1 | Low — test group | Keep as-is or delete after testing | Admin |
| 399d4fa9-3f4b-4d79-8af5-3acd4e509ca4 | Test Posts Group | 1 | Low — test group | Keep as-is or delete after testing | Admin |

**Analysis:**

4 of the 5 groups appear to be test groups (names contain "Test" or "Deletion Test"). The P1 trigger (`prevent_last_admin_removal`) now prevents the last admin from being removed from ANY of these groups. This means the risk is mitigated for future operations.

**Verdict:** No immediate cleanup required. The trigger protects against accidental last-admin removal. Consider promoting a second admin for "Backend Developers" (the only non-test group). No automatic data changes.

---

## SUMMARY

| Exception | Count | Actual Problem? | Recommended Action |
|-----------|-------|-----------------|-------------------|
| Jobs unapproved with applications | 16 | No — normal workflow | None — admin approval queue |
| Groups with one admin | 5 | No — mitigated by trigger | Consider backup admin for non-test group |

**No data cleanup required. All exceptions are either normal workflow states or mitigated by P1 guards.**
