# ACTIVITY LOGS AND JOB LEAD POLICY FOUNDATION REPORT

Created: 2026-06-10 08:57 IST  
Last Updated: 2026-06-10 09:02 IST  
Branch: main  
Commit: 8f494dc  
Mode: Feature Freeze / Deep Foundation Regression + Product Policy Correction  
Status: Blocked  
Gate: ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_FOUNDATION_GATE  
Assessor: Devin / FADOS V4

## Personas Invoked

- @FounderCEO
- @ProductManager
- @DebugDeep
- @DatabaseRLS
- @SecurityAudit
- @SaaSArchitect
- @QAEngineer
- @ReleaseOps
- @EvidenceScribe

## Baseline

- Branch: `main`
- Starting commit: `8f494dc`
- Working tree at baseline: unrelated untracked docs/status-check files existed and were left untouched.
- Remote Supabase project ref: `sjksibkuxvduuuvakwqx`
- 400-error RCA migrations present: `20260610_fix_is_site_admin_security_definer.sql`, `20260610_fix_jwt_role_claim_path.sql`, `20260610_fix_notifications_type_constraint.sql`, `20260610_fix_set_application_status_activity_log_columns.sql`
- Live DB verification: 400-error RCA functions and notification constraint were live-verified in previous gate; this gate additionally live-verified new job policy support columns and `set_application_status` authorization behavior.
- Current application-management route before fix: employer, admin, super_admin, alumni could reach management routes depending on path.
- Current application-management route after fix: normal route access is `employer` only.

## RCA Regression Summary

The previous status-change 400 was a layered backend contract failure, not a frontend parameter issue. This gate continued from that root cause and targeted the remaining high-risk contracts:

- `activity_logs` active schema uses `profile_id`, not `user_id`.
- `activity_logs.entity_id` is `text`; UUIDs must be cast.
- Application-management RPCs must not allow alumni/admin/super_admin to act as employer managers.
- Alumni-shared jobs require explicit attribution and approval state support before broad Founder UAT.

## Activity Logs Functions Fixed

Implemented in migration:

- `end_impersonation()` now writes `activity_logs(profile_id, action, entity_type, entity_id, details, created_at)`.
- Impersonation log metadata keeps `target_user_id` and omits target email/name.
- `set_application_status()` writes `profile_id` and `entity_id::text`.

Not fully completed in migration due to limited safe live-function context in this gate:

- `withdraw_application()`
- `withdraw_offer()`
- `update_mentorship_goals()`
- `toggle_mentorship_goal()`
- `submit_mentorship_feedback()`
- `start_impersonation()`
- `request_data_export()`

## Notification Contract Status

- `chk_notifications_type` includes `job_application_status_change`, `job_approved`, `job_approval`, `new_message`, and related job/message types needed by changed flows.
- `notification_type_enum` still lags behind the text constraint and only contains 16 enum labels.
- Current `notifications.type` is text-constrained, so the lagging enum is documented as a schema debt item unless another table/function still uses the enum directly.
- `frontend/database.types.ts` should be regenerated after the new job columns are accepted into the migration stream.

## Old Job Policy vs New Job Policy

Old policy risk:

- Alumni/admin/super_admin appeared in application-management frontend route allowlists.
- Core status RPCs allowed job owner or admin-style access.
- Existing jobs schema mixed `posted_by`, `created_by`, `user_id`, and approval fields without explicit origin semantics.

New enforced foundation:

- Alumni are job lead/source contributors.
- Employer is the only normal hiring/application manager.
- Admin/super_admin are governance/moderation/approval roles, not employer-style application managers.
- Students are viewers/applicants/messengers within safety limits.
- Visitor, pending, rejected, and blocked users have no protected messaging/application access.

## Final Policy Matrix

| Action | Visitor | Pending | Rejected | Blocked | Student | Alumni | Employer | Admin | Super Admin |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| create job lead | No | No | No | No | No | Yes | No | Yes | Yes |
| create employer-owned job | No | No | No | No | No | No | Yes | No | No |
| edit own job lead | No | No | No | No | No | Draft/Pending/Rejected only | No | Moderate | Moderate |
| submit job lead for review | No | No | No | No | No | Yes | No | Yes | Yes |
| approve job lead | No | No | No | No | No | No | No | Yes | Yes |
| reject job lead with reason | No | No | No | No | No | No | No | Yes | Yes |
| archive/moderate job lead | No | No | No | No | No | No | No | Yes | Yes |
| publish job lead | No | No | No | No | No | No | No | Yes | Yes |
| view approved job lead | Public-safe only if enabled | No | No | No | Yes | Yes | Yes | Yes | Yes |
| view alumni profile from job lead | Public/privacy-safe | No | No | No | Yes | Yes | Yes | Yes | Yes |
| Message Alumni | No | No | No | No | Yes | Yes | Yes | Yes | Yes |
| apply externally | Public-safe link only if enabled | No | No | No | Yes | Yes | Yes | Yes | Yes |
| apply internally | No | No | No | No | Yes | No | No | No | No |
| view applicants | No | No | No | No | No | No | Own employer jobs only | No | No |
| change application status | No | No | No | No | No | No | Own employer jobs only | No | No |
| shortlist/reject/interview/offer | No | No | No | No | No | No | Own employer jobs only | No | No |
| send offer letter | No | No | No | No | No | No | Own employer jobs only | No | No |
| withdraw/close job | No | No | No | No | No | Own job lead only | Own employer jobs | Moderate | Moderate |
| convert lead to employer-owned | No | No | No | No | No | No | Claim after approval | Yes | Yes |
| view audit trail | No | No | No | No | No | Own safe records | Own safe records | Yes | Yes |

