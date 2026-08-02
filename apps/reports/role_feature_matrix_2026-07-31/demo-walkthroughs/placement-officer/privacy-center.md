# Placement Officer — Privacy Center

**Role:** `placement_officer`  
**Module:** `privacy_center_enabled`  
**Access level:** `Read`  
**Home path:** `/placement-dashboard`

## Sub-modules to visit

- **Privacy Center** — `/privacy-center`


## Live demo steps

1. Log in as `Placement Officer` (`placement_officer`).
2. Land on the role home: `/placement-dashboard`.
3. Navigate to `/privacy-center` (via sidebar or direct URL).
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

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin` (+3 more)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents` (+5 more)



## If something breaks

1. Screenshot the broken state and copy the console stack trace.
2. Capture the failing RPC URL + HTTP status.
3. Use ForgeCircle MCP `execute_sql` to inspect the relevant table(s).
4. Check `role_permissions` for this role and the required permission.
5. If a permission is missing, prepare a migration and apply via MCP.
6. Re-run this module file's steps to verify.

