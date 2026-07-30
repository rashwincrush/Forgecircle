# ForgeCircle Archive Manifest

**Generated:** 2026-07-14
**Method:** Deep discovery via 6 parallel research subagents + direct verification
**Scope:** ForgeCircle repo only (`/Users/ashwin/Desktop/AI Projects/ForgeCircle`)
**Status: EXECUTED 2026-07-17** — P1-12 archive manifest execution complete

---

## Execution Summary (2026-07-17)

**Total files moved via `git mv`: 67**
**Total files already gone (deleted/moved in prior cleanup): 55**
**Files skipped per instructions: 2 (Investigate Before Archiving items)**

| Category | Destination | Moved | Already Gone | Skipped |
|----------|-------------|-------|--------------|---------|
| 01. Orphaned source files | `archive/orphaned-source/` | 8 | 0 | 2 (investigate) |
| 02. Duplicate components | `archive/duplicate-components/` | 3 | 4 | 2 (KEEP re-exports) |
| 03. Dead CSS / styles | `archive/dead-css/` | 0 | 10 | — |
| 04. Stale static assets | `archive/stale-assets/` | 7 | 6 | — |
| 05. Old prototypes | `archive/old-prototypes/` | 5 | 9 | 1 (V3 LOCKED) |
| 06. Stale docs | `archive/stale-docs/` | 12 | 0 | 4 (evaluate) |
| 07. Legacy migrations (applied) | `archive/legacy-migrations-applied/` | 32 | 6 | 27 (NOT APPLIED) + 4 (active chain) |
| 08. Achieved artifacts | `archive/achieved-artifacts/` | 0 | 11 | — |
| 09. Storybook defaults | `archive/storybook-defaults/` | 0 | 9 | — |
| **TOTAL** | | **67** | **55** | **40** |

### Category 07 Breakdown (32 files moved)
- 20 APPLIED migration .sql files → `archive/legacy-migrations-applied/`
- 1 SUPERSEDED migration .sql file → `archive/legacy-migrations-applied/`
- 9 rollback files for APPLIED migrations only → `archive/legacy-migrations-applied/`
- 2 superseded production wipe scripts (v2, v3) → `archive/legacy-migrations-applied/`

### Already-Gone Files (55 total)
These files were already deleted or moved in prior cleanup commits before this execution:
- **02:** `FeatureUnavailable.jsx` (root), `archive_v1_theme/` 3 JSX/JS files (directory already deleted)
- **03:** `design-tokens.css` (already in `archive/deprecated-20260717/`), `archive_v1_theme/` 6 CSS/JS/MD files, 3 storybook CSS files
- **04:** 2 storybook asset files, 4 figma screenshot files
- **05:** 9 prototype HTML files
- **07:** 6 `.forgerouter/migrations_archive/` files
- **08:** Entire `Achieved/` directory (11 files)
- **09:** Entire `apps/web/src/stories/` directory (9 files)

### Skipped Per Instructions
- **Investigate Before Archiving (SKIP):** `CampaignContributionQueue.jsx`, `types/mentorship.ts` — left in place
- **KEEP re-exports:** `lib/roles.js`, `Onboarding/ProfileGenieStep.jsx` — left in place
- **Active chain:** `baseline_schema.sql`, `p0b2_export_hardening.sql`, `gdpr_dpdp_privacy_foundation.sql`, `README_ACTIVE_CHAIN.md` — left in place
- **27 NOT APPLIED migrations:** All left in `supabase/migrations/` (not archived)
- **V3 prototype:** `admin-dashboard-v3-prototype.html` — LOCKED, left in place
- **Evaluate Before Archiving docs:** `POST_LAUNCH_ROADMAP.md`, `SENTRY_DSN_SETUP.md`, `UPTIME_MONITORING_SETUP.md`, `RESEND_EMAIL_TESTING.md` — left in place

---

## Summary