## Database / Model Changes

Added minimal fields to `public.jobs`:

- `shared_by_profile_id`
- `raw_job_text`
- `job_origin`
- `employer_owner_id`
- `application_management_enabled`
- `external_apply_url`
- `archived_at`
- `archived_by`

Added constraints:

- `jobs_job_origin_chk`
- `jobs_application_management_origin_chk`

Added helper:

- `app_can_manage_job_applications(job_id, user_id)`

## RLS / Authorization Changes

- Backend RPC authorization now has an explicit employer-owner helper.
- `set_application_status()` live behavior verified:
  - employer owner: succeeds inside rollback transaction
  - admin test principal: denied with `Not authorized`
- Full RLS policy rewrite for job lead create/edit/review is still pending.

## Frontend Route / Permission Changes

Updated:

- `/jobs/applications`
- `/jobs/applications/:id`
- `/jobs/:jobId/manage`
- `/jobs/:id/applications`

Normal route access is now `allowRoles={['employer']}`.

Not completed:

- Job card/detail `Shared by [Alumni Name]` rendering.
- `Message Alumni` CTA.
- Admin job-lead review queue UI.
- Rejection reason display for sharer.

## RPC Authorization Changes

Completed:

- `set_application_status()` now requires `app_can_manage_job_applications()`.
- `bulk_set_application_status()` was live-patched to require employer-owned authorization.
- `app_can_manage_job_applications()` excludes alumni/admin/super_admin normal management.

Pending:

- `send_offer_letter()` migration definition still needs to be fully replaced with employer-only helper.
- `update_job_application_status()` needs the same helper check if still callable.
- Job lead approval/rejection/moderation RPCs need final dedicated implementations.

## Message Alumni Safety Behavior

Not implemented in this gate. Required final behavior remains:

- Button label exactly `Message Alumni`.
- Internal ForgeCircle messaging only.
- No alumni phone/email exposed by default.
- Only approved logged-in users can use it.
- Pending/rejected/blocked/anonymous users are blocked or redirected.
- Message metadata includes safe job context only.
- No application/candidate data is sent to alumni.

## Test Matrix Result

| Test | Result |
|---|---|
| Activity log schema inspected | Pass |
| Job model support columns live | Pass |
| Employer-owned status update rollback-safe simulation | Pass |
| Admin employer-style status update denied | Pass |
| Alumni job lead full UI flow | Not complete |
| Message Alumni safety | Not complete |
| Notification constraint for status change | Pass |
| Notification enum parity | Gap |
| Build | Inconclusive: `npm run build` started but the CLI detached/stalled before a completion line; build wrapper processes started by this gate were stopped |

## Files Changed

- `frontend/src/App.js`
- `supabase/migrations/20260610_fix_remaining_activity_logs_contract.sql`
- `supabase/migrations/20260610_fix_remaining_activity_logs_contract_rollback.sql`
- `docs/release/ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_FOUNDATION_REPORT.md`

## Migrations Created

- `supabase/migrations/20260610_fix_remaining_activity_logs_contract.sql`
- `supabase/migrations/20260610_fix_remaining_activity_logs_contract_rollback.sql`

## Remaining Risks By Layer

- Database: several named activity-log functions still require exact-function replacement.
- RLS: job lead create/edit/review policies need a complete pass.
- RPC: offer-letter and alternate status RPCs need employer-only helper enforcement.
- Frontend: attribution, `Message Alumni`, and admin review queue are not complete.
- Types: `frontend/database.types.ts` needs regeneration.
- Notifications: `notification_type_enum` remains stale compared with text constraint.
- Build: needs a clean captured build run before any UAT decision.

## Founder Manual UAT Decision

Founder Manual UAT should not proceed yet.

## Final Verdict

`ACTIVITY_LOGS_AND_JOB_LEAD_POLICY_BLOCKED_APPROVAL_WORKFLOW`

## Exact Next Gate

`JOB_LEAD_APPROVAL_MESSAGE_ALUMNI_AND_REMAINING_ACTIVITY_LOGS_COMPLETION_GATE`
