Frontend RPC SSOT coverage (current):
  Source-code .rpc() calls found: 338
  Hardcoded rpcs.test.js list: 213
  Total unique RPCs referenced: 355
  Present in DB: 325
  Missing in DB: 30
  Coverage: 91.5%

Missing RPCs (30):
  - admin_count_profiles_for_approval
  - admin_create_invitation
  - admin_get_profile_approval_audit
  - admin_list_profiles_for_approval
  - admin_resend_invitation
  - admin_revoke_invitation
  - advance_recurring_schedule
  - approve_super_admin_change
  - cancel_recurring_schedule
  - check_account_lockout
  - check_password_history
  - confirm_event_payment
  - create_recurring_schedule
  - get_applicant_profile_for_job
  - get_applications_for_job_v2
  - get_mentors_for_current_mentee
  - get_mentorship_session_history
  - get_my_recurring_schedules
  - get_org_branding
  - get_profile_view_stats
  - get_rsvp_rate
  - get_signed_avatar_urls
  - get_tenant_second_locale
  - get_user_sessions
  - is_session_revoked
  - mentorship_request_respond_v2
  - submit_event_feedback
  - upsert_my_achievement
  - validate_invitation_token
  - verify_event_payment
