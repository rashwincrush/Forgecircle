-- ============================================================================
-- Migration: missing_transactional_templates_batch1
-- Created: 2026-08-03
-- Purpose: Create P0 critical missing transactional email templates.
--          Uses root tenant_id so templates work for ANY tenant.
--          Batch 1: Moderation (3) + Jobs/Offers (3) + Interviews (2) = 8 templates
-- ============================================================================

INSERT INTO public.email_templates (template_key, subject, html_body, text_body, from_email, from_name, variables, category, is_active, is_approved, version, locale, is_rtl, tenant_id)
VALUES
-- 1. moderation_warning
('moderation_warning',
 'Warning notice from Forgecircle',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Warning Notice</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#fef3c7;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#92400e;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fef3c7;border-left:4px solid #f59e0b;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Warning Notice</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>You have received a warning on Forgecircle.</p><p><strong>Reason:</strong> {{warning_reason}}</p><p><strong>Suspension period:</strong> 7 days</p></div><p>During this period, your messaging and group access will be suspended. If you believe this is an error, please contact support.</p><p>Repeated warnings may result in a permanent account block.</p></div><div class="footer"><p>Forgecircle</p><p>You received this email because a warning was issued on your account.</p></div></body></html>',
 'Hi {{first_name}},

You have received a warning on Forgecircle.

Reason: {{warning_reason}}
Suspension period: 7 days

During this period, your messaging and group access will be suspended. If you believe this is an error, please contact support.

Repeated warnings may result in a permanent account block.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","warning_reason"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 2. moderation_blocked
('moderation_blocked',
 'Your Forgecircle account has been blocked',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Account Blocked</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#dc2626;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fee2e2;border-left:4px solid #dc2626;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Account Blocked</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>Your Forgecircle account has been blocked due to repeated violations.</p><p><strong>Reason:</strong> {{block_reason}}</p></div><p>If you believe this action was taken in error, you may appeal by contacting our support team.</p></div><div class="footer"><p>Forgecircle</p><p>You received this email because your account was blocked.</p></div></body></html>',
 'Hi {{first_name}},

Your Forgecircle account has been blocked due to repeated violations.

Reason: {{block_reason}}

If you believe this action was taken in error, you may appeal by contacting our support team.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","block_reason"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 3. moderation_reinstated
('moderation_reinstated',
 'Your Forgecircle account has been reinstated',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Account Reinstated</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#0ea5e9,#0284c7);padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.success-box{background:#f0fdf4;border-left:4px solid #22c55e;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#0ea5e9;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Account Reinstated</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="success-box"><p>Good news! Your Forgecircle account has been reinstated.</p></div><p>You now have full access to all features. Please review our community guidelines to avoid future issues.</p><a href="{{dashboard_url}}" class="btn">Go to Dashboard</a></div><div class="footer"><p>Forgecircle</p><p>You received this email because your account was reinstated.</p></div></body></html>',
 'Hi {{first_name}},

Good news! Your Forgecircle account has been reinstated.

You now have full access to all features. Please review our community guidelines to avoid future issues.

Go to dashboard: {{dashboard_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","dashboard_url"]'::jsonb,
 'transactional', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 4. offer_letter_received
('offer_letter_received',
 'Offer letter for {{job_title}} at {{company_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Offer Letter</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#22c55e,#16a34a);padding:32px;text-align:center;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:26px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#f0fdf4;border-left:4px solid #22c55e;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#22c55e;color:#fff!important;text-decoration:none;padding:14px 32px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Congratulations! You got an offer</h1></div><div class="content"><p>Hi {{first_name}},</p><p>You have received an offer letter for the following position:</p><div class="info-box"><p><strong>Position:</strong> {{job_title}}</p><p><strong>Company:</strong> {{company_name}}</p><p><strong>Offer expiry:</strong> {{offer_expiry}}</p></div><p>Please review and respond to your offer before it expires.</p><a href="{{offer_url}}" class="btn">View Offer Letter</a></div><div class="footer"><p>Forgecircle</p><p>You received this email because an offer was sent to you.</p></div></body></html>',
 'Hi {{first_name}},

Congratulations! You have received an offer letter.

Position: {{job_title}}
Company: {{company_name}}
Offer expiry: {{offer_expiry}}

View your offer: {{offer_url}}

Please respond before the offer expires.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","job_title","company_name","offer_expiry","offer_url"]'::jsonb,
 'jobs', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 5. offer_withdrawn
('offer_withdrawn',
 'Offer withdrawn for {{job_title}} at {{company_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Offer Withdrawn</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#f59e0b;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fffbeb;border-left:4px solid #f59e0b;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Offer Withdrawn</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>The offer for the following position has been withdrawn:</p><p><strong>Position:</strong> {{job_title}}</p><p><strong>Company:</strong> {{company_name}}</p></div><p>If you have questions, please contact the employer or our support team.</p></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

The offer for the following position has been withdrawn:

Position: {{job_title}}
Company: {{company_name}}

If you have questions, please contact the employer or our support team.

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","job_title","company_name"]'::jsonb,
 'jobs', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 6. offer_expired
('offer_expired',
 'Offer expired for {{job_title}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Offer Expired</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#94a3b8;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#f1f5f9;border-left:4px solid #94a3b8;padding:16px 20px;border-radius:8px;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Offer Expired</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="info-box"><p>Your offer for <strong>{{job_title}}</strong> at <strong>{{company_name}}</strong> has expired.</p></div><p>The offer was not responded to before the deadline. You can browse more opportunities on Forgecircle.</p><a href="{{jobs_url}}" style="display:inline-block;background:#0ea5e9;color:#fff;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0">Browse Jobs</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your offer for {{job_title}} at {{company_name}} has expired.

The offer was not responded to before the deadline. You can browse more opportunities on Forgecircle.

Browse jobs: {{jobs_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","job_title","company_name","jobs_url"]'::jsonb,
 'jobs', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 7. interview_scheduled
('interview_scheduled',
 'Interview scheduled for {{job_title}} at {{company_name}}',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Interview Scheduled</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#6366f1,#4f46e5);padding:32px;text-align:center;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:24px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#eef2ff;border-left:4px solid #6366f1;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#6366f1;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Interview Scheduled</h1></div><div class="content"><p>Hi {{first_name}},</p><p>Your interview has been scheduled:</p><div class="info-box"><p><strong>Position:</strong> {{job_title}}</p><p><strong>Company:</strong> {{company_name}}</p><p><strong>Date:</strong> {{interview_date}}</p><p><strong>Time:</strong> {{interview_time}}</p><p><strong>Format:</strong> {{interview_format}}</p></div><p>Please be prepared and on time. Good luck!</p><a href="{{interview_url}}" class="btn">View Details</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

Your interview has been scheduled:

Position: {{job_title}}
Company: {{company_name}}
Date: {{interview_date}}
Time: {{interview_time}}
Format: {{interview_format}}

View details: {{interview_url}}

Please be prepared and on time. Good luck!

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","job_title","company_name","interview_date","interview_time","interview_format","interview_url"]'::jsonb,
 'jobs', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid),

-- 8. job_deadline_alert
('job_deadline_alert',
 'Deadline approaching: {{job_title}} closes in {{days_remaining}} days',
 '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Job Deadline Alert</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:#f59e0b;padding:24px 32px;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:22px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.alert-box{background:#fffbeb;border-left:4px solid #f59e0b;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#f59e0b;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>Deadline Approaching</h1></div><div class="content"><p>Hi {{first_name}},</p><div class="alert-box"><p>The application deadline for <strong>{{job_title}}</strong> at <strong>{{company_name}}</strong> is approaching.</p><p><strong>Days remaining:</strong> {{days_remaining}}</p><p><strong>Deadline:</strong> {{application_deadline}}</p></div><p>Don''t miss out — apply before the deadline!</p><a href="{{job_url}}" class="btn">View Job & Apply</a></div><div class="footer"><p>Forgecircle</p></div></body></html>',
 'Hi {{first_name}},

The application deadline for {{job_title}} at {{company_name}} is approaching.

Days remaining: {{days_remaining}}
Deadline: {{application_deadline}}

Don''t miss out — apply before the deadline!

View job: {{job_url}}

Forgecircle',
 'noreply@circle.forgeash.in', 'Forgecircle',
 '["first_name","job_title","company_name","days_remaining","application_deadline","job_url"]'::jsonb,
 'jobs', true, true, 1, 'en', false, '00000000-0000-0000-0000-000000000001'::uuid)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_body = EXCLUDED.html_body,
  text_body = EXCLUDED.text_body,
  variables = EXCLUDED.variables,
  category = EXCLUDED.category,
  is_active = true,
  is_approved = true,
  updated_at = now();
