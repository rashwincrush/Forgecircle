# Phase 1 — Local Instance Inventory

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Scope:** All directories under `/Users/ashwin/Desktop/AI Projects/`
**Mode:** DISCOVERY ONLY — no files modified

---

## Summary

| Metric | Value |
|--------|-------|
| Total directories scanned | 13 |
| Independent git repos found | 5 |
| Non-git directories found | 8 |
| Alumni/ForgeCircle-related candidates | 7 |
| Unrelated products | 3 |
| Backup/evidence directories | 4 |

---

## Important Note on Git Attribution

Several non-git directories below showed identical git metadata (`2bb0436f ... branch 29-dec-2025`) because the user's **home directory (`/Users/ashwin`) is itself a git repository**, and `git` traverses upward when no `.git` directory exists locally. These directories are **not independent git repos** and must not be treated as such.

---

## Complete Inventory Table

| # | Path | Size | Git? | Branch | HEAD / Last Commit | Type | Risk | Recommended Action |
|---|------|------|------|--------|-------------------|------|------|-------------------|
| 1 | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` | 64M | YES | `rescue/clean-product-snapshot-20260609` | `a2c88a8` (2026-06-09) | **Canonical current repo** | LOW | **Protect and preserve as SSOT** |
| 2 | `/Users/ashwin/Desktop/AI Projects/Alumni Standalone` | 1.9G | YES | `29-dec-2025` | `6ea5198` (2026-06-08) | Old source repo (pre-rescue standalone) | MEDIUM | Review for harvestable features; archive later |
| 3 | `/Users/ashwin/Desktop/AI Projects/Alumni Tenant` | 3.5G | YES | `update-to-11-dec` | `f7eb76e` (2025-12-14) | Tenant experiment / multi-tenant source | HIGH | Deep audit for reusable logic; archive later |
| 4 | `/Users/ashwin/Desktop/AI Projects/QA Forge` | 85M | NO | N/A | N/A | QA automation tooling (ForgeQA MVP) | LOW | Keep as separate tool; do not merge into product repo |
| 5 | `/Users/ashwin/Desktop/AI Projects/Backup` | 2.0G | NO | N/A | N/A | Backup / evidence vault / trash review | MEDIUM | Archive evidence separately; inspect for missing code |
| 6 | `/Users/ashwin/Desktop/AI Projects/_RESCUE_BACKUPS` | 44M | NO | N/A | N/A | Git bundle backup (pre-rescue) | LOW | Keep as git-level backup; can delete after archive verification |
| 7 | `/Users/ashwin/Desktop/AI Projects/_ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145` | 0B | NO | N/A | N/A | Empty placeholder directory | NONE | Safe to remove (empty) |
| 8 | `/Users/ashwin/Desktop/AI Projects/Don't delete AMET Supabase backup` | 2.0G | NO | N/A | N/A | AMET client-specific backup | HIGH | **QUARANTINE** — client data, do not merge into product |
| 9 | `/Users/ashwin/Desktop/AI Projects/Review System` | 95M | NO | N/A | N/A | Old school-reviews experiment | LOW | Unrelated to alumni product; archive or delete later |
| 10 | `/Users/ashwin/Desktop/AI Projects/SchoolSphere` | 414M | YES | `main` | `66c9912` (2025-11-13) | Separate product (school management SaaS) | NONE | Unrelated to alumni product; ignore |
| 11 | `/Users/ashwin/Desktop/AI Projects/TaskMasterPro` | 402M | YES | `main` | `7993f97` (2025-08-21) | Separate product (task management) | NONE | Unrelated to alumni product; ignore |
| 12 | `/Users/ashwin/Desktop/AI Projects/College Database India` | 928K | NO | N/A | N/A | Python data scraping project | NONE | Unrelated to alumni product; ignore |
| 13 | `/Users/ashwin/Desktop/AI Projects/_DEVIN_EMPTY_TEST` | 48K | NO | N/A | N/A | Empty Devin test directory | NONE | Safe to remove |

---

## Instance Deep Dives

### 1. Alumni-Standalone-CLEAN-RESCUE (Canonical Candidate)
- **Framework:** React 18 + Supabase (modern stack with `@headlessui/react`, `@radix-ui`, `@sentry/react`, `@tanstack/react-query` v5, `@vercel/analytics`)
- **Structure:** Frontend-only in `frontend/`, Supabase config in `supabase/`, no root `package.json`
- **Git health:** Clean (2 uncommitted files), recent commits, active branch
- **Last meaningful commit:** 2026-06-09
- **Assessment:** This is the cleanest, most recent standalone build. Likely intended as canonical.

