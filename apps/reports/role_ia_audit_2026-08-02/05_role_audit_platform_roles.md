# Part 5: Role Audit — 6 Platform Roles

**Schema:** `public` (V2 canonical)

---

## ROLE 8: Platform Owner

### Story
The SaaS business operator. Manages tenants, packages, platform health, platform staff. Does NOT manage individual students, jobs, or tenant content.

### DB Permissions (12)
```
platform.tenants.manage, platform.users.invite, platform.entitlements.manage,
platform.packages.manage, platform.email.send, platform.email.send_templated,
platform.smtp.configure, platform.storage.backup, platform.security.alert,
platform.support.access, platform.roleplay.swap
```

### What He SHOULD See

| Layer | Items | Count |
|-------|-------|-------|
| **Sidebar** | Home, Platform Operations (10 items: Dashboard, Health, Tenants, Create Tenant, Packages, Template Studio, Platform Users, Feature Coverage, Access Control, Support Tickets) | 11 |
| **Header** | Profile, Security, Notification Settings, Help, Contact, Logout | 6 |
| **Quick Action** | None needed (platform owner doesn't post jobs or invite tenant users) | 0 |
| **Routes** | /super-admin-dashboard, /platform/*, /founder-cockpit (dev only) | ~12 |

### What He ACTUALLY Sees

| Layer | Items | Count | Status |
|-------|-------|-------|--------|
| **Sidebar** | Home + Platform Operations (10) + People (3) + Content & Approvals (7) + Analytics (3) + Data Tools (3) + Platform Settings (2) + Security & Support (3) | 35+ | ❌ 24 leaked |
| **Header** | Profile, Security, Notifications, Help, Contact, Logout + Messages + Notifications bell | 8 | ⚠️ Messages/Notifications shouldn't be tenant-scoped |
| **Quick Action** | None (platform_owner not in quickActions map) | 0 | ✅ |
| **Routes** | /platform/* (accessible) + /admin/* (sidebar shows but most routes block via ProtectedRoute) + /founder-cockpit (accessible) | ~15 accessible, ~20 blocked | ❌ Broken UX |

### Leaked Sidebar Items (24)

| Group | Items | Why Leaked |
|-------|-------|-----------|
| People | Users, Invite Users, Activity Logs | `adminOnly: true` + `isAdmin = true` (leak) |
| Content & Approvals | Worklist, Mentor Approvals, Group Moderation, News, Event Moderation, Campaigns, Contribution Reports | `adminOnly: true` + `isAdmin = true` (leak) |
| Analytics | Analytics, Notification Analytics, Insights | `adminOnly: true` + `isAdmin = true` (leak) |
| Data Tools | Data Verification, Data Tools, CSV Import/Export | `adminOnly: true` + `isAdmin = true` (leak) |
| Platform Settings | Settings, Email Templates | `adminOnly: true` + `isAdmin = true` (leak) |
| Security & Support | Payments, Content Reports, Breach Report | `adminOnly: true` + `isAdmin = true` (leak) |

### Route Access Reality

| Route | ProtectedRoute Check | Passes? | AdminGate Check | Passes? | Result |
|-------|---------------------|---------|-----------------|---------|--------|
| /admin/worklist | `admin.console.access` | ❌ No | — | — | Access Denied |
| /admin/users | `tenant.members.manage` | ❌ No | — | — | Access Denied |
| /admin/analytics | `tenant.content.moderate` | ❌ No | — | — | Access Denied |
| /admin/settings | `tenant.settings.manage` | ❌ No | — | — | Access Denied |
| /admin/invites | `platform.users.invite` | ✅ Yes | `isAdmin` | ✅ Yes | **Accessible** |
| /admin/mentor-approvals | `tenant.content.moderate` | ❌ No | — | — | Access Denied |
| /admin/email-templates | `tenant.content.moderate` | ❌ No | — | — | Access Denied |
| /admin/payments | `tenant.content.moderate` | ❌ No | — | — | Access Denied |
| /admin/news | `admin.console.access` | ❌ No | — | — | Access Denied |
| /admin/breach | `admin.console.access` | ❌ No | — | — | Access Denied |
| /admin/support | `admin.console.access` | ❌ No | — | — | Access Denied |
| /founder-cockpit | `platform.tenants.manage` | ✅ Yes | — | — | **Accessible** (dev tool) |
| /platform/* | `platform.tenants.manage` | ✅ Yes | `isAdmin` | ✅ Yes | **Accessible** |

**Result:** Platform owner sees 24 admin sidebar items, but 22 of them lead to "Access Denied". Only `/admin/invites` works. This is a broken, confusing UX.

### Leaks: 24 sidebar items + 1 dev tool
### Missing: 0
### UX Coherence: ❌ FAIL — User sees 24 items that don't work
### Verdict: **FAIL (P0)**

---

## ROLE 9: Platform Admin

### Story
Same as Platform Owner but without roleplay swap capability.

### DB Permissions (10)
```
platform.tenants.manage, platform.users.invite, platform.entitlements.manage,
platform.packages.manage, platform.email.send, platform.email.send_templated,
platform.smtp.configure, platform.storage.backup, platform.security.alert,
platform.support.access
```

### What He ACTUALLY Sees

Same as Platform Owner — same 24 leaked sidebar items, same broken UX.

### Leaks: 24 sidebar items
### Verdict: **FAIL (P0)** — Same as Platform Owner

---

## ROLE 10: Customer Success Manager (CSM)

### Story
Proactive tenant health monitoring, renewal management, engagement analysis, at-risk intervention, QBRs.

### DB Permissions (4)
```
platform.tenants.manage, platform.support.access,
platform.email.send, platform.email.send_templated
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Tenant Health (per-tenant), Support Tickets, Email Outbox | CSM needs tenant health + support + communication |
| **Header** | Standard | No quick action needed |
| **Routes** | /csm-dashboard (doesn't exist), /platform/tenants (view only), /admin/support, email tools | CSM-specific routes |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ❌ LEAK | Same 24 admin items leaked (isAdmin = true via platform.tenants.manage) |
| Header | ⚠️ | No quick action (not in quickActions map) |
| Routes | ❌ | Most /admin/* routes blocked, /platform/* routes accessible but CSM doesn't need package management |

### Issues

| # | Issue | Severity |
|---|-------|----------|
| 1 | 24 leaked admin sidebar items | P0 (same leak) |
| 2 | No CSM-specific dashboard exists | P2 |
| 3 | No CSM-specific sidebar group exists | P2 |
| 4 | Home is `/admin-dashboard` (tenant admin dashboard) — wrong for a platform role | P1 |
| 5 | Can access /platform/tenants but shouldn't be able to manage (only has platform.tenants.manage, not full management) | P2 |

### Leaks: 24 sidebar items
### Missing: CSM dashboard, CSM sidebar, tenant health view
### UX Coherence: ❌ FAIL — No defined experience
### Verdict: **FAIL (P0 + P2)**

---

## ROLE 11: Account Manager (AM)

### Story
Commercial relationships — renewals, expansion, upsell, contracting, pricing negotiation.

### DB Permissions (5)
```
platform.tenants.manage, platform.entitlements.manage,
platform.packages.manage, platform.email.send,
platform.email.send_templated
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Tenants (commercial view), Packages, Entitlements, Revenue/MRR dashboard | AM needs commercial tools |
| **Header** | Standard | No quick action needed |
| **Routes** | /am-dashboard (doesn't exist), /platform/tenants, /platform/packages, entitlement management | AM-specific routes |

### What He ACTUALLY Sees

Same as CSM — 24 leaked admin items, no AM-specific UI, wrong home dashboard.

### Issues

| # | Issue | Severity |
|---|-------|----------|
| 1 | 24 leaked admin sidebar items | P0 (same leak) |
| 2 | No AM-specific dashboard exists | P2 |
| 3 | No AM-specific sidebar group exists | P2 |
| 4 | Home is `/admin-dashboard` — wrong for a platform role | P1 |
| 5 | Can access /platform/packages (correct — has platform.packages.manage) | ✅ |

### Leaks: 24 sidebar items
### Missing: AM dashboard, AM sidebar, revenue view
### UX Coherence: ❌ FAIL — No defined experience
### Verdict: **FAIL (P0 + P2)**

---

## ROLE 12: Implementation Officer (IO)

### Story
Tenant onboarding — runs setup wizards, configures initial feature flags, helps new tenants go live.

### DB Permissions (2)
```
platform.tenants.manage, platform.support.access
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Tenants (onboarding view), Create Tenant, Support Tickets | IO needs onboarding tools |
| **Header** | Standard | No quick action needed |
| **Routes** | /io-dashboard (doesn't exist), /platform/tenants/new, /platform/tenants/:id (setup), /admin/support | IO-specific routes |

### What He ACTUALLY Sees

Same as CSM/AM — 24 leaked admin items, no IO-specific UI, wrong home dashboard.

### Issues

| # | Issue | Severity |
|---|-------|----------|
| 1 | 24 leaked admin sidebar items | P0 (same leak) |
| 2 | No IO-specific dashboard exists | P2 |
| 3 | No IO-specific sidebar group exists | P2 |
| 4 | Home is `/admin-dashboard` — wrong for a platform role | P1 |
| 5 | Can access /platform/tenants/new (correct — has platform.tenants.manage) | ✅ |

### Leaks: 24 sidebar items
### Missing: IO dashboard, IO sidebar, onboarding wizard
### UX Coherence: ❌ FAIL — No defined experience
### Verdict: **FAIL (P0 + P2)**

---

## ROLE 13: Platform Support

### Story
Handle support tickets, view-as tenants, troubleshoot issues. No admin or platform management capabilities.

### DB Permissions (2)
```
platform.support.access, platform.impersonation.start
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Support Console (2 items: Tickets, View-As) | Support needs tickets + impersonation |
| **Header** | Standard | No quick action |
| **Routes** | /admin/support, /admin/support/:ticketId, /admin/support/view-as | Support routes only |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Role-exclusive sidebar (line 130-138) only allows SUPPORT_ALLOWED_GROUPS = ['home', 'platform-support'] |
| Header | ✅ Clean | Standard items, no quick action |
| Routes | ✅ Clean | /admin/support accessible (has admin.console.access? No — but route requires admin.console.access... wait) |

### Route Access Check

| Route | Required Permission | Has It? | Result |
|-------|-------------------|---------|--------|
| /admin/support | `admin.console.access` | ❌ No | **BLOCKED** |
| /admin/support/:ticketId | `admin.console.access` | ❌ No | **BLOCKED** |
| /admin/support/view-as | `platform.impersonation.start` | ✅ Yes | **Accessible** |

**CRITICAL BUG:** Platform Support's home is `/admin/support` but the route requires `admin.console.access` which platform_support does NOT have. **The platform support role cannot access its own home dashboard.**

### Issues

| # | Issue | Root Cause | Severity |
|---|-------|-----------|----------|
| 1 | Cannot access own home dashboard | `/admin/support` requires `admin.console.access` but platform_support only has `platform.support.access` | **P0** |
| 2 | Can access view-as (correct) | `platform.impersonation.start` granted | ✅ |

### Leaks: 0 (sidebar is clean)
### Missing: 0 (but can't access own home)
### UX Coherence: ❌ FAIL — Can't reach home dashboard
### Verdict: **FAIL (P0)** — Route permission mismatch blocks own home

---

## Platform Roles Summary

| Role | Sidebar Leaks | Has Dedicated UI? | Home Dashboard | Can Access Home? | Verdict |
|------|-------------|-------------------|---------------|-----------------|---------|
| platform_owner | 24 | ✅ Platform Operations | /super-admin-dashboard | ✅ | FAIL (P0) |
| platform_admin | 24 | ✅ Platform Operations | /super-admin-dashboard | ✅ | FAIL (P0) |
| customer_success_manager | 24 | ❌ None | /admin-dashboard | ✅ but wrong | FAIL (P0+P2) |
| account_manager | 24 | ❌ None | /admin-dashboard | ✅ but wrong | FAIL (P0+P2) |
| implementation_officer | 24 | ❌ None | /admin-dashboard | ✅ but wrong | FAIL (P0+P2) |
| platform_support | 0 | ✅ Support Console | /admin/support | ❌ **BLOCKED** | FAIL (P0) |

**All 6 platform roles FAIL.**
