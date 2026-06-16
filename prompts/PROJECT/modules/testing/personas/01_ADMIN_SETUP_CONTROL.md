# Admin Setup Control Pass — Persona UAT Foundation

**Generated:** 2026-06-09  
**Branch:** `test/aggressive-persona-page-audit-20260609`  
**Scope:** Setup-control only — NOT final Admin or Super Admin UAT.

This document records what is required for Admin/Super Admin to prepare the test bed for all other personas. It does not validate full Admin functionality.

---

## 1. Super Admin Login / Access Expectations

| Expectation | Evidence |
|-------------|----------|
| Login method | Same as all users: `/login` (email/password, Google, LinkedIn) |
| Role assignment | `profile.role = 'super_admin'` in DB |
| Post-login redirect | `/dashboard` → renders `AdminDashboard` |
| Sidebar admin link | `Admin Settings` appears when `isAdmin` true (`Navigation.js`) |
| Route guards | `ProtectedRoute allowRoles=['admin','super_admin']` + `requiredPermission="access:all"` |
| Super Admin exclusives | `/admin/feedback` (`view:feedback_reports`) |

**Super Admin account requirement:** At least one pre-existing Super Admin account in the target DB, OR a manual DB promotion (requires `service_role` or SQL access).

---

## 2. Admin Login / Access Expectations

| Expectation | Evidence |
|-------------|----------|
| Login method | Same as all users: `/login` |
| Role assignment | `profile.role = 'admin'` in DB |
| Post-login redirect | `/dashboard` → renders `AdminDashboard` |
| Sidebar admin link | `Admin Settings` appears when `isAdmin` true |
| Route guards | Same as Super Admin for most routes; `/admin/feedback` blocked |

**Admin account requirement:** At least one pre-existing Admin account, OR Super Admin creates one via `/admin/users`.

---

## 3. Admin Console Routes Discovered

All routes use `ProtectedRoute allowRoles={['admin','super_admin']} requiredPermission="access:all"`.

| Route | Component | Purpose |
|-------|-----------|---------|
| `/admin/analytics` | Analytics | Platform analytics |
| `/admin/users` | AdminUsersPage | User list, search, filters, detail drawer |
| `/admin/activity-logs` | ActivityLogs | Audit trail viewer |
| `/admin/settings` | AdminSettings | General platform settings |
| `/admin/csv` | CSVImportExport | Bulk import/export tools |
| `/admin/data-tools` | DataTools | Data management utilities |
| `/admin/events/:id/feedback` | EventFeedbackReport | Per-event feedback reports |
| `/admin/mentor-approvals` | AdminMentorApprovals | Approve/reject mentor applications |
| `/admin/verify` | DataVerificationDashboard | Data integrity / verification tools |
| `/admin/groups` | AdminGroupsPage | Group management |
| `/admin/email-templates` | EmailTemplateManager | List email templates |
| `/admin/email-templates/new` | EmailTemplateEditor | Create new template |
| `/admin/email-templates/:id` | EmailTemplateEditor | Edit existing template |
| `/admin/insights` | AdminNarrativeCard | Institutional narrative / insights |
| `/admin/news` | AdminNewsPage | News management |
| `/admin/feedback` | FeedbackReport | **Super Admin only** — user feedback reports |

---

## 4. User Approval / Rejection Setup Requirements

For persona testing of `Pending User` and `Rejected User` states, the admin console must be able to:

1. **View pending users** — `/admin/users` with `approval_status = 'pending'` filter
2. **Approve a user** — sets `approval_status = 'approved'`, `is_fully_approved = true`
3. **Reject a user** — sets `approval_status = 'rejected'`; user auto-redirected to `/rejection`
4. **View rejected users** — filter in user table

**Observed components:**
- `UserApprovalDashboard.js` (legacy approval UI)
- `AdminUsersPage.jsx` + `UserTable.jsx` + `UserFiltersBar.jsx` (canonical user management)
- `RejectUserModal.js`
- `EditUserModal.js`

---

## 5. Test Users Required for All Personas

To execute the full persona testing execution order, the following test identities are needed in the target database:

