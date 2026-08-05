# Step 4: School + College Institution Type Audit

**Fix:** IO-BUG-01 — Added `institute_owner` and `tenant_admin` keys to HelpCenter.jsx `linksByRole` map
**Date:** 2026-08-04

---

## Institution Type System in ForgeCircle

ForgeCircle does NOT use a binary "school vs college" flag. Instead, institutions are differentiated by a `discipline` field stored in tenant settings.

### Discipline Values (from `PlatformTenantSetupPage.jsx` line 22-29 and `ExplorePage.jsx` line 24-55)

| Discipline Key | Label | Examples | "School" or "College"? |
|---------------|-------|----------|------------------------|
| `generic` | Generic / Other | Any institution | Either |
| `engineering` | Engineering | Technical universities, engineering colleges, IITs/NITs | College |
| `management` | Business / Management | Business schools, MBA programs, B-schools | School |
| `medical` | Medicine / Healthcare | Medical colleges, dental schools, health sciences | Both |
| `law` | Law | Law schools, legal education institutions | School |
| `marine` | Maritime | Maritime academies | Either |
| `arts` | Arts & Science | Arts, humanities, science colleges, liberal arts | College |

### What `discipline` Affects

| Aspect | Affected by discipline? | Source |
|--------|------------------------|--------|
| Visual theming (sidebar background, colors) | YES | `InstitutionSetupPage.jsx` line 53, 91 |
| Profile field templates | YES | `OnboardingWizard.jsx` line 301, `CSVImportExport.js` line 88 |
| Landing page content (discipline-specific stats, testimonials) | YES | `InstituteLandingPage.jsx` line 170 |
| Role permissions | NO | `authUtils.js` — permissions are role-based, not discipline-based |
| Route access | NO | `AdminRoutes.jsx` — route guards check permissions, not discipline |
| Help links | NO | `HelpCenter.jsx` — help links are role-based via `linksByRole[userRole]` |
| Sidebar navigation items | NO | `sidebarNav.js` — items are permission-gated, not discipline-gated |
| Dashboard widgets | NO | `AdminDashboard-V3.jsx` — widgets are role-based, not discipline-based |

### Key Finding

**The HelpCenter fix is role-based (`userRole`), not discipline-based.** An `institute_owner` at an engineering college gets the exact same help links as an `institute_owner` at a business school. This is correct because the admin capabilities are identical regardless of institution type.

---

## Audit: HelpCenter Fix Across All Discipline Types

### Test Matrix: Institute Owner + All Disciplines

| Discipline | Institution Type | `userRole` | `isPlatformRole` | `linksByRole[userRole]` | Help Links | Correct? |
|------------|-----------------|------------|------------------|------------------------|------------|----------|
| `engineering` | Engineering College | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `management` | Business School | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `medical` | Medical College | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `law` | Law School | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `arts` | Arts & Science College | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `marine` | Maritime Academy | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |
| `generic` | Generic Institution | `institute_owner` | false | `linksByRole.institute_owner` | 6 admin help links | YES |

### Test Matrix: Tenant Admin + All Disciplines

| Discipline | Institution Type | `userRole` | `isPlatformRole` | `linksByRole[userRole]` | Help Links | Correct? |
|------------|-----------------|------------|------------------|------------------------|------------|----------|
| `engineering` | Engineering College | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `management` | Business School | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `medical` | Medical College | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `law` | Law School | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `arts` | Arts & Science College | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `marine` | Maritime Academy | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |
| `generic` | Generic Institution | `tenant_admin` | false | `linksByRole.tenant_admin` | 5 admin help links | YES |

### Test Matrix: All Other Roles + All Disciplines

| Role | Discipline | Help Links | Changed by fix? | Correct? |
|------|-----------|------------|-----------------|----------|
| `student` | Any | `linksByRole.student` (4 links) | NO | YES |
| `alumni` | Any | `linksByRole.alumni` (4 links) | NO | YES |
| `employer` | Any | `linksByRole.employer` (4 links) | NO | YES |
| `placement_officer` | Any | `linksByRole.placement_officer` (3 links) | NO | YES |
| `admin` | Any | `linksByRole.admin` (4 links) | NO | YES |
| `platform_owner` | Any | Platform links (4 links) | NO | YES |
| `platform_admin` | Any | Platform links (4 links) | NO | YES |
| `customer_success_manager` | Any | Platform links (4 links) | NO | YES |
| `account_manager` | Any | Platform links (4 links) | NO | YES |
| `implementation_officer` | Any | Platform links (4 links) | NO | YES |
| `platform_support` | Any | Platform links (4 links) | NO | YES |

