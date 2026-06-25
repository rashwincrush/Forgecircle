# Black-Box Testing Policy

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `ebc0248f66db54df0c5eb87126ebfd824f84d5b9`

---

## Policy Statement

Product behavior must be validated through app-facing interfaces only. Direct database inspection or MCP SQL queries are not counted as evidence that a product feature works for a real user.

## MCP/Supabase Allowed Uses

MCP and direct Supabase access are permitted only for:

- Database setup and fixture creation
- Account creation and verification
- Schema, RLS, RPC, and feature-flag inspection
- Non-destructive database fixes
- Edge function inspection
- Precondition verification before testing

## MCP/Supabase NOT Allowed as Product Test Evidence

- Direct SQL queries to prove product behavior
- Direct `auth.users` / `profiles` table inspection as pass/fail criteria
- Manual DB assertions as proof that the UI/API works
- Backend-only state checks without an app-facing call

## Layer 1 — API Behavior Tests

API tests must use only the interfaces a real authenticated user would use:

- Supabase JS client with anon/authenticated session
- Frontend API wrappers
- App RPC calls through the normal app client
- HTTP/API calls exposed to the app
- Authenticated user session behavior

## Layer 2 — UI Human-Like Tests

UI tests must use Playwright/browser automation and behave like a real human:

- Open the login page
- Enter email and password
- Click the login button
- Navigate menus and dashboard links
- Click placement pages and buttons
- Create, search, view, edit through the UI
- Verify buttons, forms, modals, tables, empty states, toasts, errors, redirects, and permissions
- Verify blocked pages through UI navigation
- Verify role-specific navigation visibility
- Verify user experience, not just database state

## Reporting Requirement

Every test result must include:

- The exact API/RPC or UI flow tested
- The authenticated role used
- Expected behavior
- Actual behavior
- Pass/fail status
- Failure category (auth, permission, feature flag, route, RPC, data, or test setup)

## Secret Safety

- No passwords printed
- No service-role keys, JWTs, API keys, or tokens printed
- Env values used locally only

---

**Policy in effect for this session and all subsequent placement validation work.**
