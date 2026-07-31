# Audit 10-12: Network/API, Visual/Layout, Code Quality

## Audit 10: Network/API — 93 Actionable Findings (153 total, 60 out-of-scope)

### P2 (15 findings)

| # | File | Issue |
|---|------|-------|
| NET-001 | supabase.js:53-100 | Hardcoded timeout values, not configurable per operation |
| NET-003 | api/tenants.js | No retry logic on any RPC calls |
| NET-004 | api/auth.js | No retry logic on auth operations |
| NET-005 | api/notifications.js | No retry logic |
| NET-006 | api/resumes.js | No retry on upload failures |
| NET-007 | api/csvImport.js | No retry on CSV upload |
| NET-008 | api/events.js | No retry on event ops |
| NET-009 | api/profiles.js | No retry on profile fetches |
| NET-010 | api/directory.js | No retry on directory queries |
| NET-011 | api/connections.js | No retry despite complex multi-step logic |
| NET-012 | api/search.js | No retry on global search |
| NET-018-024 | Platform components | useEffect with async fetch has no cleanup |
| NET-032 | api/realtime.js | Subscriptions don't auto-cleanup on unmount |
| NET-033 | api/comments.js | Inconsistent cleanup pattern across subscription helpers |
| NET-066-069 | api/tenants.js | No parameter validation on RPC calls |

### P3 (40 findings) — Key Items

| Category | Count | Summary |
|----------|-------|---------|
| Circuit breaker unused | 1 | rpcBreaker defined but never used |
| Rate limiting missing | 4 | No rate limiting on tenants, comments, connections, events |
| N+1 query patterns | 3 | tenants.js, events.js, connections.js |
| File uploads not chunked | 3 | resumes, CSV, support attachments |
| No response caching | 1 | No client-side cache layer |
| Realtime no reconnection | 1 | No auto-reconnect on websocket disconnect |
| API version header missing | 2 | Not sent on RPC or auth calls |
| Error mapping inconsistent | 2 | withErrorHandler not used everywhere |
| Deprecated functions | 3 | connectTo, joinPublicGroup, etc. still exported |
| Pagination missing | 8 | getTenants, getMemberships, fetchGroups, getEvents, etc. |
| .in() without size limits | 5 | Could hit URL length limits |
| Fire-and-forget notifications | 2 | notifyDmRecipient, notifyGroupMembersNewPost |
| Schema cache workarounds | 3 | Fragile regex-based error matching |
| Upload timeouts too short | 3 | 15s for support attachments, 30s default for resumes/CSV |
| Inconsistent cacheControl | 6 | Range from 3600s to 31536000s across uploads |
| retryWithBackoff.js unused | 1 | Codebase uses withRetry.js instead |
| Rate limiter not persisted | 1 | In-memory Map resets on refresh |

### P4 (98 findings) — Mostly JSDoc and out-of-scope files
- 60+ "file not audited" items (out of initial scope)
- 20+ missing JSDoc comments
- Minor: window.__sb__ singleton, API version hardcoded, etc.

---

## Audit 11: Visual/Layout — 30 Findings

### P2 (3 findings)

| # | File | Issue |
|---|------|-------|
| VIS-001 | PackageEditorModal.jsx:150 | Modal lacks backdrop click-to-close |
| VIS-004 | PlatformHealthDashboard.jsx:32 | Inline style `padding: 16px` instead of Tailwind `p-4` |
| VIS-005 | PlatformHealthDashboard.jsx:36 | Inline style for color instead of CSS variable |

### P3 (18 findings)