---

## Route Access Verification: School vs College

### Institute Owner at an Engineering College (discipline = `engineering`)

| Help Link | Route | Discipline Check? | Accessible? |
|-----------|-------|-------------------|-------------|
| How to moderate content | `/admin/worklist` | No discipline gate | YES |
| How to invite users | `/admin/invites` | No discipline gate | YES |
| How to manage placement drives | `/placement-staff/drives` | No discipline gate | YES |
| How to manage companies | `/placement-staff/companies` | No discipline gate | YES |
| How to view analytics | `/admin/analytics` | No discipline gate | YES |
| How to manage institution settings | `/admin/settings` | No discipline gate | YES |

### Institute Owner at a Business School (discipline = `management`)

| Help Link | Route | Discipline Check? | Accessible? |
|-----------|-------|-------------------|-------------|
| How to moderate content | `/admin/worklist` | No discipline gate | YES |
| How to invite users | `/admin/invites` | No discipline gate | YES |
| How to manage placement drives | `/placement-staff/drives` | No discipline gate | YES |
| How to manage companies | `/placement-staff/companies` | No discipline gate | YES |
| How to view analytics | `/admin/analytics` | No discipline gate | YES |
| How to manage institution settings | `/admin/settings` | No discipline gate | YES |

**Result:** Both school and college institution types get the same help links and all links are accessible. No discipline-based discrimination exists in the help system.

---

## Permission Separation Audit: School vs College

### Do school and college institutions have different permissions?

**NO.** Permissions are granted by role (`authUtils.js` line 152-180 for `institute_owner`), not by discipline. An `institute_owner` at a business school has the exact same 28 permissions as an `institute_owner` at an engineering college.

### Do school and college institutions have different routes?

**NO.** Routes are gated by permissions (`AdminRoutes.jsx`, `ProtectedRoute`), not by discipline. The only discipline-specific route is `/admin/profile-template/:discipline` (line 195), which is a dynamic route that accepts any discipline value and renders a profile template preview. This route is not linked from the HelpCenter.

### Do school and college institutions have different sidebar items?

**NO.** Sidebar items are gated by permissions and feature flags (`sidebarNav.js`, `useSidebarNavigation.js`), not by discipline. The same sidebar items appear for an `institute_owner` regardless of whether they're at a school or college.

### Do school and college institutions have different dashboards?

**NO.** `AdminDashboard-V3.jsx` renders the same widgets for all `institute_owner` users. The dashboard data is tenant-scoped (via `getDashboardSummaryForUser(user.id)`), but the widget layout is identical.

---

## Reverse Engineering: Discipline Flow in HelpCenter

```
HelpCenter.jsx
  ├── useAuth() → { userRole, hasPermission, isAdmin }
  │     └── userRole = getEffectiveRole(appContext)
  │           └── Returns canonical role string (e.g., 'institute_owner')
  │               — does NOT check discipline
  │
  ├── isPlatformRole = PLATFORM_ROLES.includes(userRole)
  │     └── Checks role identity, NOT discipline
  │
  ├── linksByRole[userRole] || linksByRole.alumni
  │     └── Looks up help links by role, NOT by discipline
  │
  └── Result: Help links are role-based, discipline-agnostic
```

**Discipline is never read in HelpCenter.jsx.** The fix is completely independent of institution type.

---

## Step 4 Result

| Check | Result |
|-------|--------|
| Institution type system understood | PASS — discipline-based (7 values), not school/college binary |
| Discipline affects permissions? | NO — permissions are role-based |
| Discipline affects route access? | NO — routes are permission-gated |
| Discipline affects help links? | NO — help links are role-based |
| Discipline affects sidebar items? | NO — sidebar items are permission-gated |
| Fix works for engineering college? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for business school? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for medical college? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for law school? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for arts college? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for maritime academy? | PASS — `linksByRole.institute_owner` (6 links) |
| Fix works for generic institution? | PASS — `linksByRole.institute_owner` (6 links) |
| All route links accessible for all disciplines? | PASS — no discipline gates on help link routes |
| Permission separation maintained across disciplines? | PASS — same permissions regardless of discipline |

**Step 4: PASS — The fix works correctly for both school and college institution types (and all 7 discipline values). No discipline-based discrimination exists in the help system.**
