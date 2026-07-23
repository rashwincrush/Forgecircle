# Key Rotation Policy — ForgeCircle

**Last updated:** 2026-07-23
**Owner:** Security Engineering
**Review cycle:** Quarterly

## Key Inventory

| Key | Storage | Rotation Period | Method |
|-----|---------|-----------------|--------|
| Supabase JWT Secret | Supabase Dashboard | 90 days | Dashboard → Settings → API → JWT Settings |
| Supabase Service Role Key | Supabase Dashboard | 90 days | Dashboard → Settings → API → Reset |
| Supabase Anon/Publishable Key | Supabase Dashboard | 180 days | Dashboard → Settings → API → Reset |
| Database Encryption Key (`app.encryption_key`) | Supabase Vault | 365 days | Rotate + re-encrypt `*_enc` columns |
| Groq API Key | Supabase Vault / Edge env | 90 days | Groq Console → regenerate → update env |
| Resend API Key | Supabase Vault / Edge env | 90 days | Resend Dashboard → regenerate → update env |
| OpenRouter API Key | Supabase Vault / Edge env | 90 days | OpenRouter → regenerate → update env |
| Cerebras API Key | Supabase Vault / Edge env | 90 days | Cerebras → regenerate → update env |
| RESEND_WEBHOOK_SECRET | Supabase Edge env | 90 days | Resend Dashboard → Webhooks → rotate |
| UNSUBSCRIBE_HMAC_SECRET | Supabase Edge env | 365 days | Generate new secret + update env |
| WHATSAPP_APP_SECRET | Supabase Edge env | 90 days | Meta App Dashboard → regenerate |
| WHATSAPP_VERIFY_TOKEN | Supabase Edge env | 90 days | Meta App Dashboard → regenerate |
| Google OAuth Client Secret | Google Cloud Console | 180 days | Google Cloud → Credentials → rotate |
| Sentry DSN | Sentry Dashboard | 180 days | Sentry → Settings → Projects → DSN |
| Android Keystore Master Key | Android Keystore | Per-install | Auto-generated, tied to device |

## Rotation Procedures

### API Keys (Groq, Resend, OpenRouter, Cerebras)

1. Generate new key in provider dashboard
2. Update Supabase Edge Function environment variable
3. Verify Edge Functions work with new key
4. Revoke old key in provider dashboard
5. Log rotation in `activity_events` table

### Database Encryption Key

1. Set new key in Supabase Vault: `vault.create_secret('new_encryption_key', 'encryption_key')`
2. Re-encrypt all `*_enc` columns:
   ```sql
   UPDATE mentor_calendar_auth SET
     google_access_token_enc = public.encrypt_secret(public.decrypt_secret(google_access_token_enc)),
     google_refresh_token_enc = public.encrypt_secret(public.decrypt_secret(google_refresh_token_enc))
   WHERE google_access_token_enc IS NOT NULL;
   
   UPDATE smtp_settings SET
     smtp_password_enc = public.encrypt_secret(public.decrypt_secret(smtp_password_enc)),
     api_key_enc = public.encrypt_secret(public.decrypt_secret(api_key_enc))
   WHERE smtp_password_enc IS NOT NULL;
   ```
3. Verify decryption works with new key
4. Remove old key from Vault

### Webhook Secrets

1. Generate new secret
2. Update Edge Function environment variable
3. Update webhook configuration in provider dashboard
4. Verify webhook signature validation works
5. Monitor for 24h for any signature failures

### JWT Secret (Critical — requires downtime)

1. Notify all users of upcoming session invalidation
2. Rotate JWT secret in Supabase Dashboard
3. All existing sessions will be invalidated
4. Users will need to re-authenticate
5. Verify auth flows work with new secret

## Automated Rotation (pg_cron)

The following rotations are automated via pg_cron:

- `check-dpdp-grievance-sla` — Daily at 9 AM (escalates overdue grievances)
- `auto-create-incidents-from-anomalies` — Every 15 minutes

Future automation planned:
- Key expiry monitoring (alert when key is within 7 days of rotation deadline)
- Automated API key health checks

## Emergency Rotation

In case of suspected key compromise:

1. **Immediately** rotate the compromised key
2. Audit all access logs for the affected key's lifetime
3. Create a privacy_incident record
4. Notify affected users if PII was exposed
5. Review and update access controls

## Verification

After any rotation:
- Run `supabase/scripts/db_health_check.sql` to verify DB health
- Test affected Edge Functions
- Monitor error rates for 24h
- Log rotation in audit trail
