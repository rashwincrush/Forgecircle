# Platform Owner — Demo Introduction

**Role:** `platform_owner`  
**Layer:** Platform  
**Home path:** `/super-admin-dashboard`

## Test account

- Email env var: `$V2_PLATFORM_OWNER_EMAIL` (from `apps/web/.env.e2e.local`)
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
EMAIL=$(grep V2_PLATFORM_OWNER_EMAIL apps/web/.env.e2e.local | cut -d= -f2-)
PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \
  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" | python3 -c "import json,sys; d=json.load(sys.stdin); print('LOGIN OK' if 'access_token' in d else f'FAIL: {d}')"
```

## Cross-functional capabilities to spot-check

- [x] Admin Console
- [x] Super-Admin Actions
- [x] Platform Level
- [x] Platform Support Queue
- [ ] Manage Placement
- [x] Manage Tenants
- [ ] Manage Tenant Members
- [x] Invite Platform Users
- [x] View-As / Impersonation
- [ ] Data Upload
- [ ] Data Download
- [ ] Data Export
- [ ] Data Import


## Known canonical source gaps for this role

- platform_owner platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.


## Module files for this role

- [Home / Dashboard (Read)](home-dashboard.md)
- [Support Console (Read)](support-console.md)
- [Admin Console (Full)](admin-console.md)
- [Platform Operations (Full)](platform-operations.md)
- [Internationalization (i18n) (Read)](internationalization-i18n.md)


## Logout

1. Click the user avatar / logout button.
2. Confirm redirect to `/login?test-mode=1`.
3. Clear `localStorage`/`sessionStorage` if using `test-mode=1`.
4. No console errors on logout.
