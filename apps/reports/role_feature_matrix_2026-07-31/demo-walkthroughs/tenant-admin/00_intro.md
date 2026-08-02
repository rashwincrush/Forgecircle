# Institute Admin — Demo Introduction

**Role:** `tenant_admin`  
**Layer:** Tenant  
**Home path:** `/admin-dashboard`

## Test account

- Email env var: `$V2_TENANT_A_TENANT_ADMIN_EMAIL` (from `apps/web/.env.e2e.local`)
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
EMAIL=$(grep V2_TENANT_A_TENANT_ADMIN_EMAIL apps/web/.env.e2e.local | cut -d= -f2-)
PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)
curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \
  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" | python3 -c "import json,sys; d=json.load(sys.stdin); print('LOGIN OK' if 'access_token' in d else f'FAIL: {d}')"
```

## Cross-functional capabilities to spot-check

- [x] Admin Console
- [ ] Super-Admin Actions
- [ ] Platform Level
- [ ] Platform Support Queue
- [x] Manage Placement
- [ ] Manage Tenants
- [x] Manage Tenant Members
- [ ] Invite Platform Users
- [ ] View-As / Impersonation
- [ ] Data Upload
- [ ] Data Download
- [ ] Data Export
- [ ] Data Import


## Known canonical source gaps for this role

- tenant_admin seed lacks `mentorship.request`; mentorship nav may be hidden.


## Module files for this role

- [Home / Dashboard (Read)](home-dashboard.md)
- [Directory (Read)](directory.md)
- [Jobs & Opportunities (Full)](jobs-opportunities.md)
- [Companies (Full)](companies.md)
- [Placements (Full)](placements.md)
- [Outcome Evidence Center (Read)](outcome-evidence-center.md)
- [Mentorship (Full)](mentorship.md)
- [Events (Full)](events.md)
- [Groups (Full)](groups.md)
- [Alumni Giving (Full)](alumni-giving.md)
- [Messaging (Read)](messaging.md)
- [News (Full)](news.md)
- [Notifications (Full)](notifications.md)
- [Profile (Read)](profile.md)
- [Privacy Center (Full)](privacy-center.md)
- [Admin Console (Full)](admin-console.md)
- [Internationalization (i18n) (Read)](internationalization-i18n.md)


## Logout

1. Click the user avatar / logout button.
2. Confirm redirect to `/login?test-mode=1`.
3. Clear `localStorage`/`sessionStorage` if using `test-mode=1`.
4. No console errors on logout.
