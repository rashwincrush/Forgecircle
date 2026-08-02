-- ============================================================================
-- Migration: missing_transactional_templates_batch2
-- Created: 2026-08-03
-- Purpose: Create P1 high priority missing transactional email templates.
--          Batch 2: Connections (2) + Messages (1) + Mentorship (5) + Groups (4) = 12 templates
-- ============================================================================

INSERT INTO public.email_templates (template_key, subject, html_body, text_body, from_email, from_name, variables, category, is_active, is_approved, version, locale, is_rtl, tenant_id)
VALUES
-- 1. connection_request_received
('connection_request_received',
 'New connection request from {{requester_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Connection Request</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#0ea5e9,#0284c7);padding:32px;text-align:center;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:24px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.profile-box{display:flex;align-items:center;gap:16px;background:#f8fafc;padding:16px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#0ea5e9;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>New Connection Request</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="profile-box"><p><strong>{{requester_name}}</strong> wants to connect with you on Forgecircle.</p></div><p>{{requester_headline}}</p><a href="{{connections_url}}" class="btn">Review Request</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

{{requester_name}} wants to connect with you on Forgecircle.

{{requester_headline}}

Review request: {{connections_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","requester_name","requester_headline","connections_url"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 2. connection_accepted
('connection_accepted',
 '{{connector_name}} accepted your connection request',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Connection Accepted</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#22c55e,#16a34a);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.btn{display:inline-block;background:#22c55e;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Connection Accepted</h1></div><div class="content"><p>Hi {{first_name}},</p><p><strong>{{connector_name}}</strong> has accepted your connection request. You can now message each other on Forgecircle.</p><a href="{{messages_url}}" class="btn">Send a Message</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

{{connector_name}} has accepted your connection request. You can now message each other on Forgecircle.

Send a message: {{messages_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","connector_name","messages_url"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 3. new_message_received
('new_message_received',
 'New message from {{sender_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>New Message</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#0ea5e9,#0284c7);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.message-preview{background:#f8fafc;border-left:4px solid #0ea5e9;padding:16px 20px;border-radius:8px;margin:16px 0;font-style:italic}.btn{display:inline-block;background:#0ea5e9;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>New Message</h1></div><div class="content"><p>Hi {{first_name}},</p><p>You have received a new message from <strong>{{sender_name}}</strong>:</p><div class="message-preview">{{message_preview}}</div><a href="{{messages_url}}" class="btn">Read & Reply</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

You have received a new message from {{sender_name}}:

"{{message_preview}}"

Read & reply: {{messages_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","sender_name","message_preview","messages_url"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 4. mentor_approved
('mentor_approved',
 'Your mentor application has been approved',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Mentor Approved</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#22c55e,#16a34a);padding:32px;text-align:center;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:24px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.success-box{background:#f0fdf4;border-left:4px solid #22c55e;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#22c55e;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Welcome, Mentor!</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="success-box"><p>Congratulations! Your mentor application has been approved.</p></div><p>You can now receive mentorship requests from students and alumni. Set your availability and expertise areas to get started.</p><a href="{{mentorship_url}}" class="btn">Set Up Your Profile</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Congratulations! Your mentor application has been approved.

You can now receive mentorship requests from students and alumni. Set your availability and expertise areas to get started.

Set up your profile: {{mentorship_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","mentorship_url"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 5. mentor_rejected
('mentor_rejected',
 'Update on your mentor application',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Mentor Application Update</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#94a3b8;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#f1f5f9;border-left:4px solid #94a3b8;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Mentor Application Update</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="info-box"><p>Thank you for your interest in becoming a mentor on Forgecircle.</p><p>Unfortunately, your application was not approved at this time.</p></div><p><strong>Reason:</strong> {{rejection_reason}}</p><p>You may reapply after addressing the feedback above.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Thank you for your interest in becoming a mentor on Forgecircle.

Unfortunately, your application was not approved at this time.

Reason: {{rejection_reason}}

You may reapply after addressing the feedback above.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","rejection_reason"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 6. mentorship_relationship_started
('mentorship_relationship_started',
 'Your mentorship with {{mentor_name}} has started',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Mentorship Started</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#6366f1,#4f46e5);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#eef2ff;border-left:4px solid #6366f1;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#6366f1;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Mentorship Started</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="info-box"><p>Your mentorship relationship with <strong>{{mentor_name}}</strong> has officially started.</p><p><strong>Duration:</strong> {{duration}}</p><p><strong>Goals:</strong> {{goals}}</p></div><p>Make the most of this opportunity. Schedule your first session soon!</p><a href="{{mentorship_url}}" class="btn">Go to Mentorship</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your mentorship relationship with {{mentor_name}} has officially started.

Duration: {{duration}}
Goals: {{goals}}

Make the most of this opportunity. Schedule your first session soon!

Go to mentorship: {{mentorship_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","mentor_name","duration","goals","mentorship_url"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 7. mentorship_relationship_completed
('mentorship_relationship_completed',
 'Mentorship with {{mentor_name}} completed',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Mentorship Completed</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#22c55e,#16a34a);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.btn{display:inline-block;background:#22c55e;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Mentorship Completed</h1></div><div class="content"><p>Hi {{first_name}},</p><p>Your mentorship relationship with <strong>{{mentor_name}}</strong> has been marked as completed.</p><p>We hope this was a valuable experience. Please consider leaving feedback and connecting with more mentors in the future.</p><a href="{{feedback_url}}" class="btn">Leave Feedback</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your mentorship relationship with {{mentor_name}} has been marked as completed.

We hope this was a valuable experience. Please consider leaving feedback and connecting with more mentors in the future.

Leave feedback: {{feedback_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","mentor_name","feedback_url"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 8. mentorship_relationship_terminated
('mentorship_relationship_terminated',
 'Mentorship with {{partner_name}} has been terminated',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Mentorship Terminated</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#f59e0b;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fffbeb;border-left:4px solid #f59e0b;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Mentorship Terminated</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>Your mentorship relationship with <strong>{{partner_name}}</strong> has been terminated.</p><p><strong>Reason:</strong> {{termination_reason}}</p></div><p>If you have questions, please contact support.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your mentorship relationship with {{partner_name}} has been terminated.

Reason: {{termination_reason}}

If you have questions, please contact support.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","partner_name","termination_reason"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 9. mentorship_capacity_full
('mentorship_capacity_full',
 'Mentorship capacity full for {{mentor_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Capacity Full</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#f59e0b;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#fffbeb;border-left:4px solid #f59e0b;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Capacity Full</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="info-box"><p>The mentor <strong>{{mentor_name}}</strong> has reached their mentee capacity and is not accepting new requests at this time.</p></div><p>Please try requesting another mentor or check back later.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

The mentor {{mentor_name}} has reached their mentee capacity and is not accepting new requests at this time.

Please try requesting another mentor or check back later.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","mentor_name"]'::jsonb,
 'mentorship', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 10. group_approved
('group_approved',
 'Your group "{{group_name}}" has been approved',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Group Approved</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#22c55e,#16a34a);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.success-box{background:#f0fdf4;border-left:4px solid #22c55e;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#22c55e;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Group Approved</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="success-box"><p>Your group <strong>{{group_name}}</strong> has been approved and is now live.</p></div><p>Members can now join and participate in your group.</p><a href="{{group_url}}" class="btn">View Group</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your group "{{group_name}}" has been approved and is now live.

Members can now join and participate in your group.

View group: {{group_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","group_name","group_url"]'::jsonb,
 'groups', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 11. group_rejected
('group_rejected',
 'Update on your group "{{group_name}}"',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Group Rejected</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#94a3b8;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#f1f5f9;border-left:4px solid #94a3b8;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Group Update</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="info-box"><p>Your group <strong>{{group_name}}</strong> was not approved at this time.</p><p><strong>Reason:</strong> {{rejection_reason}}</p></div><p>You may edit and resubmit your group for review.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your group "{{group_name}}" was not approved at this time.

Reason: {{rejection_reason}}

You may edit and resubmit your group for review.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","group_name","rejection_reason"]'::jsonb,
 'groups', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 12. group_deleted
('group_deleted',
 'Group "{{group_name}}" has been deleted',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Group Deleted</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#dc2626;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fee2e2;border-left:4px solid #dc2626;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Group Deleted</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>The group <strong>{{group_name}}</strong> that you were a member of has been deleted.</p><p><strong>Reason:</strong> {{deletion_reason}}</p></div><p>All group data has been permanently removed.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

The group "{{group_name}}" that you were a member of has been deleted.

Reason: {{deletion_reason}}

All group data has been permanently removed.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","group_name","deletion_reason"]'::jsonb,
 'groups', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_body = EXCLUDED.html_body,
  text_body = EXCLUDED.text_body,
  variables = EXCLUDED.variables,
  category = EXCLUDED.category,
  is_active = true,
  is_approved = true,
  updated_at = now();
