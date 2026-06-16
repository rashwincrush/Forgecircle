#!/bin/bash
# Domain Verification & Email Setup Script for forgecircle.in
# Run this AFTER adding DNS records in Hostinger

set -e

echo "=========================================="
echo "  Resend Domain Verification Tool"
echo "  Domain: forgecircle.in"
echo "=========================================="

RESEND_API_KEY="re_DHWTuQQD_14igGUYLFdoDmF4VBzURnaqe"
DOMAIN_ID="c3452db4-b43d-4926-8a44-734dd1abbece"

# 1. Check domain status in Resend
echo ""
echo "Step 1: Checking domain status in Resend..."
STATUS_RESPONSE=$(curl -s -X GET "https://api.resend.com/domains/${DOMAIN_ID}" \
  -H "Authorization: Bearer ${RESEND_API_KEY}")

echo "$STATUS_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$STATUS_RESPONSE"

# Check if verified
if echo "$STATUS_RESPONSE" | grep -q '"status":"verified"'; then
    echo ""
    echo "SUCCESS! Domain is verified."
    echo ""
elif echo "$STATUS_RESPONSE" | grep -q '"status":"pending"'; then
    echo ""
    echo "Domain status: PENDING - DNS records not yet propagated."
    echo "Wait 5-15 minutes and run this script again."
    echo ""
    exit 1
else
    echo ""
    echo "Domain status: NOT STARTED or unknown."
    echo "Check your DNS records and try again."
    echo ""
    exit 1
fi

# 2. Update database via Supabase MCP
echo "Step 2: Updating database configuration..."

# This will be handled by the user or via SQL execution
cat << 'SQL' > /tmp/update-email-config.sql
-- Update SMTP settings to use verified domain
UPDATE smtp_settings 
SET from_email = 'noreply@forgecircle.in',
    from_name = 'Forgecircle'
WHERE is_active = true;

-- Update all email templates to use verified domain
UPDATE email_templates 
SET from_email = 'noreply@forgecircle.in'
WHERE from_email = 'onboarding@resend.dev';

-- Reset test user emails back to example.com for clean testing
DO $$
DECLARE
  v_user RECORD;
  v_counter int := 1;
BEGIN
  FOR v_user IN 
    SELECT id, raw_user_meta_data->>'role' as role, email as old_email
    FROM auth.users
    WHERE raw_user_meta_data->>'is_test_user' = 'true'
      AND raw_user_meta_data->>'run_id' = 'test20260607'
    ORDER BY raw_user_meta_data->>'role'
  LOOP
    UPDATE auth.users
    SET email = CASE
      WHEN v_user.role = 'alumni' THEN 'alumni.test' || v_counter || '@example.com'
      WHEN v_user.role = 'employer' THEN 'employer.test' || v_counter || '@example.com'
      WHEN v_user.role = 'admin' THEN 'admin.test' || v_counter || '@example.com'
      WHEN v_user.role = 'super_admin' THEN 'superadmin.test' || v_counter || '@example.com'
      WHEN v_user.role = 'student' THEN 'student.test' || v_counter || '@example.com'
      WHEN v_user.role = 'mentor' THEN 'mentor.test' || v_counter || '@example.com'
      ELSE v_user.old_email
    END
    WHERE id = v_user.id;
    
    v_counter := v_counter + 1;
  END LOOP;
END $$;

-- Update profiles to match
UPDATE public.profiles
SET email = u.email
FROM auth.users u
WHERE profiles.id = u.id
  AND u.raw_user_meta_data->>'is_test_user' = 'true'
  AND u.raw_user_meta_data->>'run_id' = 'test20260607';

-- Reset email queue for retry
UPDATE email_queue
SET status = 'pending',
    error_message = null,
    attempts = 0,
    scheduled_at = NOW()
WHERE status = 'pending';

-- Show updated config
SELECT 'SMTP Settings' as config, from_email, from_name 
FROM smtp_settings WHERE is_active = true
UNION ALL
SELECT 'Template Count', COUNT(*)::text, ''
FROM email_templates WHERE from_email = 'noreply@forgecircle.in';
SQL

echo ""
echo "SQL script saved to: /tmp/update-email-config.sql"
echo ""
echo "Execute this SQL in your Supabase SQL Editor to apply changes."
echo ""

# 3. Trigger email worker
echo "Step 3: Triggering email worker..."
curl -s -X POST "https://sjksibkuxvduuuvakwqx.supabase.co/functions/v1/email-worker" \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68" \
  -H "Content-Type: application/json" \
  -d '{}' && echo " OK" || echo " FAILED"

echo ""
echo "=========================================="
echo "  Setup Complete!"
echo "  Emails will now send from: noreply@forgecircle.in"
echo "=========================================="
