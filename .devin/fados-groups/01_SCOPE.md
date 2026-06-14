# Stage 1: SCOPE — Groups/Chapters Module
**Personas:** @FounderCEO, @ProductManager

## Boundaries
- **Area:** All user-facing and admin-facing functionality related to Groups/Chapters
- **Pages:** `/groups`, `/groups/new`, `/groups/:id`, `/groups/:id/manage`, `/admin/groups`
- **Sub-modules:** Directory, Detail (Posts, Members, Announcements, Polls, Resources, Campaigns), Management, Admin Review
- **Integrations:** News, Campaigns/Alumni Giving, Storage, Realtime, Notifications

## Success Criteria
1. Alumni/admin can create groups (rate-limited)
2. Lifecycle: pending → approved → active → archived
3. Membership: join/approve/reject/promote/remove/leave
4. Content: posts, comments (realtime), polls, resources, announcements
5. Role-based access: site admin, group admin, member, non-member, blocked user
6. Employers and unapproved users blocked at UI, API, and DB layers
7. E2E tests cover creation, join, content, and admin flows
