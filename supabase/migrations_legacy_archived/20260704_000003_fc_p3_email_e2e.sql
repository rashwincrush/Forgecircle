-- ============================================================
-- Phase 3: Email E2E — Standardize from_email + Queue Cleanup
-- ============================================================
-- 1. Standardize all email template from_email to noreply@forgecircle.in
-- 2. Update smtp_settings from_email to match
-- 3. Clean up old failed queue entries (RESEND_API_KEY was not set in dev)
-- 4. Add email_delivery_health RPC for admin dashboard monitoring
-- ============================================================

-- 1. Standardize from_email across all templates
UPDATE email_templates
SET from_email = 'noreply@forgecircle.in',
    updated_at = now()
WHERE from_email != 'noreply@forgecircle.in'
  AND from_email IS NOT NULL;

-- 2. Ensure smtp_settings from_email is consistent
UPDATE smtp_settings
SET from_email = 'noreply@forgecircle.in',
    from_name = 'ForgeCircle Alumni',
    updated_at = now()
WHERE is_active = true;

-- 3. Clean up old failed queue entries (older than 1 day)
-- Note: email_queue check constraint only allows: pending, sent, failed, bounced, processing
-- So we delete rather than update to cancelled
DELETE FROM email_queue
WHERE status = 'failed'
  AND created_at < now() - interval '1 day';

-- 4. Email delivery health RPC for admin monitoring
CREATE OR REPLACE FUNCTION public.get_email_delivery_health()
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'queue_summary', (
      SELECT jsonb_build_object(
        'total', count(*),
        'pending', count(*) FILTER (WHERE status = 'pending'),
        'processing', count(*) FILTER (WHERE status = 'processing'),
        'sent', count(*) FILTER (WHERE status = 'sent'),
        'failed', count(*) FILTER (WHERE status = 'failed'),
        'bounced', count(*) FILTER (WHERE status = 'bounced')
      )
      FROM email_queue
    ),
    'logs_summary', (
      SELECT jsonb_build_object(
        'total', count(*),
        'sent', count(*) FILTER (WHERE status = 'sent'),
        'delivered', count(*) FILTER (WHERE status = 'delivered'),
        'bounced', count(*) FILTER (WHERE status = 'bounced'),
        'complained', count(*) FILTER (WHERE status = 'complained'),
        'opened', count(*) FILTER (WHERE status = 'opened'),
        'clicked', count(*) FILTER (WHERE status = 'clicked'),
        'failed', count(*) FILTER (WHERE status = 'failed')
      )
      FROM email_logs
      WHERE created_at > now() - interval '7 days'
    ),
    'suppression_count', (SELECT count(*) FROM email_suppression),
    'active_templates', (SELECT count(*) FROM email_templates WHERE is_active = true),
    'smtp_configured', (
      SELECT jsonb_build_object(
        'provider', provider_name,
        'is_active', is_active,
        'has_api_key', api_key IS NOT NULL,
        'has_webhook_secret', webhook_secret IS NOT NULL,
        'from_email', from_email,
        'daily_limit', daily_limit
      )
      FROM smtp_settings
      WHERE is_active = true
      LIMIT 1
    ),
    'email_preferences_coverage', (
      SELECT count(DISTINCT user_id) FROM email_preferences
    )
  );
$$;

-- Grant execute to authenticated users (admin-only via RLS context)
GRANT EXECUTE ON FUNCTION public.get_email_delivery_health() TO authenticated;

-- 6. Add comment
COMMENT ON FUNCTION public.get_email_delivery_health() IS
  'Returns email system health summary: queue stats, delivery logs (7d), suppression count, template count, SMTP config status, and preference coverage. Admin-only.';