| Category | Files | Action | Confidence |
|----------|-------|--------|------------|
| 01. Orphaned source files | 10 | Archive | High (8) / Investigate (2) |
| 02. Duplicate components | 7 | Archive | High |
| 03. Dead CSS / styles | 13 | Archive | High |
| 04. Stale static assets | 13 | Archive | High |
| 05. Old prototypes | 19 | Archive | High |
| 06. Stale docs | 14 | Archive | High (12) / Evaluate (2) |
| 07. Legacy migrations | 21 applied + 1 superseded | Archive 21, KEEP 27 unapplied | **VERIFIED** via live DB query |
| 08. Achieved artifacts | 11 | Archive | High |
| 09. Storybook defaults | 8 | Archive | Medium |
| **TOTAL ARCHIVABLE** | **~111** | | |
| **TOTAL NOT APPLIED (keep!)** | **27 migrations** | | |

---

## 01 — Orphaned Source Files (zero imports, not entry points)

### TypeScript Migration Duplicates (JSX superseded by TSX)

| File | Active Version | References |
|------|---------------|------------|
| `apps/web/src/components/academics/DepartmentSelect.jsx` | `DepartmentSelect.tsx` | 0 imports |
| `apps/web/src/components/academics/DegreeSelect.jsx` | `DegreeSelect.tsx` | 0 imports |
| `apps/web/src/components/Notifications/Bell.jsx` | `Bell.tsx` | 0 imports |
| `apps/web/src/components/Notifications/NotificationItem.jsx` | `NotificationItem.tsx` | 0 imports |
| `apps/web/src/components/Notifications/NotificationsPanel.jsx` | `NotificationsPanel.tsx` | 0 imports |

### Unused Utilities / Types

| File | Purpose | References |
|------|---------|------------|
| `apps/web/src/utils/logger.d.ts` | Type declaration for logger.js | 0 imports (logger.js itself has 180+ refs) |
| `apps/web/src/utils/mapProfileToCard.ts` | Unknown utility | 0 imports |
| `apps/web/src/utils/payload.ts` | Unknown utility | 0 imports |

### Investigate Before Archiving

| File | Notes |
|------|-------|
| `apps/web/src/components/Admin/CampaignContributionQueue.jsx` | Not wired into routes. May be superseded by CampaignReviewQueue.jsx |
| `apps/web/src/types/mentorship.ts` | Type defs with 0 imports. Check if types are duplicated inline elsewhere |

---

## 02 — Duplicate Components (same name, different dir, one is dead)

| Dead File | Active File | Evidence |
|-----------|-------------|----------|
| `apps/web/src/components/FeatureGate.jsx` | `apps/web/src/components/shared/FeatureGate.jsx` | 0 imports to root version |
| `apps/web/src/components/FeatureUnavailable.jsx` | `apps/web/src/components/common/FeatureUnavailable.jsx` | 0 imports to root version |
| `apps/web/src/components/Notifications.js` | `apps/web/src/components/Notifications/Notifications.js` | 0 imports to root version |
| `apps/web/src/lib/permissions.js` | `apps/web/src/utils/permissions.js` | 0 imports to lib version (GroupsPage imports utils version) |
| `apps/web/src/styles/archive_v1_theme/ThemePicker.v1.jsx` | `apps/web/src/components/common/ThemePickerWidget.jsx` | Archived v1, zero refs |
| `apps/web/src/styles/archive_v1_theme/Navigation.v1.js` | `apps/web/src/components/Layout/Navigation.js` | Archived v1, zero refs |
| `apps/web/src/styles/archive_v1_theme/CollapsedSidebarNav.v1.jsx` | `apps/web/src/components/Layout/CollapsedSidebarNav.jsx` | Archived v1, zero refs |

### Compatibility Re-exports (KEEP — do not archive)

| File | Why Keep |
|------|----------|
| `apps/web/src/lib/roles.js` | Re-exports from `utils/roles.js` for backward compat. 4+ files import from `lib/roles` |
| `apps/web/src/components/Onboarding/ProfileGenieStep.jsx` | Wrapper around `Auth/ProfileGenieStep.jsx`. Imported by `OnboardingWizard.jsx` |

---

## 03 — Dead CSS / Styles

### Orphaned CSS Files

