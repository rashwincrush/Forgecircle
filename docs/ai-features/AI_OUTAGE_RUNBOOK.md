# AI Features Operational Runbook

**Module:** Job Alerts + AI Features  
**Date:** 2026-06-14  
**Owner:** DevOps / Engineering  
**Personas:** @DebugDeep + @SaaSArchitect + @ClaimSafety

---

## 1. AI Features Covered

| Feature | Edge Function | Frontend Component | Fallback Behavior |
|---------|--------------|-------------------|-------------------|
| Career Fit Score | `check-job-fit` | `FitScoreCard.jsx` | Shows "Could not analyse fit. You can still apply." |
| Job Post Assistant | `ai-job-post-assistant` | `PostJob.js` | Shows error toast; manual form entry still works |
| Alert Suggestions | `generate-alert-suggestions` | `JobAlerts.js` | Returns static keyword extraction fallback |

---

## 2. Symptoms of AI Outage

### 2.1 User-Facing Symptoms
- "Could not analyse fit" appears on every job detail page
- "Failed to analyze job description" toast on Post Job page
- AI suggestion button spins indefinitely or returns generic keywords

### 2.2 Monitoring Symptoms (if observability is added)
- Edge Function error rate > 5%
- Groq API response time > 10s
- `ai_usage_logs` `status` column showing `error` or `fallback`

---

## 3. Diagnostic Commands

### 3.1 Check Edge Function Health
```bash
# Via Supabase CLI
supabase functions inspect check-job-fit
supabase functions inspect ai-job-post-assistant
supabase functions inspect generate-alert-suggestions

# Check logs
supabase functions logs check-job-fit --tail
```

### 3.2 Check Groq API Key
```bash
# Verify GROQ_API_KEY is set in Edge Function secrets
supabase secrets list

# Should show: GROQ_API_KEY=gsk_...
```

### 3.3 Check ai_usage_logs for Errors
```sql
-- Run in Supabase SQL Editor
SELECT
  feature,
  status,
  COUNT(*) as count,
  MAX(created_at) as last_error
FROM ai_usage_logs
WHERE status = 'error'
  AND created_at >= NOW() - INTERVAL '1 hour'
GROUP BY feature, status
ORDER BY count DESC;
```

### 3.4 Test Edge Function Directly
```bash
curl -X POST \
  "https://your-project.supabase.co/functions/v1/check-job-fit" \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"jobId":"test-job-id","userId":"test-user-id"}'
```

---

## 4. Escalation Path

| Severity | Condition | Action | Owner |
|----------|-----------|--------|-------|
| **P0** | All AI features down for > 30 min | Disable AI UI elements via feature flag. Escalate to CTO. | @FounderCTO |
| **P1** | Single AI feature down | Check Edge Function logs. Verify Groq API key. | Engineering |
| **P2** | Intermittent failures (> 10% error rate) | Enable retry logic (already in place). Check Groq status page. | Engineering |
| **P3** | Slow responses (> 5s) | Check rate limits. Consider caching. | Engineering |

---

## 5. Recovery Procedures

### 5.1 Groq API Key Expired / Invalid
1. Log into Groq Console: https://console.groq.com
2. Generate new API key
3. Update Supabase secret:
   ```bash
   supabase secrets set GROQ_API_KEY=gsk_...
   ```
4. Redeploy Edge Functions:
   ```bash
   supabase functions deploy check-job-fit
   supabase functions deploy ai-job-post-assistant
   supabase functions deploy generate-alert-suggestions
   ```

### 5.2 Edge Function Timeout
- Default timeout: 10s for `check-job-fit`, 15s for `ai-job-post-assistant`
- If Groq API is slow, fallback response is returned automatically
- No manual action needed; users see fallback UI

### 5.3 Rate Limit Hit (Groq)
- Groq free tier: 20 requests/minute
- Groq paid tier: higher limits
- If rate limited:
  1. Check `ai_usage_logs` for usage spikes
  2. Consider upgrading Groq plan
  3. Edge Functions already return fallback on 429

### 5.4 Database RPC Missing
If transition suggestions fail with "function not found":
1. Run migrations:
   ```bash
   supabase migration up
   ```
2. Or apply specific migration:
   ```bash
   psql $DATABASE_URL -f supabase/migrations/20260614_job_alerts_transition_suggestions.sql
   ```

---

## 6. Feature Flags for Emergency Disable

| Flag | How to Set | Effect |
|------|-----------|--------|
| `jobs_enabled` | `UPDATE feature_flags SET enabled = false WHERE name = 'jobs_enabled'` | Hides entire Jobs module |
| No granular AI flags exist yet | — | Consider adding `ai_fit_score_enabled` and `ai_job_post_enabled` |

---

## 7. Fallback Behavior Matrix

| Scenario | Frontend Behavior | Data Loss? |
|----------|------------------|------------|
| Fit Score fails | Shows error message | No |
| Job Post AI fails | Shows error toast; manual form works | No |
| Alert Suggestions fails | Shows static keyword extraction | No (fallback) |
| Transition Suggestions RPC missing | Silently fails; no suggestions shown | No |

---

## 8. Post-Incident Review Checklist

- [ ] Root cause documented
- [ ] `ai_usage_logs` reviewed for error patterns
- [ ] Edge Function logs preserved
- [ ] Schema.sql regenerated if DB changes were made
- [ ] E2E tests re-run and passing
- [ ] Runbook updated if new failure mode discovered

---

## 9. Contacts

| Role | Contact | Escalation |
|------|---------|------------|
| Engineering Lead | engineering@forgecircle.com | @FounderCTO |
| Groq Support | https://console.groq.com/support | — |
| Supabase Support | https://supabase.com/support | — |
