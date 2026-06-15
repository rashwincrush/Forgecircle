# Incident Response Runbook

**Platform:** Alumni Network  
**Date:** 2026-06-16  
**Owner:** Platform Engineering + Founder  
**Review Cycle:** Annually + after any incident  

---

## Severity Levels

| Level | Definition | Response Time | Examples |
|-------|-----------|---------------|---------|
| **P0 — Critical** | Data breach, service down >1hr | 1 hour | DB exposed, auth bypass, mass data leak |
| **P1 — High** | Partial outage, single module down | 4 hours | Messaging down, login failures |
| **P2 — Medium** | Degraded performance, single-user issues | 24 hours | Slow queries, occasional errors |
| **P3 — Low** | Non-impacting, informational | 72 hours | ESLint warnings, minor UI bugs |

---

## P0 Data Breach Response

### Step 1: Contain (0-30 min)
1. **Rotate Supabase anon key** — Supabase Dashboard → Settings → API → Regenerate anon key
2. **Revoke affected user sessions** — Supabase Dashboard → Authentication → Users → Sign out all
3. **Disable affected endpoint** — Set feature flag to `false` in `feature_flags` table
4. **Take screenshot** of Supabase logs for evidence

### Step 2: Assess (30-60 min)
1. Run query: `SELECT * FROM public.activity_logs ORDER BY created_at DESC LIMIT 100`
2. Run query: `SELECT * FROM public.admin_audit_logs ORDER BY created_at DESC LIMIT 50`
3. Identify: What data was accessed? Which users affected? When did it start?

### Step 3: Notify (60-72 hours)
- **If FERPA data involved:** Notify university IT within 72 hours
- **If EU users involved (GDPR):** Notify Data Protection Authority within 72 hours  
- **Notify affected users** via email (use admin email template system)

### Step 4: Remediate
1. Fix the vulnerability
2. Apply migration to patch
3. Deploy to production
4. Verify fix via security test

### Step 5: Post-Incident Review
1. Write incident report (what happened, root cause, fix, lessons learned)
2. Update this runbook if process gaps found
3. Consider pen test to verify no other similar issues

---

## P1 Service Outage Response

1. Check Supabase status: https://status.supabase.com
2. Check Vercel status: https://www.vercel-status.com
3. Check Sentry for error spikes
4. Check `health_check()` RPC response
5. If Supabase issue: wait for Supabase resolution, post status update
6. If code issue: roll back last deployment via Vercel dashboard

---

## Key Contacts

| Role | Contact | When to Call |
|------|---------|-------------|
| Founder/CEO | [Ashwin] | All P0, P1 |
| Supabase Support | support@supabase.io | Infrastructure issues |
| Vercel Support | https://vercel.com/support | Deployment issues |
| Legal Counsel | [TBD] | Data breach notification |

---

*This runbook must be reviewed and tested annually (tabletop exercise)*