| File | Referenced By | Notes |
|------|--------------|-------|
| `design-tokens.css` (root) | 1 prototype HTML only | Marked DEPRECATED in header. Canonical: `apps/web/src/styles/brand-tokens.css` |
| `apps/web/src/stories/button.css` | Storybook Button.tsx only | Storybook default template |
| `apps/web/src/stories/header.css` | Storybook Header.tsx only | Storybook default template |
| `apps/web/src/stories/page.css` | Storybook Page.tsx only | Storybook default template |

### archive_v1_theme/ (entire folder — 9 files, zero references)

| File | Notes |
|------|-------|
| `apps/web/src/styles/archive_v1_theme/App.v1.css` | V1 hardcoded teal/navy theme |
| `apps/web/src/styles/archive_v1_theme/authV2.v1.css` | V1 auth styles |
| `apps/web/src/styles/archive_v1_theme/brand-tokens.v1.css` | V1 --fc-* variables |
| `apps/web/src/styles/archive_v1_theme/index.v1.css` | V1 index.css |
| `apps/web/src/styles/archive_v1_theme/tailwind.config.v1.js` | V1 tailwind config (Inter font) |
| `apps/web/src/styles/archive_v1_theme/CollapsedSidebarNav.v1.jsx` | V1 sidebar (already listed in 02) |
| `apps/web/src/styles/archive_v1_theme/Navigation.v1.js` | V1 nav (already listed in 02) |
| `apps/web/src/styles/archive_v1_theme/ThemePicker.v1.jsx` | V1 theme picker (already listed in 02) |
| `apps/web/src/styles/archive_v1_theme/MANIFEST.md` | Archive manifest for this folder |

---

## 04 — Stale Static Assets

### apps/web/public/ (orphaned)

| File | References | Notes |
|------|------------|-------|
| `apps/web/public/static/Logo.png` | 0 | Duplicate of main logo |

### apps/landing/public/ (Next.js defaults + duplicates)

| File | References | Notes |
|------|------------|-------|
| `apps/landing/public/Whitelogforgecircle.png` | 0 | Duplicate white logo |
| `apps/landing/public/file.svg` | 0 | Next.js default |
| `apps/landing/public/globe.svg` | 0 | Next.js default |
| `apps/landing/public/next.svg` | 0 | Next.js default |
| `apps/landing/public/vercel.svg` | 0 | Next.js default |
| `apps/landing/public/window.svg` | 0 | Next.js default |

### apps/web/src/stories/assets/ (orphaned)

| File | References | Notes |
|------|------------|-------|
| `accessibility.svg` | 0 | PNG version is used instead |
| `avif-test-image.avif` | 0 | Test file |

### prototypes/screenshots/ (4 files, 0 references)

| File | Notes |
|------|-------|
| `prototypes/screenshots/figma-current.png` | Design reference |
| `prototypes/screenshots/figma-forgecircle-ui-ux.png` | Design reference |
| `prototypes/screenshots/figma-legacy-captured.png` | Design reference |
| `prototypes/screenshots/figma-screenshot.png` | Design reference |

---

## 05 — Old Prototypes (15 HTML files + 4 screenshots = 19 files)

| File | Notes |
|------|-------|
| `prototypes/INTERACTIVE_PROTOTYPES.html` | Early interactive prototype |
| `prototypes/LEGACY_EXACT_PROTOTYPE.html` | Legacy prototype |
| `prototypes/PROFESSIONAL_UI_PROTOTYPES.html` | UI prototype v1 |
| `prototypes/PROFESSIONAL_UI_PROTOTYPES_V2.html` | UI prototype v2 (references deprecated design-tokens.css) |
| `prototypes/prototype_alumni_directory.html` | Alumni directory prototype |
| `prototypes/sidebar-theme-picker-studio.html` | Theme picker studio |
| `prototypes/ui-ux-checklist-interactive.html` | UX checklist |
| `prototypes/ui-ux-color-palette-comparison.html` | Color palette comparison |
| `prototypes/ui-ux-combined-admin-dashboard-mockup.html` | Admin dashboard mockup |
| `prototypes/ui-ux-curved-sidebar-final.html` | Curved sidebar |
| `prototypes/ui-ux-design-studio.html` | Design studio |
| `prototypes/ui-ux-design-system-mockup.html` | Design system mockup |
| `prototypes/ui-ux-redesign-progress-2026-07-08.html` | Redesign progress doc |
| `prototypes/ui-ux-refined-center.html` | Refined center prototype |