| # | File | Issue |
|---|------|-------|
| VIS-002 | PackageEditorModal.jsx:150 | No loading skeleton in modal |
| VIS-003 | PlatformDashboard.jsx:47 | Missing `min-w-0` on flex container |
| VIS-006 | PlatformHealthDashboard.jsx:182 | Table missing `min-w-full` |
| VIS-007 | PlatformUsersPage.jsx:210 | Button group alignment on md screens |
| VIS-008-011 | TemplateStudio.jsx | 4 tables missing `min-w-full` |
| VIS-012 | TenantDetailPage.jsx:104 | Tab buttons need `whitespace-nowrap` |
| VIS-013-015 | TenantDetailPage.jsx | 3 tables missing `min-w-full` |
| VIS-016 | TenantSetupWizard.jsx:57 | Inconsistent label-input gap |
| VIS-020 | App.css:86-101 | Scrollbar `background: transparent` may be invisible |
| VIS-021 | brand-tokens.css:156-161 | Redundant compatibility class |
| VIS-025 | PlatformUsersPage.jsx:253 | Membership table no `overflow-x-auto` |
| VIS-026 | PlatformUsersPage.jsx:283 | Add member form no responsive grid |
| VIS-027 | TenantSetupWizard.jsx:143 | Package grid missing `lg:` breakpoint |
| VIS-028 | TenantSetupWizard.jsx:47 | No required asterisk on inputs |
| VIS-029 | PackageEditorModal.jsx:165 | No required asterisk on labels |
| VIS-030 | PackageEditorModal.jsx:177 | No required asterisk on Display Name |

### P4 (9 findings)
- Skip link z-index variable not defined
- Legacy hardcoded colors in App.css
- RTL `!important` usage (3 findings)
- CLEAN: PlatformPackagesPage, TenantListPage

---

## Audit 12: Code Quality — 30 Findings

### P1 (9 findings) — Missing PropTypes

| # | File | Lines |
|---|------|-------|
| CQ-001 | PackageEditorModal.jsx | 359 |
| CQ-002 | PlatformDashboard.jsx | 331 |
| CQ-003 | PlatformHealthDashboard.jsx | 267 |
| CQ-004 | PlatformPackagesPage.jsx | 298 |
| CQ-005 | PlatformUsersPage.jsx | 392 |
| CQ-006 | TemplateStudio.jsx | 449 |
| CQ-007 | TenantDetailPage.jsx | 336 |
| CQ-008 | TenantListPage.jsx | 149 |
| CQ-009 | TenantSetupWizard.jsx | 520 |

**Fix:** Add PropTypes to all components or migrate to TypeScript.

### P2 (6 findings) — Large components

| # | File | Lines | Fix |
|---|------|-------|-----|
| CQ-010 | TenantSetupWizard.jsx | 520 | Extract step components |
| CQ-011 | TemplateStudio.jsx | 449 | Extract tab components |
| CQ-012 | PlatformUsersPage.jsx | 392 | Extract user search, role assignment |
| CQ-013 | TenantDetailPage.jsx | 336 | Extract tab content |
| CQ-014 | PlatformDashboard.jsx | 331 | Extract StatCard, PackageBar |
| CQ-015 | PackageEditorModal.jsx | 359 | Extract feature selection |

### P3 (6 findings)

| # | File | Issue |
|---|------|-------|
| CQ-016 | TenantListPage.jsx:14 | Magic number `LIMIT = 25` |
| CQ-017 | PlatformDashboard.jsx:109 | Magic number `10000` timeout |
| CQ-018 | TenantSetupWizard.jsx:40 | Magic number `50` slug length |
| CQ-019 | TenantSetupWizard.jsx:35-45 | Duplicate validateEmail (exists in validators.js) |
| CQ-020 | TenantDetailPage.jsx:24-27 | Duplicate formatDate (exists in dateUtils.js) |
| CQ-021 | PackageEditorModal.jsx:25-32 | Duplicate currency conversion (should be in money.js) |

### P4 (9 findings)

| # | File | Issue |
|---|------|-------|
| CQ-022-026 | Platform components | Hardcoded strings should be in i18n |
| CQ-027 | api/tenants.js:48 | Redundant `display_name: t.name` |
| CQ-028 | dateUtils.js | Unused export `formatDate` |
| CQ-029 | validationSchemas.js | Unused exports (LoginInput, etc.) |
| CQ-030 | escapeHtml.js | Duplicates sanitize.js functionality |
