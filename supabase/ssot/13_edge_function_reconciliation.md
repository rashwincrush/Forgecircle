# Phase 0B — Edge Function Reconciliation (Corrected)

**Generated:** 2026-07-26 (corrected per Ashwin's audit and ADR Option 2)
**Purpose:** One authoritative list of all 31 Edge Functions with exact dispositions. No count conflicts.
**ADR:** Option 2 approved — `institute_owner > tenant_admin > admin`. Target Edge Function authorization uses explicit permission checks via RPCs: `has_tenant_permission()` and `has_platform_permission()`. Role-bundling helpers are transitional only.

## Summary

| Category | Count |
|---|---|
| Total Edge Functions in repo | **31** (including `_shared` utilities and config files) |
| Edge Functions with legacy auth (must rewrite) | **16** |
| Edge Functions without legacy auth (migrate as-is) | **15** |
| **Total actual functions** | **31** |

## The 16 Edge Functions requiring rewrite

| # | Function | Auth method today | Canonical permission required | Target RPC/helper | Tenant context source | Migration disposition | Test case |
|---|---|---|---|---|---|---|---|
| 1 | `admin-invite-user` | `callerProfile.role !== 'admin' && callerProfile.role !== 'super_admin'` + `tenant_memberships.role` check | `tenant:users.invite` | `has_tenant_permission(tenant_id, 'users.invite')` RPC | `tenant_memberships.tenant_id` | REWRITE | Invite user as non-admin → 403; as tenant_admin → 200 |
| 2 | `founder-roleplay-swap` | `callerProfile.role !== 'super_admin'` (9 refs) | `platform:roleplay.swap` | `is_platform_admin(auth.uid())` RPC | N/A (platform-scoped) | REWRITE | Swap as non-platform-admin → 403; as platform_admin → 200 |
| 3 | `configure-smtp` | `ALLOWED_ROLES = ['admin', 'super_admin']` | `platform:smtp.configure` | `is_platform_admin(auth.uid())` RPC | N/A (platform-scoped) | REWRITE | Configure as non-admin → 403; as platform_admin → 200 |
| 4 | `send-resend-email` | `ALLOWED_ROLES = ['admin', 'super_admin']` | `platform:email.send` | `is_platform_admin(auth.uid())` RPC | N/A (platform-scoped) | REWRITE | Send as non-admin → 403; as platform_admin → 200 |
| 5 | `security-alert` | `['admin', 'super_admin'].includes(profile.role)` | `tenant:security.alerts` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Alert as non-admin → 403; as admin → 200 |
| 6 | `send-whatsapp-notification` | `['admin', 'super_admin'].includes(senderRole)` | `tenant:messages.send` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Send as non-admin → 403; as admin → 200 |
| 7 | `ai-job-post-assistant` | `allowedRoles = ['employer', 'admin', 'super_admin']` + `profile.is_admin` | `tenant:jobs.ai_post` | `has_tenant_permission(tenant_id, 'jobs.ai_post')` RPC | `tenant_memberships.tenant_id` | REWRITE | Post as student → 403; as employer → 200 |
| 8 | `send-templated-email` | `callerProfile.role !== 'admin' && callerProfile.role !== 'super_admin'` | `platform:email.send_templated` | `is_platform_admin(auth.uid())` RPC | N/A (platform-scoped) | REWRITE | Send as non-admin → 403; as platform_admin → 200 |
| 9 | `admin-narrative` | `profile.role !== 'admin' && profile.role !== 'super_admin'` | `tenant:narratives.manage` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Generate as non-admin → 403; as admin → 200 |
| 10 | `storage-backup` | `['admin', 'super_admin'].includes(profile.role)` | `platform:storage.backup` | `is_platform_admin(auth.uid())` RPC | N/A (platform-scoped) | REWRITE | Backup as non-admin → 403; as platform_admin → 200 |
| 11 | `google-calendar-integration` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` | `tenant:mentorship.calendar` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Access as non-admin → 403; as admin → 200 |
| 12 | `send-job-notification` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` | `tenant:jobs.notify` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Notify as non-admin → 403; as admin → 200 |
| 13 | `send-mentorship-notification` | `callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin'` | `tenant:mentorship.notify` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Notify as non-admin → 403; as admin → 200 |
| 14 | `send-event-broadcast` | `profile?.role === 'admin' || profile?.role === 'super_admin'` | `tenant:events.broadcast` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Broadcast as non-admin → 403; as admin → 200 |
| 15 | `send-external-notification` | `callerRole === 'admin' || callerRole === 'super_admin'` | `tenant:notifications.send` | `is_admin_like(auth.uid())` RPC | `profiles.tenant_id` | REWRITE | Send as non-admin → 403; as admin → 200 |
| 16 | `set-role` | Calls `set_own_role()` RPC which writes `profiles.role` | `tenant:role.set_own` | Rewrite `set_own_role()` to set `tenant_memberships.tenant_role` instead of `profiles.role` | `tenant_memberships.tenant_id` | REWRITE (RPC + Edge Function) | Set role as new user → verify `tenant_memberships.tenant_role` updated, NOT `profiles.role` |

## The 15 Edge Functions migrating as-is

| # | Function | Auth method | Disposition | Notes |
|---|---|---|---|---|
| 1 | `email-unsubscribe` | Token-based (no role check) | M-ASIS | Unsubscribe via token |
| 2 | `email-webhook` | Webhook signature (service role) | M-ASIS | Email provider webhook |
| 3 | `email-worker` | Service role (processes queue) | M-ASIS | Background email worker |
| 4 | `find-mentor-match` | Service role | M-ASIS | Mentor matching algorithm |
| 5 | `generate-alert-suggestions` | Service role | M-ASIS | Alert generation |
| 6 | `generate-profile` | Service role / user-scoped | M-ASIS | Profile generation |
| 7 | `graduation-transition-agent` | Service role | M-ASIS | Transition agent |
| 8 | `import-processor` | Service role | M-ASIS | CSV import processing |
| 9 | `process-email-action` | Token-based | M-ASIS | Email action processing |
| 10 | `send-event-reminders` | Service role | M-ASIS | Event reminder cron |
| 11 | `smart-digest-summary` | Service role | M-ASIS | Digest summary |
| 12 | `tone-rewrite` | User-scoped (no role check) | M-ASIS | AI tone rewrite |
| 13 | `whatsapp-webhook` | Webhook signature | M-ASIS | WhatsApp webhook |
| 14 | `_shared` | Shared utilities (imported by others) | M-ASIS | CORS, rate limiting, validation |
| 15 | `deno.json` / `deno.lock` | Config files (not functions) | N/A | Deno configuration |

## Count reconciliation

Previous conflicting counts:
- Handoff packet said "16 Edge Functions require rewrite"
- External dependency manifest said "15 with legacy auth, 16 without"
- `set-role` was labeled "NEEDS REVIEW" then changed to REWRITE

**Corrected authoritative count:**
- 16 Edge Functions require rewrite (including `set-role` which calls `set_own_role()` that writes `profiles.role`)
- 15 Edge Functions migrate as-is
- Total: 31 Edge Functions in repo

The `set-role` Edge Function is now explicitly part of the canonical rewrite set. It calls `set_own_role()` which is one of the 190 M-REWRITE database functions. The Edge Function itself doesn't need code changes (it already delegates to the RPC), but the `set_own_role()` RPC must be rewritten to set `tenant_memberships.tenant_role` instead of `profiles.role`.