### KEEP (active prototype — do NOT archive)

| File | Why Keep |
|------|----------|
| `prototypes/admin-dashboard-v3-prototype.html` | **LOCKED V3 template** — active reference for Phase 2 Super Admin redesign |

---

## 06 — Stale Docs

### docs/archive/ (12 files — already in archive subdir, candidates for deeper archive)

| File | Notes |
|------|-------|
| `docs/archive/APP_ATLAS.md` | References old repo path |
| `docs/archive/DEEP_CONNECTION_CHECK_REPORT.md` | One-time audit 2026-07-09 |
| `docs/archive/DEPLOYMENT_FREEZE_POLICY.md` | Deployment freeze 2026-06-27 |
| `docs/archive/ForgeRouter_DUPLICATE_AND_OVERLAP_REPORT.md` | Historical ForgeRouter report |
| `docs/archive/ForgeRouter_PROMPT_UPGRADE_CHANGELOG.md` | Historical changelog |
| `docs/archive/ForgeRouter_SOURCE_PROMPT_MAPPING_MATRIX.md` | Historical mapping |
| `docs/archive/ForgeRouter_V2_FEEDBACK_IMPLEMENTATION_REPORT.md` | Historical V2 report |
| `docs/archive/ForgeRouter_V3_THREAD_AWARE_IMPLEMENTATION_REPORT.md` | Historical V3 report |
| `docs/archive/FOUNDER_FULL_APP_MANUAL_UAT_SCRIPT_2026_06_27.md` | One-time UAT script |
| `docs/archive/UIUX_DESIGN_SYSTEM.md` | 924 lines, likely superseded |
| `docs/archive/UIUX_IMPLEMENTATION_GUIDE.md` | Implementation guide |
| `docs/archive/admin-companies-scopeclosed.md` | Scope closure 2026-07-08 |

### Evaluate Before Archiving

| File | Question |
|------|----------|
| `docs/POST_LAUNCH_ROADMAP.md` | Still relevant for planning? |
| `docs/SENTRY_DSN_SETUP.md` | Is Sentry configured now? |
| `docs/UPTIME_MONITORING_SETUP.md` | Is monitoring configured now? |
| `docs/RESEND_EMAIL_TESTING.md` | Is email fully configured? |

---

## 07 — Legacy Migrations (VERIFIED against live DB 2026-07-14)

**Live DB:** 281 migrations applied total
**Method:** Queried `supabase_migrations.schema_migrations` via Supabase MCP `execute_sql`

### Active Chain (KEEP — do NOT archive)

| File | Why |
|------|-----|
| `supabase/migrations/20241207_000000_baseline_schema.sql` | Baseline |
| `supabase/migrations/20260622090026_p0b2_export_hardening.sql` | Baseline |
| `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` | Baseline |
| `supabase/migrations/README_ACTIVE_CHAIN.md` | Active chain reference |

### APPLIED to live DB — safe to archive (20 files)

These migrations were applied to the live DB under different version numbers (MCP assigns its own timestamps). The file content matches what's in production.