### 2. Alumni Standalone
- **Framework:** React 18 + Supabase (older: `@heroicons/react`, `@mui/material`, `@tanstack/react-query` v4, `react-scripts`)
- **Structure:** Root `package.json` + `frontend/package.json` + `supabase/config.toml`
- **Git health:** Clean working tree, branch `29-dec-2025`
- **Last meaningful commit:** 2026-06-08 (one day older than CLEAN_RESCUE)
- **Assessment:** Immediate predecessor to CLEAN_RESCUE. May contain features stripped during rescue cleanup.

### 3. Alumni Tenant
- **Framework:** React 18 + Supabase + FastAPI backend (`uvicorn main:app`)
- **Structure:** Root `package.json` with `concurrently` dev script, `frontend/`, `backend/`, `supabase/`
- **Git health:** **421 uncommitted changes**, branch `update-to-11-dec`
- **Last meaningful commit:** 2025-12-14 (6 months old)
- **Assessment:** Contains multi-tenant/backend experiments. High risk of stale code, legacy roles, and uncommitted secrets. Must be inspected but not blindly merged.

### 4. QA Forge
- **Framework:** TypeScript/Node CLI tool (`vitest`, `playwright`, `commander`)
- **Structure:** `src/`, `fixtures/`, `artifacts/`, `dist/`
- **Git health:** N/A (no `.git`)
- **Assessment:** Separate QA automation product (`@forgeqa/mvp`). Not alumni feature code. Keep as standalone tool.

### 5. Backup
- **Contents:**
  - `Alumni Standalone-74727f50` — appears to be a copy of Alumni Standalone
  - `ForgeCircle_EVIDENCE_VAULT` — client/handover evidence
  - `ForgeCircle_TRASH_REVIEW` — deleted files under review
  - `forgecircle-pre-deep-cleanup-20260608-235622.bundle` — git bundle before cleanup
  - `_DEVIN_WINDSURF_DISABLED_BACKUP_74727f50` — IDE backup
  - `_NODE_MODULES_BACKUP_74727f50` — dependency backup
- **Assessment:** Mixed bag. Evidence vault must be archived separately. Trash review may contain accidentally deleted features. The git bundle is redundant with `_RESCUE_BACKUPS`.

### 6. _RESCUE_BACKUPS
- **Contents:**
  - `alumni-standalone-before-rescue-20260609-013318.bundle` — git bundle
  - `source-file-manifest-20260609-013325.txt` — file manifest
- **Assessment:** Low-risk git backup. Verify bundle integrity before considering deletion.

### 7. _ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145
- **Contents:** Empty directory
- **Assessment:** Created as placeholder. Safe to remove.

### 8. Don't delete AMET Supabase backup
- **Contents:**
  - `AMET full project backup before Handover` — appears to be full AMET project files
  - `backups/` — additional backup files
- **Assessment:** **CLIENT-SPECIFIC. DO NOT MERGE INTO PRODUCT.** Contains AMET branding, handover materials, and potentially production credentials. Must be quarantined and archived outside any clean product repo.

### 9. Review System
- **Contents:** `school-reviews-saas/` subfolder
- **Assessment:** Unrelated experiment. Not part of alumni/ForgeCircle product line.

---

## Risk Classification

| Risk Level | Instances | Concern |
|------------|-----------|---------|
| **HIGH** | Alumni Tenant, Don't delete AMET Supabase backup | Uncommitted changes (421), stale branch, client data, potential secrets |
| **MEDIUM** | Alumni Standalone, Backup | Old but stable; mixed evidence/code may cause confusion |
| **LOW** | CLEAN_RESCUE, QA Forge, _RESCUE_BACKUPS | Clean state; QA Forge is separate product |
| **NONE** | SchoolSphere, TaskMasterPro, Review System, College Database India, _ALUMNI_CONSOLIDATION_BACKUPS, _DEVIN_EMPTY_TEST | Unrelated or empty |

---

## Recommended Immediate Actions (Post-Discovery)

1. **Tag `CLEAN_RESCUE`** with a pre-harvest tag before any file movement.
2. **Archive the AMET backup** to an external location outside all repos.
3. **Scan `Alumni Tenant` working tree** for uncommitted `.env`, `config.json`, or credential files before any inspection.
4. **Do not delete `Alumni Standalone`** until feature harvest is complete.
5. **Empty directories** (`_ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145`, `_DEVIN_EMPTY_TEST`) are safe to remove after confirmation.

---

*End of Phase 1. No files were modified during this scan.*
