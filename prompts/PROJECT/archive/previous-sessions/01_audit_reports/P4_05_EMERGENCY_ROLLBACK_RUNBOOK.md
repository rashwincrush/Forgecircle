# P4 05 — Emergency Rollback Runbook

**Date:** 2026-06-07
**Phase:** 5
**Status:** COMPLETE — Documentation only, no commands executed

---

## Frontend Rollback (Vercel)

### Step 1: Identify Current Deployment
1. Go to [vercel.com](https://vercel.com) and log in
2. Navigate to your ForgeCircle project
3. Click the **Deployments** tab
4. Note the **current production deployment** (top of list, marked with a green dot)
5. Copy the deployment URL or ID

### Step 2: Identify Previous Stable Deployment
1. In the same Deployments list, find the **previous successful deployment**
2. This is typically the one directly below the current production deployment
3. Verify it was deployed before the problematic change
4. Copy its deployment URL or ID

### Step 3: Roll Back from Vercel Dashboard
1. Click the **three dots menu** (⋯) on the previous stable deployment
2. Select **Promote to Production**
3. Confirm the action
4. Wait for Vercel to update the domain routing (usually < 30 seconds)

### Step 4: Verify Rollback
1. Open your production domain in an incognito browser window
2. Verify the app loads correctly
3. Check that the problematic behavior is gone
4. Test critical flows: login, dashboard, admin

### Step 5: Lock Deployments (Optional)
1. In Vercel project settings, you can temporarily disable auto-deployments
2. This prevents new commits from auto-deploying while you investigate

---

## Git Rollback

### Available Tags

| Tag | Commit | Description |
|-----|--------|-------------|
| `forgecircle-p2-certified-2026-06-07` | `f056a1d` | P2 certified baseline — fully stable |
| `forgecircle-p3-start-2026-06-07` | `245ec55` | P3 start — all P0/P1/P2 work consolidated |
| `forgecircle-p3-complete-2026-06-07` | `d183ca4` | P3 complete — latest known good state |

### Commands (DO NOT RUN NOW — Document Only)

```bash
# Roll back to P3 start (before P3.1–P3.8 changes)
git checkout forgecircle-p3-start-2026-06-07

# Roll back to P2 certified (most conservative rollback)
git checkout forgecircle-p2-certified-2026-06-07

# Create a hotfix branch from stable tag
git checkout -b hotfix/emergency-rollback forgecircle-p3-complete-2026-06-07
```

### When to Use Each Tag

| Scenario | Recommended Tag | Why |
|----------|----------------|-----|
| P3 monitoring code broke build | `forgecircle-p3-start-2026-06-07` | Removes P3.3+ frontend changes, keeps P3.1 RLS |
| P3 RLS migration caused issues | `forgecircle-p2-certified-2026-06-07` | Most conservative, fully P2 baseline |
| Everything is broken | `forgecircle-p2-certified-2026-06-07` | Cleanest known-good state |
| Only frontend broke | `forgecircle-p3-start-2026-06-07` | Keeps DB improvements |

---

## Database Rollback

### P3 Migration Rollback Files

| Migration | Rollback File |
|-----------|--------------|
| `20260607_p3_01_batch_1_rls_initplan_admin_system.sql` | `20260607_p3_01_batch_1_rls_initplan_admin_system_rollback.sql` |
| `20260607_p3_01_batch_2_rls_initplan_ai_templates.sql` | `20260607_p3_01_batch_2_rls_initplan_ai_templates_rollback.sql` |

### DB Rollback Procedure (Human Approval Required)

1. **STOP** — Do not proceed without explicit human approval
2. **BACKUP** — Trigger a manual Supabase backup before any rollback
3. **VERIFY** — Confirm the issue is caused by a recent migration (not application code)
4. **APPLY** — Run the appropriate rollback SQL in the Supabase SQL Editor
5. **VERIFY** — Re-run security checks:
   ```sql
   select count(*) as anon_executable_security_definer_functions
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prosecdef = true
     and has_function_privilege('anon', p.oid, 'EXECUTE');
   -- Expected: 21
   ```
6. **TEST** — Run frontend build and tests
7. **MONITOR** — Watch for errors after rollback

---

## Supabase Backup/Restore

### Where Backups Are Visible
1. Go to [supabase.com/dashboard](https://supabase.com/dashboard)
2. Navigate to your project
3. Click **Database → Backups**
4. View automatic backup schedule and history

### Point-in-Time Recovery
- **Availability:** Depends on your Supabase plan
- **Pro plan:** Supports point-in-time recovery (PITR)
- **Free tier:** Daily automatic backups only
- **Action:** If on Pro, you can restore to a specific point in time

### When to Use Restore vs. Rollback Migration

| Scenario | Use Restore? | Use Rollback Migration? |
|----------|-------------|----------------------|
| Data corruption | Yes | No |
| Accidental mass delete | Yes | No |
| Migration caused logic error | No | Yes |
| Schema change broke app | No | Yes |
| RLS policy too restrictive | No | Yes |
| Need to recover to exact pre-deploy state | Yes | No |

### Approval Requirement
- **Database restore:** Requires project owner approval
- **Migration rollback:** Requires tech lead approval
- **Both:** Should be done during low-traffic hours if possible

---

## Incident Response Checklist

| Incident | First Response | Rollback Needed? | Owner |
|----------|---------------|------------------|-------|
| **Frontend blank screen** | Check Vercel deployment status; check browser console for errors | Yes — promote previous deployment | DevOps/Frontend |
| **Login broken** | Check Supabase Auth status; verify env vars; check browser network tab | Maybe — if caused by code change | Backend/Auth |
| **DB permission regression** | Run security advisor query; check recent migrations | Yes — apply rollback migration | Database |
| **Sentry too noisy** | Check Sentry dashboard for spike; check `beforeSend` hook | No — disable DSN in Vercel env | DevOps |
| **Analytics broken** | Check Vercel dashboard for analytics errors | No — check dashboard settings | DevOps |
| **Security count > 21** | **STOP LAUNCH** — investigate immediately | Maybe — rollback recent changes | Security |
| **Performance degradation** | Check Supabase performance advisor; check Vercel analytics | Maybe — if caused by migration | Performance |
| **Data exposure suspected** | **STOP LAUNCH** — audit RLS policies immediately | Maybe — rollback if RLS broken | Security |

---

## Emergency Contacts

| Role | Action |
|------|--------|
| Vercel support | [vercel.com/support](https://vercel.com/support) |
| Supabase support | [supabase.com/support](https://supabase.com/support) |
| Sentry support | [sentry.io/support](https://sentry.io/support) |

---

## Next Step

Proceed to **Phase 6 — Private Demo Smoke Test**.
