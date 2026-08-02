Frontend RPC SSOT coverage (current):
  Source-code .rpc() calls found: 338
  Hardcoded rpcs.test.js list: 213
  Total unique RPCs referenced: 355
  Present in DB: 340
  Missing in DB: 15
  Coverage: 95.8%

Missing RPCs (15):
  - admin_list_profiles_for_approval
  - advance_recurring_schedule
  - cancel_recurring_schedule
  - create_recurring_schedule
  - get_applicant_profile_for_job
  - get_applications_for_job_v2
  - get_mentors_for_current_mentee
  - get_mentorship_session_history
  - get_my_recurring_schedules
  - get_profile_view_stats
  - get_rsvp_rate
  - get_signed_avatar_urls
  - get_tenant_second_locale
  - is_session_revoked
  - mentorship_request_respond_v2
