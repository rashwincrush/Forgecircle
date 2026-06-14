# Stage 6: E2E SETUP — Groups/Chapters Module
**Personas:** @QAEngineer, @AutomationArchitect

## Existing Fixtures
- `frontend/tests/e2e/groups-lifecycle.spec.ts` — 4 tests
- `frontend/tests/e2e/groups-posts-comments.spec.ts` — 2 tests
- `frontend/tests/e2e/mentorship/global-setup.ts` — shared global setup
- Playwright config: `frontend/playwright.config.ts` (baseURL localhost:3000, workers 1)

## Existing Test Selectors (from code inspection)
- `data-testid="create-group-form"`
- `data-testid="group-name-input"`
- `data-testid="admin-only-posts-checkbox"`
- `data-testid="sidebar"` (navigation)

## Missing Fixtures Needed
1. Group creation fixture (seed test group + admin member)
2. Membership fixture (seed alumni members for test users)
3. Post/comment fixture (seed sample content)
4. Admin user fixture (ensure test admin for approval flows)

## Realistic E2E Scenarios to Implement
1. **Group Creation Flow**: Alumni creates group → pending → admin approves → visible
2. **Public Join**: User joins public group → posts → comments
3. **Private Join**: User requests → admin approves → member
4. **Poll Lifecycle**: Admin creates poll → members vote → close → results
5. **Resource Lifecycle**: Admin uploads → member downloads
6. **Archive Flow**: Admin archives → non-members see archived state
7. **Rate Limit**: 6th group creation blocked
8. **Employer Block**: Employer cannot access `/groups`
9. **RLS Proof**: Attempt unauthorized mutation via direct API call

## Blockers
- No dedicated group seed script exists (only `seed-mentorship-e2e.js` for mentorship)
- Test accounts are hardcoded (`forgeash320@gmail.com` / `Ashwin@12345`)
- Need fixture isolation to avoid cross-test pollution
