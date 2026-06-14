# Stage 7: RUN PROOF — Groups/Chapters Module
**Personas:** @QAEngineer, @DebugDeep

## Existing E2E Results
| Spec | Tests | Coverage |
|------|-------|----------|
| `groups-lifecycle.spec.ts` | 4 | Server reachability, login, nav visibility, route guards |
| `groups-posts-comments.spec.ts` | 2 | Detail page load, tab visibility |
| **Total** | **6** | **Smoke only** |

## What Existing Tests Prove
- Server is reachable at `BASE_URL`
- Login page renders
- Approved alumni sees Groups nav item
- `/groups` page loads without crashing
- `/groups/new` is guarded for non-admins
- `/admin/groups` requires admin role
- Group detail page loads
- At least 2 tabs visible on detail page

## What Existing Tests Do NOT Prove
- Group creation works
- Membership lifecycle works
- Post/comment CRUD works
- Realtime updates work
- Poll creation/voting works
- Resource upload/download works
- Rate limiting works
- RLS blocks unauthorized access
- Employer blocking works end-to-end

## Proof Commands
```bash
# Run existing group smoke tests
cd frontend
npx playwright test tests/e2e/groups-lifecycle.spec.ts --reporter=list
npx playwright test tests/e2e/groups-posts-comments.spec.ts --reporter=list

# Run with trace for debugging
npx playwright test tests/e2e/groups-lifecycle.spec.ts --trace=on
```

## Manual QA Checklist
- [ ] Create group as alumni → appears pending
- [ ] Approve group as admin → visible to others
- [ ] Join public group → immediate member
- [ ] Join private group → pending → approve
- [ ] Post as member → visible
- [ ] Comment on post → realtime update
- [ ] Create poll as admin → vote as member
- [ ] Upload resource → download
- [ ] Archive group → read-only
- [ ] Delete group → cascade cleanup