| Persona | Role | Approval Status | Extra Flags |
|---------|------|-----------------|-------------|
| Unauthenticated Visitor | — | — | No session |
| Pending User (Student) | `student` | `pending` | — |
| Pending User (Alumni) | `alumni` | `pending` | — |
| Pending User (Employer) | `employer` | `pending` | — |
| Rejected User (Student) | `student` | `rejected` | — |
| Rejected User (Alumni) | `alumni` | `rejected` | — |
| Approved Student | `student` | `approved` | — |
| Approved Alumni | `alumni` | `approved` | — |
| Approved Employer | `employer` | `approved` | — |
| Approved Mentor | `alumni` | `approved` | `is_mentor = true` or mentor profile approved |
| Admin | `admin` | `approved` | — |
| Super Admin | `super_admin` | `approved` | — |

**Note:** The app does not appear to have a separate `mentor` role enum. Mentorship status is likely a flag/profile extension on `alumni` (or `student`). `AdminMentorApprovals` suggests mentor status is approved separately.

---

## 6. Mock Data Dependencies

For meaningful persona UAT (not just route access), the following mock data should ideally exist:

| Data Type | Needed For | Safe to Create? |
|-----------|------------|-----------------|
| Profiles (users) | All personas | Requires approval |
| Jobs | Employer, Student, Alumni | Requires approved employer account |
| Events | Student, Alumni, Admin | Requires approved alumni/admin account |
| Groups | Student, Alumni, Admin | Requires approved alumni/admin account |
| Mentorship requests | Student, Alumni, Mentor | Requires approved accounts |
| Messages | All messaging personas | Requires approved accounts |
| News articles | Admin news UAT | Requires admin account |
| Company profiles | Employer UAT | Requires approved employer account |

**Current state:** No mock data has been created. Creation requires explicit approval.

---

## 7. Which Admin Actions Will Be Needed Later

During later persona UAT passes, Admins will need to perform:

1. **Approve pending users** — unblock Pending User → Approved User transitions
2. **Reject users** — create/test Rejected User state
3. **Edit user roles** — promote/demote for edge-case testing
4. **Manage mentor approvals** — test Mentor persona flow
5. **Create/edit events** — test event creation flow
6. **Create/edit news** — test news admin flow
7. **View analytics** — smoke test Admin dashboard load
8. **Export CSV / import data** — optional, data-tool testing

---

## 8. Which Actions Are Safe

In this setup-control pass, the following are safe and non-destructive:

- [x] Reviewing admin route definitions in source
- [x] Confirming `ProtectedRoute` and `AdminGate` logic
- [x] Mapping permission strings to routes
- [x] Documenting user management components
- [x] Verifying no hard-coded credentials in admin components

---

## 9. Which Actions Require Explicit Approval

| Action | Why |
|--------|-----|
| Logging in as Admin/Super Admin | Connects to live auth system |
| Creating test users via `/admin/users` or SQL | DB writes |
| Changing `approval_status` on any profile | DB writes + state mutation |
| Running seed scripts | Bulk DB writes |
| Uploading avatars/resumes via admin UI | Storage writes |
| Sending test emails via template preview | May trigger real email delivery |
| Executing CSV import | Bulk DB writes |

---

## 10. What NOT to Test Yet

This is a **setup-control pass**, not final UAT. Do NOT test yet:

- Full CRUD on `/admin/users`
- Analytics accuracy or data correctness
- Email template sending/rendering end-to-end
- CSV import/export round-trip
- Mentor approval workflow depth
- Activity log completeness
- RLS bypass attempts (security regression comes at step 11)
- Payment/plan upgrade flows (`/pricing`, `/plan-upgrade`) unless explicitly scoped

---

## 11. Sign-Off

**Setup Control Status:** `Documented`  
**Test users created:** `NO`  
**Mock data seeded:** `NO`  
**Ready for Prompt 1 (Unauthenticated Visitor UAT):** `YES — route map and guard logic confirmed`

---

*Next: `PERSONA_TESTING_EXECUTION_ORDER.md` (canonical sequencing)*
