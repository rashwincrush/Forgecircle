# FOUNDER MANUAL UAT — Test Account Index

**Safe to commit. No passwords, no secrets, no raw PII.**

---

## Remote Demo Environment

| Item | Value |
|------|-------|
| Project | Alumni- Standalone |
| Project ID | `sjksibkuxvduuuvakwqx` |
| Region | ap-south-1 |
| Frontend URL | (Vercel deployment or local `npm start`) |

---

## All Test Personas

| # | Persona | Email | Role | Status | Active | Mentor |
|---|---------|-------|------|--------|--------|--------|
| 1 | Pending Student | e2e.student2@forgecircle.test | student | pending | true | — |
| 2 | Pending Alumni | old_forgeashtech924@gmail.com | alumni | pending | true | — |
| 3 | Pending Employer | temp_forgeash83@gmail.com | employer | pending | true | — |
| 4 | Rejected Student | rejected.student@forgecircle.test | student | **pending** ⚠️ | true | — |
| 5 | Rejected Alumni | rejected.alumni@forgecircle.test | alumni | **pending** ⚠️ | true | — |
| 6 | Approved Student | ashstu.test@forgecircle.test | student | approved | true | — |
| 7 | Approved Alumni 1 | alumni.test3@example.com | alumni | approved | true | — |
| 8 | Approved Alumni 2 | alumni.test4@example.com | alumni | approved | true | — |
| 9 | Approved Employer | e2e.employer@forgecircle.test | employer | approved | true | — |
| 10 | Approved Mentor | alumni.test5@example.com | alumni | approved | true | approved |
| 11 | Admin | e2e.admin1@forgecircle.test | admin | approved | true | — |
| 12 | Super Admin 1 | *(query DB)* | super_admin | approved | true | — |
| 13 | Super Admin 2 | *(query DB)* | super_admin | approved | true | — |
| 14 | Blocked User | *(query DB)* | *(varies)* | approved | **false** | — |

> ⚠️ **Personas 4 & 5** require manual rejection via Admin UI before UAT.
>
> **Password:** Stored locally outside Git / password manager.
>
> See `.local/test-account-credentials.local.md` (never commit).

---

## Quick SQL Reference (Admin Dashboard SQL Editor)

Find any account quickly:

```sql
-- List all approved super_admins
SELECT email, full_name, id
FROM public.profiles
WHERE role = 'super_admin'
  AND approval_status = 'approved'
  AND is_active = true;

-- List blocked users
SELECT email, full_name, blocked_at, blocked_reason
FROM public.profiles
WHERE is_active = false
  AND blocked_at IS NOT NULL;

-- Count all personas
SELECT role, approval_status, is_active, COUNT(*)
FROM public.profiles
GROUP BY role, approval_status, is_active
ORDER BY role, approval_status, is_active;
```

---

## Mock Data Quick Reference

```sql
-- Jobs owned by alumni (for H06 testing)
SELECT j.id, j.title, p.email as owner_email
FROM public.jobs j
JOIN public.profiles p ON p.id = j.user_id
WHERE p.role = 'alumni';

-- Applications to a specific job
SELECT ja.*, p.email as applicant_email, p.role as applicant_role
FROM public.job_applications ja
JOIN public.profiles p ON p.id = ja.applicant_id
WHERE ja.job_id = 'f759dbd1-169d-4990-b746-a248b6518c7c';

-- Active events
SELECT id, title, event_date, location
FROM public.events
WHERE event_date > now()
ORDER BY event_date
LIMIT 10;

-- Active groups
SELECT id, name, description
FROM public.groups
LIMIT 10;
```

---

## UAT Role Checklist

Use this during browser-based manual testing:

- [ ] **Visitor** — Can browse public pages; login required for protected routes
- [ ] **Pending Student** — Login OK; sees pending banner; restricted dashboard
- [ ] **Pending Alumni** — Login OK; sees pending banner; restricted dashboard
- [ ] **Pending Employer** — Login OK; sees pending banner; restricted dashboard
- [ ] **Rejected Student** — Login OK; sees rejection message; no core access
- [ ] **Rejected Alumni** — Login OK; sees rejection message; no core access
- [ ] **Approved Student** — Full student feature access
- [ ] **Approved Alumni** — Full alumni feature access; can post jobs
- [ ] **Approved Employer** — Can post jobs; can view applications
- [ ] **Approved Mentor** — Can accept/reject mentorship requests
- [ ] **Admin** — Can approve/reject users; moderate content
- [ ] **Super Admin 1** — Verify last-super-admin guard (try self-demotion)
- [ ] **Super Admin 2** — Verify can safely demote another super_admin
- [ ] **Blocked User** — Login blocked or access severely restricted
- [ ] **Notifications** — `/notifications` route is protected (H02)
- [ ] **Alumni Job Apps** — Alumni can view applications to their own jobs (H06)

---

*Generated: 2026-06-09 | Safe to commit*