| File | DB Name Match | Status |
|------|--------------|--------|
| `20260624164158_p0f3_placement_officer_job_approval_trigger.sql` | p0f3_placement_officer_job_approval_trigger | APPLIED |
| `20260624220000_p0f3_placement_officer_role.sql` | p0f3_placement_officer_role | APPLIED |
| `20260624220100_p0f3_placement_officer_rls_rpc.sql` | p0f3_placement_officer_rls_rpc | APPLIED |
| `20260624220200_p0f3_feature_flags_read_policy.sql` | p0f3_feature_flags_read_policy | APPLIED |
| `20260624220300_p0f3_placement_lifecycle_rls.sql` | p0f3_placement_lifecycle_rls | APPLIED |
| `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | p0f2_placement_feature_flag_enforcement_expansion | APPLIED |
| `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` | p0f3_offer_letters_placement_officer_read_policy | APPLIED |
| `20260626_000000_p0f2_placement_function_fixes.sql` | p0f2_placement_function_fixes | APPLIED |
| `20260701_001000_fc_outcome_3b_placement_outcome_summary.sql` | fc_outcome_3b_placement_outcome_summary | APPLIED |
| `20260702_000000_fc_fix_1_profile_role_guard.sql` | fc_fix_1_profile_role_guard | APPLIED |
| `20260703_000000_fc_p0_1a_self_role_change_guard.sql` | fc_p0_1a_self_role_change_guard | APPLIED |
| `20260703_000001_fc_p0_1b_feature_flag_rpc_batch_1.sql` | fc_p0_1b_feature_flag_rpc_batch_1 | APPLIED |
| `20260703_000002_fc_p0_1b_fix_mentorship_connection_upsert.sql` | fc_p0_1b_fix_mentorship_connection_upsert | APPLIED |
| `20260703_000003_fc_p0_1b_feature_flag_rpc_batch_2.sql` | fc_p0_1b_feature_flag_rpc_batch_2 | APPLIED |
| `20260703_000004_fc_p0_1b_batch_2x_direct_write_dependency_closure.sql` | fc_p0_1b_batch_2x_direct_write | APPLIED |
| `20260703_000006_fc_p0_edge_2_notification_rpc_cron_guards.sql` | fc_p0_edge_2_notification_rpc_cron | APPLIED |
| `20260703_000007_fc_p0_edge_26_stale_cron_notification_helper_cleanup.sql` | fc_p0_edge_26_stale_cron | APPLIED |
| `20260704_000001_fc_p1_remaining_rpc_guards.sql` | fc_p1_remaining_rpc_guards | APPLIED |
| `20260712152346_fc_ui_11r_mentee_consent_rls.sql` | fc_ui_11r_mentee_consent_rls | APPLIED |
| `20260712161112_fc_ui_12r_employer_group_access.sql` | fc_ui_12r_employer_group_access | APPLIED |

### SUPERSEDED — safe to archive (1 file)

| File | Notes |
|------|-------|
| `20260714120000_unified_reports_and_warnings.sql` | NOT applied as single file. Applied as 4 chunks: unified_reports_warnings_chunk1-4 |

### NOT APPLIED to live DB — DO NOT ARCHIVE (27 files)

**CRITICAL:** These migrations have NOT been applied to the live database. Archiving them would lose unapplied schema changes. They must be applied first (or deliberately skipped with approval).

| File | DB Name Match | Status |
|------|--------------|--------|
| `20260626_000000_p1_placement_student_drive_visibility.sql` | — | NOT APPLIED |
| `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` | — | NOT APPLIED |
| `20260701_000000_fc_outcome_2_p0_leadership_summary.sql` | — | NOT APPLIED |
| `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` | — | NOT APPLIED |
| `20260703_000005_fc_p0_1b_batch_3_read_admin_guarding.sql` | — | NOT APPLIED |
| `20260704_000002_fc_p2_gdpr_dpdp_compliance.sql` | — | NOT APPLIED |
| `20260704_000003_fc_p3_email_e2e.sql` | — | NOT APPLIED |
| `20260704_000004_fc_p2_reverse_validation_fixes.sql` | — | NOT APPLIED |
| `20260707_000001_fc_p0_is_user_blocked_hardening.sql` | — | NOT APPLIED |
| `20260707_000002_fc_p0_feature_flag_gaps.sql` | — | NOT APPLIED |
| `20260707_000003_fc_p0_mentorship_ratelimited_guard.sql` | — | NOT APPLIED |
| `20260707_000004_fc_p1_get_user_role_no_silent_fallback.sql` | — | NOT APPLIED |
| `20260707_000005_fc_p1_approval_status_sync.sql` | — | NOT APPLIED |
| `20260707_000006_fc_p1_mentorship_global_rate_limit.sql` | — | NOT APPLIED |
| `20260707_000007_fc_p1_notification_digest_locking.sql` | — | NOT APPLIED |
| `20260707_000008_fc_p2_job_source_type_tightening.sql` | — | NOT APPLIED |
| `20260707_000009_fc_p2_admin_notes_length_check.sql` | — | NOT APPLIED |
| `20260707_000010_fc_p2_privilege_guard_documentation.sql` | — | NOT APPLIED |
| `20260708_000002_alumni_profile_ui_enhancements.sql` | — | NOT APPLIED |
| `20260708_000004_contact_submissions_table.sql` | — | NOT APPLIED |
| `20260712170000_p0_admin_function_email_templates_rls_fix.sql` | — | NOT APPLIED |
| `20260713120000_p0_mentee_consent_column.sql` | — | NOT APPLIED |
| `20260713120100_p0_placement_drive_state_machine.sql` | — | NOT APPLIED |
| `20260713130000_p1_employer_rls_blocks.sql` | — | NOT APPLIED |
| `20260713130100_p1_mentorship_advisory_lock.sql` | — | NOT APPLIED |
| `20260713130200_p1_connections_state_machine.sql` | — | NOT APPLIED |

### Rollback files

- Archive rollback files ONLY for the 20 APPLIED migrations above
- DO NOT archive rollback files for the 27 NOT APPLIED migrations

### supabase/migrations_legacy/ (118 files — already archived)

These are pre-baseline legacy migrations. Already in a legacy folder. Could be moved to a deeper archive or deleted if the baseline schema captures everything.

### .forgerouter/migrations_archive/ (6 files — already archived)

| File | Notes |
|------|-------|
| `.forgerouter/APPLY_MISSING_OBJECTS_2026-06-16.sql` | One-time fix |
| `.forgerouter/migrations_archive/20260615_news_10plus_final.sql` | Superseded |
| `.forgerouter/migrations_archive/20260615_news_9plus_hardening.sql` | Superseded |
| `.forgerouter/migrations_archive/20260615_news_gaps_fix.sql` | Superseded |
| `.forgerouter/migrations_archive/20260616_news_analytics_export.sql` | Superseded |
| `.forgerouter/migrations_archive/20260616_notification_analytics_export_rpc.sql` | Superseded |

### Superseded scripts

| File | Notes |
|------|-------|
| `scripts/production_wipe_keep_admin_v2.sql` | Superseded by v5 |
| `scripts/production_wipe_keep_admin_v3.sql` | Superseded by v5 |

---

## 08 — Achieved/ Artifacts (misspelled "Archived" folder at repo root)

| File | Notes |
|------|-------|
| `Achieved/enterprise_readiness_Archive.zip` | Old archive zip |
| `Achieved/02_app_audit_Archive.zip` | Old audit zip |
| `Achieved/schema.sql` | Old schema dump |
| `Achieved/package-lock.json` | Old lock file (pre-pnpm) |
| `Achieved/debug-article.js` | Debug script |
| `Achieved/.DS_Store` | OS junk |
| `Achieved/recovery_snapshots/git_diff_stat_before_restore_20260612_170751.txt` | Recovery snapshot |
| `Achieved/recovery_snapshots/git_status_before_restore_20260612_170933.txt` | Recovery snapshot |
| `Achieved/recovery_snapshots/git_status_before_restore_20260612_170751.txt` | Recovery snapshot |
| `Achieved/backups/remote_demo_before_payment_campaign_schema_20260609_2235.sql` | DB backup |
| `Achieved/backups/remote_demo_before_payment_campaign_data_20260609_2236.sql` | DB backup |

---

## 09 — Storybook Default Templates (8 files)

These are Storybook initialization defaults, not ForgeCircle components:

| File | Notes |
|------|-------|
| `apps/web/src/stories/Button.tsx` | Storybook template |
| `apps/web/src/stories/Header.tsx` | Storybook template |
| `apps/web/src/stories/Page.tsx` | Storybook template |
| `apps/web/src/stories/Button.stories.ts` | Storybook template |
| `apps/web/src/stories/Header.stories.ts` | Storybook template |
| `apps/web/src/stories/Page.stories.ts` | Storybook template |
| `apps/web/src/stories/button.css` | Storybook template CSS |
| `apps/web/src/stories/header.css` | Storybook template CSS |
| `apps/web/src/stories/page.css` | Storybook template CSS |

### KEEP (ForgeCircle stories — active design reference)

| File | Why |
|------|-----|
| `apps/web/src/stories/V2AppShell.stories.jsx` | Active design system prototype |
| `apps/web/src/stories/V2Header.stories.jsx` | Active design system prototype |
| `apps/web/src/stories/V2Sidebar.stories.jsx` | Active design system prototype |
| `apps/web/src/stories/V2StatCard.stories.jsx` | Active design system prototype |
| `apps/web/src/stories/assets/*.png/svg` | Used by Configure.mdx (except 2 orphaned listed in 04) |

---

## What Is NOT Archivable (confirmed active)

| Category | Items | Why |
|----------|-------|-----|
| ForgeRouter V4 prompts | All 32 files in `prompts/ForgeRouter_V4/` | Active operating system |
| Project docs index | `prompts/PROJECT/INDEX.md` + 583 indexed files | Active documentation |
| Governance docs | `docs/governance/*.md` | Active governance |
| Runbooks | `docs/RUNBOOK_*.md` | Active ops |
| Active migrations | 3 baseline files in active chain | Required for fresh resets |
| DB health check | `supabase/scripts/db_health_check.sql` | CI/CD gate |
| UAT scripts | `scripts/uat/*.sql` | Active UAT |
| Production wipe v5 | `scripts/production_wipe_keep_admin_v5.sql` | Latest version (KEEP) |
| Test fixtures | All PDFs in `scripts/uat/mock-assets/` | Active test assets |
| ForgeCircle-Android | 132 Kotlin files | Separate mobile app (no .git, part of monorepo) |
| k6 load tests | 13 files in `k6/` | Active load testing |
| Automation control | `automation/claude-devin-control/` | Active dev tooling |
| V3 prototype | `prototypes/admin-dashboard-v3-prototype.html` | LOCKED — active Phase 2 reference |
| All unit tests | 71 test files | All have valid source files |
| All E2E tests | 90+ spec files | Stale refs are comments only |

---

## ClaimSafety Checkpoint

```
What is proven:
  - 111 files identified as archivable via import-graph analysis + live DB verification
  - 8 orphaned source files have zero imports (verified by grep)
  - 7 duplicate components have zero imports to the dead copy (verified)
  - archive_v1_theme/ has zero references (verified)
  - templates-preview/ (1.4GB) already deleted (confirmed non-existent)
  - All 71 unit tests have valid source files (verified)
  - V3 admin dashboard prototype is LOCKED (per AGENTS.md rule)
  - 281 migrations applied to live DB (verified via supabase_migrations.schema_migrations)
  - 20 of 47 candidate migrations ARE applied (under different version numbers) — safe to archive
  - 1 migration (unified_reports_and_warnings) superseded by chunked version — safe to archive
  - 27 of 47 candidate migrations are NOT APPLIED to live DB — MUST NOT archive

What is assumed:
  - Storybook is not actively used for component development (medium confidence)

What is unknown:
  - Whether CampaignContributionQueue.jsx is intentionally deferred or dead
  - Whether types/mentorship.ts types are duplicated inline elsewhere
  - Whether the 27 unapplied migrations are intentionally deferred or forgotten

What is not tested:
  - Build still passes after archiving (disk is full — cannot run pnpm build)

Allowed claim:
  "111 files identified as archivable. 21 migrations verified as applied to live DB
   and safe to archive. 27 migrations verified as NOT applied and must not be archived.
   8 source files and 7 duplicates confirmed orphaned with zero imports."

Forbidden claim:
  "All 47 non-active-chain migrations are safe to archive" — 27 of them have NOT
   been applied to the live database. Archiving them would lose unapplied schema changes.

Next action:
  1. Ashwin frees disk space (103Mi free → need 2GB+ for build verification)
  2. Ashwin decides what to do with 27 unapplied migrations (apply or deliberately skip)
  3. Move the 21 verified-applied migrations + 111 other files to archive/ subfolders
  4. Run pnpm build to verify zero broken imports
  5. Commit

Gate tag: STAGE-HOLD (blocked on disk space + decision on 27 unapplied migrations)
```
