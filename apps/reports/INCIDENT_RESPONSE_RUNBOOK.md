# ForgeCircle Incident Response Runbook

**Version:** 1.0  
**Last Updated:** 2026-07-23  
**Owner:** Security Team  
**Classification:** Internal

---

## 1. Incident Classification

| Severity | Description | Response Time | Escalation |
|----------|-------------|---------------|------------|
| SEV-1 | Data breach, PII exposure, service-wide outage | 15 minutes | CEO + DPO + All hands |
| SEV-2 | Partial outage, security vulnerability exploitation | 1 hour | CTO + Security Lead |
| SEV-3 | Isolated incident, minor data issue | 4 hours | Security Lead |
| SEV-4 | Low-impact anomaly, informational | 24 hours | On-call engineer |

---

## 2. Detection

### Automated Detection
- `detect_security_anomalies()` RPC runs via pg_cron
- Rate limit threshold alerts via `security-alert` edge function
- Failed login tracking via `failed_login_attempts` table
- Webhook failure monitoring (email-webhook, whatsapp-webhook)

### Manual Detection
- User reports via support tickets
- Admin dashboard anomaly detection
- Third-party notifications (Supabase, Resend, Groq)
- Sentry error spikes

---

## 3. Response Procedure

### Phase 1: Containment (0-15 minutes for SEV-1)
1. **Identify scope** — What data/systems are affected?
2. **Block access** — Revoke sessions, disable accounts, block IPs
3. **Preserve evidence** — Take DB snapshots, export logs, capture Sentry events
4. **Notify incident commander** — Assign IC for SEV-1/2

### Phase 2: Eradication (15-60 minutes)
1. **Identify root cause** — Trace through logs, audit trails, code
2. **Apply fix** — Patch vulnerability, rotate compromised credentials
3. **Verify fix** — Test the remediation before proceeding
4. **Clean up** — Remove malicious artifacts, restore from backup if needed

### Phase 3: Recovery (1-4 hours)
1. **Restore service** — Verify all systems operational
2. **Monitor** — Watch for recurrence for 24 hours
3. **Validate data integrity** — Check audit tables, run db_health_check.sql
4. **Communicate** — Update stakeholders on resolution

### Phase 4: Post-Incident Review (within 5 days)
1. **Timeline reconstruction** — Document all actions taken
2. **Root cause analysis** — Why did this happen?
3. **Lessons learned** — What can we do better?
4. **Remediation tracking** — Create Jira tickets for follow-up actions
5. **Update runbook** — Incorporate learnings

---

## 4. Communication Templates

### 4.1 Internal Notification (Slack)
```
🚨 INCIDENT [SEV-X] detected at [timestamp]
- Type: [data_breach / outage / vulnerability]
- Scope: [affected systems/users]
- IC: [name]
- Status: [investigating / contained / resolved]
- Next update: [time]
```

### 4.2 User Notification (Email)
```
Subject: Security Incident Notification

Dear [User],

We are writing to inform you of a security incident that may have affected your account.
- Incident date: [date]
- What happened: [brief description]
- What data was involved: [data categories]
- What we are doing: [actions taken]
- What you should do: [recommended actions]

We take your privacy seriously and apologize for any concern this may cause.
Contact: security@forgecircle.com
```

### 4.3 Regulatory Notification (DPDP/GDPR)
```
Subject: Data Breach Notification — [Incident ID]

To: [Data Protection Authority]
- Notifier: [Data Fiduciary/Controller name]
- Incident date: [date]
- Nature of breach: [description]
- Data categories affected: [list]
- Number of data principals affected: [count]
- Likely consequences: [description]
- Measures taken: [description]
- DPO contact: [name, email, phone]
```

---

## 5. Credential Rotation Procedure

If credentials are compromised:
1. **Supabase service role key** — Rotate in Supabase dashboard → update all edge function env vars
2. **Groq API key** — Rotate in Groq dashboard → update `GROQ_API_KEY` env var
3. **Resend API key** — Rotate in Resend dashboard → update `RESEND_API_KEY` env var
4. **JWT secret** — Rotate in Supabase dashboard (forces all users to re-authenticate)
5. **SMTP credentials** — Update via `configure-smtp` edge function
6. **WhatsApp API secret** — Rotate in Meta dashboard → update `WHATSAPP_APP_SECRET`

---

## 6. Database Recovery

```bash
# Take snapshot of current state
pg_dump $SUPABASE_DB_URL > incident_snapshot_$(date +%s).sql

# Restore from backup (if needed)
supabase db reset --linked

# Verify integrity after recovery
# Run db_health_check.sql via execute_sql MCP tool
```

---

## 7. Contact List

| Role | Name | Contact |
|------|------|---------|
| Incident Commander | [TBD] | [TBD] |
| Data Protection Officer | [TBD] | [TBD] |
| Security Lead | [TBD] | [TBD] |
| Supabase Support | N/A | support@supabase.com |
| Legal Counsel | [TBD] | [TBD] |

---

## 8. Regulatory Requirements

### DPDP Act (India)
- Notify Data Protection Board within 72 hours of breach awareness
- Notify affected data principals "without undue delay"
- Maintain breach register in `privacy_incidents` table

### GDPR (EU)
- Notify supervisory authority within 72 hours (Article 33)
- Notify data subjects without undue delay if high risk (Article 34)
- Document all breaches in Records of Processing Activities

---

*This runbook is a living document. Update after every incident review.*
