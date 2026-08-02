# Placement Officer — Demo Introduction

**Role:** `placement_officer`  
**Layer:** Tenant  
**Home path:** `/placement-dashboard`

## Test account

- Email env var: `$V2_TENANT_A_PLACEMENT_OFFICER_EMAIL` (from `apps/web/.env.e2e.local`)
- Password env var: `$CANONICAL_TEST_PASSWORD`
- Login URL: `/login?test-mode=1`

**Do not print credential values in logs or screenshots.**

## Environment verification (before every demo)

- [ ] Vite dev server running on `:3000`
- [ ] `apps/web/.env` points to production Supabase
- [ ] `apps/web/.env.e2e.local` has the role email and `CANONICAL_TEST_PASSWORD`
- [ ] Playwright + Chromium installed
- [ ] ForgeCircle MCP enabled for DB investigation

Quick production auth test:
```bash
ANON_KEY=$(grep REACT_APP_SUPABASE_ANON_KEY apps/web/.env | cut -d= -f2-)
EMAIL=$(grep V2_TENANT_A_PLACEMENT_OFFICER_EMAIL apps/web/.env.e2e.local | cut -d= -f2-)
PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \
  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" | python3 -c "import json,sys; d=json.load(sys.stdin); print('LOGIN OK' if 'access_token' in d else f'FAIL: {d}')"
```

## Cross-functional capabilities to spot-check

- [ ] Admin Console
- [ ] Super-Admin Actions
- [ ] Platform Level
- [ ] Platform Support Queue
- [x] Manage Placement
- [ ] Manage Tenants
- [ ] Manage Tenant Members
- [ ] Invite Platform Users
- [ ] View-As / Impersonation
- [ ] Data Upload
- [ ] Data Download
- [ ] Data Export
- [ ] Data Import


## Known canonical source gaps for this role

- placement_officer seed lacks `jobs.manage` (test expectation).


## Module files for this role

- [Home / Dashboard (Read)](home-dashboard.md)
- [Companies (Full)](companies.md)
- [Placements (Full)](placements.md)
- [Outcome Evidence Center (Read)](outcome-evidence-center.md)
- [Events (Read)](events.md)
- [Groups (Read)](groups.md)
- [Messaging (Read)](messaging.md)
- [News (Read)](news.md)
- [Notifications (Read)](notifications.md)
- [Profile (Read)](profile.md)
- [Privacy Center (Read)](privacy-center.md)
- [Internationalization (i18n) (Read)](internationalization-i18n.md)


## Logout

1. Click the user avatar / logout button.
2. Confirm redirect to `/login?test-mode=1`.
3. Clear `localStorage`/`sessionStorage` if using `test-mode=1`.
4. No console errors on logout.
