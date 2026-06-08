# Phase 6 — Archive and Delete Plan

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Mode:** DISCOVERY ONLY

---

## Archive and Delete Matrix

| # | Source Path | Keep/Archive/Delete Later | Reason | Required Backup? | Archive Destination | Safe Delete Condition |
|---|-------------|--------------------------|--------|------------------|---------------------|----------------------|
| 1 | `Alumni-Standalone-CLEAN-RESCUE` | **KEEP** | Canonical repo, single source of truth | N/A (is SSOT) | N/A | Never delete |
| 2 | `Alumni Standalone` | **Archive then Delete Later** | Older standalone source; contains archive/mobile and archive/backend references | Git bundle + directory zip | External drive or cloud storage (`_ALUMNI_ARCHIVE/standalone-20260609/`) | After harvest verification and archive confirmation |
| 3 | `Alumni Tenant` | **Archive then Delete Later** | Tenant experiment; contains reusable features but also 421 uncommitted changes and potential secrets | Git bundle + directory zip (secrets scrubbed) | External drive or cloud storage (`_ALUMNI_ARCHIVE/tenant-20260609/`) | After harvest verification and secrets audit |
| 4 | `QA Forge` | **Keep** | Separate QA automation product (`@forgeqa/mvp`) | None | N/A | Do not delete |
| 5 | `Backup` | **Archive then Delete Later** | Contains evidence vault, trash review, and git bundle; mixed content | Full directory zip | External drive (`_ALUMNI_ARCHIVE/backup-20260609/`) | After evidence is separated and archived |
| 6 | `_RESCUE_BACKUPS` | **Archive then Delete Later** | Git bundle backup of alumni standalone before rescue | Verify bundle integrity | External drive (`_ALUMNI_ARCHIVE/rescue-backups-20260609/`) | After bundle integrity verified and copied |
| 7 | `_ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145` | **Delete Now** | Empty directory, 0 bytes | None | N/A | Safe to delete immediately |
| 8 | `Don't delete AMET Supabase backup` | **QUARANTINE + Archive** | Client-specific AMET backup; may contain production credentials, PII, client branding | Full directory zip with secrets audit | External encrypted storage (`_CLIENT_ARCHIVE/amet-backup-20260609/`) | Never merge into product; archive separately |
| 9 | `Review System` | **Archive then Delete Later** | Old school-reviews experiment, unrelated to alumni product | Directory zip | External drive (`_ALUMNI_ARCHIVE/review-system-20260609/`) | After confirmation of no reusable code |
| 10 | `SchoolSphere` | **Ignore / Keep** | Separate product (school management SaaS) | None | N/A | User discretion |
| 11 | `TaskMasterPro` | **Ignore / Keep** | Separate product (task management) | None | N/A | User discretion |
| 12 | `College Database India` | **Ignore / Keep** | Separate Python scraping project | None | N/A | User discretion |
| 13 | `_DEVIN_EMPTY_TEST` | **Delete Now** | Empty test directory | None | N/A | Safe to delete immediately |

---

## Detailed Archive Plan

### 1. Alumni Standalone

**Contents to Archive:**
- Full git repository (including `.git/`)
- `archive/` subdirectory (backend, mobile, docs, CSV exports, schema files)
- Any `.env` files (scrub secrets before archiving)

**Why Archive:**
- Contains `archive/mobile/` (Capacitor mobile app shell)
- Contains `archive/backend/` (FastAPI Python backend)
- Contains `archive/docs/` (project documentation)
- Contains old schema exports that may be useful for historical reference
- Immediate predecessor to CLEAN_RESCUE; may have code not yet harvested

**Pre-Archive Actions:**
1. Run `git bundle create standalone-archive.bundle --all`
2. Create full directory ZIP excluding `node_modules/` and `.env` files
3. Label with date and commit hash (`6ea5198`)

**Safe Delete Condition:**
- Archive verified on external storage
- All desired features harvested or documented as not needed
- Mobile app shell copied to CLEAN_RESCUE if desired
- Backend reference copied to CLEAN_RESCUE if desired

---

### 2. Alumni Tenant

**Contents to Archive:**
- Full git repository (including `.git/`)
- `archive/backend/` (FastAPI backend)
- All 421 uncommitted files (audit for secrets first)

**Why Archive:**
- Contains multi-tenant architecture that may be useful for future product pivot
- Contains reusable features: offer letters, group polls/resources, notification batching, CSV ingest, TSA onboarding, test infrastructure
- Contains RBAC, rate limiting, health monitoring patterns
- 421 uncommitted changes may contain important work in progress

