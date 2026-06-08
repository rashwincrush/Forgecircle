# Phase 7 — Canonical Repo Protection Plan

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Mode:** DISCOVERY ONLY
**Target Repo:** `Alumni-Standalone-CLEAN-RESCUE`

---

## Current Git Status

| Property | Value |
|----------|-------|
| **Repository Path** | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |
| **Current Branch** | `rescue/clean-product-snapshot-20260609` |
| **Last Commit** | `a2c88a8 chore: add private PR readiness report` |
| **Last Commit Date** | 2026-06-09 |
| **Uncommitted Files** | 2 files (see below) |
| **Untracked Files** | Unknown (need `git status`) |

### Uncommitted Files Inspection

Based on `git status --short | wc -l` = 2, there are 2 uncommitted items.

**Recommended Action BEFORE any harvest work:**
```bash
git status
git diff
git add -A
git commit -m "chore: pre-harvest checkpoint"
```

If the uncommitted files are audit reports or local debug files, commit them. If they are secrets or env files, add to `.gitignore` and discard.

---

## Recommended Backup Branch

| Backup Branch Name | Purpose |
|--------------------|---------|
| `backup/pre-harvest-20260609` | Pre-harvest clean snapshot |
| `backup/rescue-clean-snapshot` | Redundant backup of current clean state |

**Create backup branch:**
```bash
git branch backup/pre-harvest-20260609
git tag pre-harvest-20260609-a2c88a8
```

---

## Recommended Tag

| Tag Name | Points To | Purpose |
|----------|-----------|---------|
| `v0.9.0-pre-harvest` | `a2c88a8` | Immutable checkpoint before any feature harvest |
| `clean-rescue-20260609` | `a2c88a8` | Product snapshot tag |

**Create tag:**
```bash
git tag -a v0.9.0-pre-harvest -m "Pre-harvest canonical snapshot"
```

---

## Files/Folders That Must NOT Be Imported

From the discovery audit, the following should NEVER be imported into the canonical repo:

| Source | Item | Reason |
|--------|------|--------|
| Alumni Tenant | `console_admins` table / UI | Platform-level multi-tenant |
| Alumni Tenant | `institutions` table / UI | Tenant isolation |
| Alumni Tenant | `institution_feature_flags` | Tenant-scoped gating |
| Alumni Tenant | `feature_kill_switches` | Tenant-specific |
| Alumni Tenant | `institution_owner_memberships` | Tenant ownership |
| Alumni Tenant | `cross_tenant_*` tables | Multi-tenant sharing |
| Alumni Tenant | `tenant_discovery_settings` | Tenant-specific |
| Alumni Tenant | `rate_limit_tracker` | Tenant-scoped enforcement |
| Alumni Tenant | `monitoring_metrics` / `alert_rules` | Platform monitoring |
| Alumni Tenant | `system_health_checks` | Platform health |
| Alumni Tenant | `data_export_requests` (tenant-scoped) | GDPR per-tenant |
| Alumni Tenant | `TenantRouteGuard` component | Requires TenantContext |
| Alumni Tenant | `useInstitutionFeatures` hook | Requires tenant tables |
| Alumni Tenant | `TSA Onboarding` components | Tenant setup flow |
| Alumni Tenant | `product_owner` role | Platform admin |
| Alumni Tenant | `institute_owner` role | Tenant admin |
| Alumni Tenant | `portal_admin` role | Tenant-scoped admin |
| Alumni Tenant | `member` role | Tenant generic role |
| AMET Backup | Any AMET-branded files | Client-specific |
| AMET Backup | `.env.e2e.SENSITIVE` | Contains secrets |
| AMET Backup | Production data exports | Client PII |
| Any Source | `.env` files with real values | Secrets |
| Any Source | `node_modules/` | Rebuildable dependencies |
| Any Source | Service role keys in frontend | Security violation |

---

## Files/Folders That Must Be Ignored

Current `.gitignore` should be verified to exclude:

```gitignore
# Secrets
.env
.env.local
.env.*.local
supabase/.env
frontend/.env
landing-page/.env

# Dependencies
node_modules/
venv/

# Build artifacts
build/
dist/
*.bundle

# IDE
.vscode/settings.json
.idea/

# OS
.DS_Store

# Logs
*.log
npm-debug.log*

# Test artifacts
coverage/
.nyc_output/
playwright-report/
test-results/

# Mobile (if added later)
mobile/ios/App/build/
mobile/android/app/build/
```

**Recommended `.gitignore` improvements:**
- Add `*.sensitive` to catch sensitive files
- Add `archive/*/node_modules/` if archiving backend/mobile
- Add `k6/results/` if load test results are generated locally

---

## Secret Scanning Recommendations

Before and after any harvest:

1. **Scan for secrets in working tree:**
   ```bash
   git secretscan -r . || echo "Install git-secretscan or truffleHog"
   grep -rE 'sk_live_|pk_live_|service_role|supabase_key|password=|token=' --include='*.js' --include='*.ts' --include='*.jsx' --include='*.tsx' --include='*.json' frontend/src/ supabase/ || true
   ```

2. **Check Supabase config for hardcoded keys:**
   ```bash
   grep -n 'key' supabase/config.toml || true
   ```

3. **Verify edge functions do not log secrets:**
   - Check `console.log` statements in `supabase/functions/*/index.ts`
   - Ensure `SUPABASE_SERVICE_ROLE_KEY` is not logged

4. **Verify frontend only uses anon key:**
   - `frontend/src/utils/supabase.js` should use `REACT_APP_SUPABASE_ANON_KEY`
   - No service role key in any frontend file

5. **Scan migration files for hardcoded values:**
   - No real API keys in migrations
   - No real email passwords in `configure-smtp` function

---

## Rollback Plan

If harvest introduces bugs or unwanted complexity:

| Step | Action | Command |
|------|--------|---------|
| 1 | Stop all work | `git status` to verify |
| 2 | Stash or discard uncommitted changes | `git stash push -m "harvest attempt"` or `git checkout .` |
| 3 | Reset to pre-harvest tag | `git reset --hard v0.9.0-pre-harvest` |
| 4 | Verify clean state | `git status` should show clean |
| 5 | Create rollback branch | `git branch recovery/harvest-rollback-YYYYMMDD` |
| 6 | Document what failed | Update `RESCUE_PRODUCT_SNAPSHOT_REPORT.md` |

**Alternative: Use backup branch**
```bash
git checkout backup/pre-harvest-20260609
```

---

## Pre-Harvest Checklist

Before executing any harvest from Phase 5:

- [ ] Current branch is `rescue/clean-product-snapshot-20260609`
- [ ] All uncommitted files are committed or discarded
- [ ] Backup branch `backup/pre-harvest-20260609` created
- [ ] Tag `v0.9.0-pre-harvest` created
- [ ] `.gitignore` verified and updated
- [ ] Secret scan passed on working tree
- [ ] No service role keys in frontend code
- [ ] No `.env` files tracked in git
- [ ] README or AGENTS.md updated with harvest plan reference
- [ ] Rollback plan understood and documented

---

*End of Phase 7. No files were modified.*
