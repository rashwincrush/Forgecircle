-- ============================================================================
-- Migration: seed_notification_registry_part2
-- Created: 2026-08-03
-- Purpose: Seed the notification_type_registry with all 78 notification types.
--          Part 2: Mentorship + Groups + Moderation + News + Misc (38 types)
-- ============================================================================

INSERT INTO public.notification_type_registry (type, module, category, display_name, description, severity, audience, is_bell_worthy, is_bell_visible, default_link, email_template_key, default_channels, frontend_severity, toast_worthy, action_required)
VALUES
-- ─── MENTORSHIP (category: mentorship, module: mentorship) ───
('mentorship',                          'mentorship', 'mentorship', 'Mentorship Notification',      'Generic mentorship notification',              'P2_medium', 'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'info',    false, false),
('mentorship_request',                  'mentorship', 'mentorship', 'Mentorship Request',         'New mentorship request received',             'P2_medium', 'user', true,  true, '/mentorship?tab=requests',             'mentorship_request',  ARRAY['in_app','email'], 'info',    true, true),
('mentorship_accepted',                  'mentorship', 'mentorship', 'Mentorship Accepted',        'Mentorship request accepted',                 'P3_low',    'user', true,  true, '/mentorship',                          'mentorship_response', ARRAY['in_app','email'], 'success', false, false),
('mentorship_request_accepted',          'mentorship', 'mentorship', 'Mentorship Request Accepted','Mentorship request has been accepted',         'P1_high',   'user', true,  true, '/mentorship',                          'mentorship_response', ARRAY['in_app','email'], 'success', true, false),
('mentorship_request_rejected',          'mentorship', 'mentorship', 'Mentorship Request Rejected','Mentorship request has been rejected',         'P2_medium', 'user', true,  true, '/mentorship',                          'mentorship_response', ARRAY['in_app','email'], 'warning', true, false),
('mentorship_request_expired',           'mentorship', 'mentorship', 'Mentorship Request Expired', 'Mentorship request has expired',               'P3_low',    'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'info',    false, false),
('mentorship_request_created',           'mentorship', 'mentorship', 'Mentorship Request Created', 'Mentorship request was created',               'P3_low',    'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'info',    false, false),
('mentorship_request_confirmation',      'mentorship', 'mentorship', 'Mentorship Request Confirmation','Confirmation that request was sent',        'P4_bulk',    'user', false, false, '/mentorship',                          NULL,                  ARRAY['in_app'], 'info',    false, false),
('mentorship_request_cancelled_by_user', 'mentorship', 'mentorship', 'Mentorship Request Cancelled','Mentorship request cancelled by user',        'P3_low',    'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'info',    false, false),
('mentorship_relationship_started',      'mentorship', 'mentorship', 'Mentorship Started',         'Mentorship relationship has started',          'P3_low',    'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'success', false, false),
('mentorship_relationship_completed',    'mentorship', 'mentorship', 'Mentorship Completed',      'Mentorship relationship completed',            'P3_low',    'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'success', false, false),
('mentorship_relationship_terminated',   'mentorship', 'mentorship', 'Mentorship Terminated',     'Mentorship relationship terminated',           'P2_medium', 'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'warning', false, false),
('mentorship_capacity_full',             'mentorship', 'mentorship', 'Mentor Capacity Full',      'Mentor has reached capacity',                  'P2_medium', 'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app'], 'warning', false, false),
('mentor_approved',                      'mentorship', 'mentorship', 'Mentor Approved',           'Mentor application approved by admin',         'P1_high',   'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app','email'], 'success', true, false),
('mentor_rejected',                      'mentorship', 'mentorship', 'Mentor Rejected',           'Mentor application rejected by admin',         'P1_high',   'user', true,  true, '/mentorship',                          NULL,                  ARRAY['in_app','email'], 'warning', true, false),

-- ─── GROUPS (category: groups, module: groups) ───
('group',                        'groups', 'groups', 'Group Notification',         'Generic group notification',                   'P2_medium', 'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'info',    false, false),
('group_join_request',           'groups', 'groups', 'Group Join Request',        'Someone requested to join a group',           'P2_medium', 'admin', true,  true,  '/groups',                    'groups_join_request',         ARRAY['in_app','email'], 'info',    false, true),
('group_join_approved',          'groups', 'groups', 'Group Join Approved',       'Group join request approved',                 'P3_low',    'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'success', false, false),
('group_join_rejected',          'groups', 'groups', 'Group Join Rejected',       'Group join request rejected',                 'P3_low',    'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'warning', false, false),
('group_membership_approved',    'groups', 'groups', 'Group Membership Approved', 'Group membership approved',                   'P3_low',    'user',  true,  true,  '/groups',                    'groups_membership_approved',  ARRAY['in_app','email'], 'success', false, false),
('group_membership_rejected',    'groups', 'groups', 'Group Membership Rejected', 'Group membership rejected',                   'P3_low',    'user',  true,  true,  '/groups',                    'groups_membership_rejected', ARRAY['in_app','email'], 'warning', false, false),
('group_admin_risk',             'groups', 'groups', 'Group Admin Risk',          'Group admin risk alert',                      'P1_high',   'admin', true,  true,  '/admin/worklist',            NULL,                          ARRAY['in_app'], 'warning', false, true),
('group_invite_received',        'groups', 'groups', 'Group Invite Received',    'You received a group invite',                 'P2_medium', 'user',  true,  true,  '/groups',                    'group_invite',                ARRAY['in_app','email'], 'info',    true, true),
('group_invite_accepted',        'groups', 'groups', 'Group Invite Accepted',     'Group invite was accepted',                   'P3_low',    'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'info',    false, false),
('group_approved',               'groups', 'groups', 'Group Approved',            'Group has been approved by admin',            'P2_medium', 'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'success', false, false),
('group_rejected',               'groups', 'groups', 'Group Rejected',            'Group has been rejected by admin',            'P2_medium', 'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'warning', false, false),
('group_deleted',                'groups', 'groups', 'Group Deleted',             'Group has been deleted',                      'P1_high',   'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'warning', false, false),
('batch_chapter_auto_add',       'groups', 'groups', 'Batch Chapter Auto-Add',    'Auto-added to batch chapter',                  'P3_low',    'user',  true,  true,  '/groups',                    NULL,                          ARRAY['in_app'], 'info',    false, false),
('batch_chapter_suggestion',      'groups', 'groups', 'Batch Chapter Suggestion',  'Suggested batch chapter to join',              'P4_bulk',   'user',  false, false, '/groups',                    NULL,                          ARRAY['in_app'], 'info',    false, false),

-- ─── MODERATION (category: admin_system, module: moderation) ───
('moderation_warning',   'moderation', 'admin_system', 'Moderation Warning',    'User has received a warning',                  'P1_high',   'user',  true,  true,  '/profile',                  NULL,                          ARRAY['in_app','email'], 'warning', true, true),
('moderation_reported',  'moderation', 'admin_system', 'Content Reported',      'Content has been reported',                    'P2_medium', 'admin', true,  true,  '/admin/worklist',           NULL,                          ARRAY['in_app','email'], 'warning', false, true),
('moderation_escalation','moderation', 'admin_system', 'Moderation Escalation', 'User has 3+ warnings — review for block',     'P0_critical','admin',true,  true,  '/admin/worklist',           NULL,                          ARRAY['in_app','email'], 'critical',true, true),
('moderation_blocked',   'moderation', 'admin_system', 'User Blocked',          'User has been blocked',                       'P1_high',   'user',  true,  true,  '/profile',                  NULL,                          ARRAY['in_app','email'], 'critical',true, false),
('moderation_reinstated','moderation', 'admin_system', 'User Reinstated',       'User has been reinstated',                     'P2_medium', 'user',  true,  true,  '/profile',                  NULL,                          ARRAY['in_app','email'], 'success', true, false),

-- ─── NEWS / CONTENT (category: admin_system — no news category in enum) ───
('news_published',           'system', 'admin_system', 'News Published',          'New news article published',                   'P4_bulk',   'user',  false, false, '/news',                     NULL,                          ARRAY['in_app'], 'info',    false, false),
('content_approved',         'system', 'admin_system', 'Content Approved',       'Content has been approved',                    'P3_low',    'user',  true,  true,  '/content',                  NULL,                          ARRAY['in_app'], 'success', false, false),
('content_rejected',         'system', 'admin_system', 'Content Rejected',       'Content has been rejected',                    'P3_low',    'user',  true,  true,  '/content',                  NULL,                          ARRAY['in_app'], 'warning', false, false),

-- ─── ALUMNI GIVING / CONTRIBUTIONS ───
('alumni_giving_contribution','system', 'admin_system', 'Alumni Giving Contribution','Alumni giving contribution verified',       'P3_low',    'user',  true,  true,  '/alumni-giving',            NULL,                          ARRAY['in_app'], 'success', false, false)
ON CONFLICT (type) DO UPDATE SET
  module = EXCLUDED.module,
  category = EXCLUDED.category,
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  severity = EXCLUDED.severity,
  audience = EXCLUDED.audience,
  is_bell_worthy = EXCLUDED.is_bell_worthy,
  is_bell_visible = EXCLUDED.is_bell_visible,
  default_link = EXCLUDED.default_link,
  email_template_key = EXCLUDED.email_template_key,
  default_channels = EXCLUDED.default_channels,
  frontend_severity = EXCLUDED.frontend_severity,
  toast_worthy = EXCLUDED.toast_worthy,
  action_required = EXCLUDED.action_required,
  is_active = true,
  updated_at = now();
