# Platform Owner — Platform Operations

**Role:** `platform_owner`  
**Module:** `platform_operations`  
**Access level:** `Full`  
**Home path:** `/super-admin-dashboard`

## Sub-modules to visit

- **Dashboard** — `/platform`
- **Platform Health** — `/platform/health`
- **Tenants** — `/platform/tenants`
- **Create Tenant** — `/platform/tenants/new`
- **Packages** — `/platform/packages`
- **Template Studio** — `/platform/template-studio`
- **Platform Users** — `/platform/users`
- **Feature Coverage** — `/platform/feature-coverage`
- **Access Control** — `/platform/access-control`
- **Support Tickets** — `/admin/support`


## Live demo steps

1. Log in as `Platform Owner` (`platform_owner`).
2. Land on the role home: `/super-admin-dashboard`.
3. Navigate to `/platform` (via sidebar or direct URL).
4. Hold on the screen for **7 seconds** for the viewer.
5. If access level is `Full`, exercise the create / edit / manage CTA.
   If `Read`, scroll the list, use search/filters, and open a single row/detail.
6. Screenshot and record the final URL.
7. Return to the role home before the next module.


## UI/UX inspection checklist

- [ ] **Headings** — clear `h1`/`h2` hierarchy, no duplicate titles
- [ ] **Sidebar / nav** — only expected modules visible, no empty groups
- [ ] **Loading** — data appears within 3 seconds, skeleton shown if applicable
- [ ] **Empty state** — helpful message when no data exists
- [ ] **CTAs** — primary action visible, enabled, and clearly labeled
- [ ] **Forms** — inputs have labels/placeholders, validation messages work
- [ ] **Tables/cards** — data readable, sorting/pagination functional
- [ ] **Images** — have `alt` text and load without 404
- [ ] **Scroll / overflow** — no unexpected overflow at 1280×720
- [ ] **A11y** — focus states, `aria-label`, and roles present


## Console-error checkpoints

Watch the browser console and network tab while running this module:
- [ ] No `console.error` or `console.warn`
- [ ] No uncaught `pageerror` exceptions
- [ ] No HTTP 4xx/5xx responses
- [ ] No `requestfailed` events (CORS, timeout, net error)
- [ ] No `PGRST202` / `Could not find the function` errors
- [ ] No React key/re-render warnings


## Feature-catalog sub-features

_No feature catalog entry for this module._



## If something breaks

1. Screenshot the broken state and copy the console stack trace.
2. Capture the failing RPC URL + HTTP status.
3. Use ForgeCircle MCP `execute_sql` to inspect the relevant table(s).
4. Check `role_permissions` for this role and the required permission.
5. If a permission is missing, prepare a migration and apply via MCP.
6. Re-run this module file's steps to verify.