**CRITICAL WARNING:**
- **421 uncommitted changes** may contain `.env` files, API keys, Supabase service role keys, or other secrets
- **DO NOT archive without first scanning for secrets**
- Use `git status` to list all uncommitted files
- Use `grep -rE '(sk_live|password|key|token|secret)'` on uncommitted files (do not read values)
- Quarantine any files containing actual secrets; replace with `.env.example` templates

**Pre-Archive Actions:**
1. List all uncommitted files: `git status --short`
2. Scan for secrets and PII
3. Scrub or exclude secret files from archive
4. Create git bundle: `git bundle create tenant-archive.bundle --all`
5. Create full directory ZIP excluding `node_modules/`, `.env` files, and quarantined secrets
6. Label with date and commit hash (`f7eb76e`)

**Safe Delete Condition:**
- Archive verified on external storage
- Secrets audit completed and documented
- All harvest candidates extracted and tested in CLEAN_RESCUE
- Uncommitted changes reviewed and either merged, discarded, or documented

---

### 3. Backup Folder

**Contents to Archive:**
- `ForgeCircle_EVIDENCE_VAULT/` — client evidence, handover materials
- `ForgeCircle_TRASH_REVIEW/` — deleted files under review
- `forgecircle-pre-deep-cleanup-20260608-235622.bundle` — git bundle before cleanup
- `Alumni Standalone-74727f50/` — copy of standalone repo
- `_DEVIN_WINDSURF_DISABLED_BACKUP_74727f50/` — IDE backup
- `_NODE_MODULES_BACKUP_74727f50/` — dependency backup

**Why Archive:**
- Evidence vault contains client handover materials that must be preserved for legal/compliance reasons
- Trash review may contain accidentally deleted features
- Git bundle is a point-in-time backup

**Pre-Archive Actions:**
1. Separate evidence vault from code backups
2. Archive evidence vault to `_CLIENT_ARCHIVE/forgecircle-evidence-20260609/`
3. Archive code backups to `_ALUMNI_ARCHIVE/backup-code-20260609/`
4. Review trash review folder for any accidentally deleted useful features

**Safe Delete Condition:**
- Evidence vault archived separately
- Trash review inspected and any useful items rescued
- Git bundle integrity verified

---

### 4. Don't delete AMET Supabase backup

**Contents to Quarantine:**
- `AMET full project backup before Handover/` — appears to be full AMET project files
- `backups/` — additional backup files
- `.env.e2e.SENSITIVE` — confirmed secret file in evidence vault

**Why Quarantine:**
- **CLIENT-SPECIFIC:** Contains AMET branding, handover materials, production data
- **SECRET RISK:** Likely contains production Supabase keys, credentials
- **PII RISK:** May contain client user data, employee data
- **LEGAL/COMPLIANCE:** Must be preserved but SEPARATELY from product repo

**Pre-Archive Actions:**
1. Do NOT open or read client data files unless necessary for audit
2. Create encrypted archive on external storage
3. Label clearly as `CLIENT-AMET-BACKUP-20260609`
4. Document what is archived (file list only, not contents)
5. Never push this archive to any git repository

**Safe Delete Condition:**
- NEVER delete without explicit client authorization
- Archive is the permanent retention method

---

### 5. _RESCUE_BACKUPS

**Contents:**
- `alumni-standalone-before-rescue-20260609-013318.bundle` — git bundle
- `source-file-manifest-20260609-013325.txt` — file manifest

**Pre-Archive Actions:**
1. Verify bundle integrity: `git bundle verify alumni-standalone-before-rescue-20260609-013318.bundle`
2. Copy to external storage

**Safe Delete Condition:**
- Bundle integrity verified
- Copied to external storage
- `Alumni Standalone` full archive also completed (this bundle is redundant with the full repo)

---

## Delete-Now Candidates

| Path | Reason | Action |
|------|--------|--------|
| `_ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145` | Empty directory (0 bytes) | `rmdir` |
| `_DEVIN_EMPTY_TEST` | Empty test directory (48K) | `rm -rf` |

---

## Archive Verification Checklist

Before deleting any source, confirm:
- [ ] Archive copied to external storage (not just local disk)
- [ ] Archive integrity verified (ZIP can be opened, git bundle verified)
- [ ] Secrets scanned and scrubbed from archive
- [ ] File list documented
- [ ] Harvest candidates already extracted or documented as not needed
- [ ] Evidence vault archived separately from product code
- [ ] Client backups archived separately and encrypted

---

*End of Phase 6. No files were modified. No deletions performed.*
