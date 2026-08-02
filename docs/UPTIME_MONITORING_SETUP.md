# Uptime Monitoring Setup

**Date:** 2026-06-17  
**Status:** P3-5 — Ops Gap  
**Owner:** DevOps / Founder

---

## Current State

No external uptime monitoring is configured. The `HealthDashboard` component exists but only displays internal metrics — it does not alert if the site goes down.

---

## Recommended Setup

### Option 1: UptimeRobot (Free, 5-minute intervals)

1. Sign up at [uptimerobot.com](https://uptimerobot.com)
2. Add a new monitor:
   - **Monitor Type:** HTTP(s)
   - **URL:** `https://your-vercel-domain.vercel.app`
   - **Monitoring Interval:** 5 minutes (free tier)
   - **Alert Contacts:** Add email, Slack, or WhatsApp
3. Add a second monitor for the API:
   - **URL:** `https://your-vercel-domain.vercel.app/api/health`

### Option 2: Vercel Analytics (Already Partially Active)

The app already imports `@vercel/analytics/react` and `@vercel/speed-insights/react` in `index.js`.

1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Select your project → **Analytics**
3. Enable **Web Analytics** if not already active
4. Note: Vercel Analytics tracks performance, not uptime. It will not alert on outages.

### Option 3: Status Page (Better for customer trust)

Create a public status page:

1. **UptimeRobot Pro** ($8/month) — includes public status page
2. **Better Uptime** (free tier available) — includes public status page at `status.yourdomain.com`
3. **Instatus** — free for small teams

### Option 4: Self-Hosted Health Check

A simple health endpoint already exists conceptually. You can create:

```javascript
// pages/api/health.js or app/api/health/route.js
export default function handler(req, res) {
  res.status(200).json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    version: process.env.REACT_APP_APP_VERSION || 'unknown',
  });
}
```

Add a cron monitor that hits this endpoint every 5 minutes.

---

## Alerting Channels

| Channel | Setup | Cost |
|---------|-------|------|
| Email | Built into most uptime tools | Free |
| Slack | Add webhook URL | Free |
| WhatsApp | Use Twilio or CallMeBot | ~$0.005/msg |
| SMS | UptimeRobot Pro | $8/mo |
| PagerDuty | Enterprise | Paid |

**Recommendation for solo founder:**
- UptimeRobot free tier → Email + Slack
- Vercel Analytics for performance trends

---

## Verification Checklist

- [ ] Monitor is configured for production URL
- [ ] Monitor is configured for `/api/health` or equivalent
- [ ] Alert contacts are verified (send test notification)
- [ ] Status page is created and linked from app footer
- [ ] On-call escalation path documented (even if solo founder)

---

*Generated with ForgeRouter V4*
