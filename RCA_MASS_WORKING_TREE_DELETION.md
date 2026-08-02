# RCA: Mass Working-Tree Deletion Incident

**Incident ID:** RCA-MWWT-2026-07-22
**Date detected:** 2026-07-22
**Severity:** High (repo-health risk, potential data loss)
**Status:** Tracked files restored; root cause identified; prevention actions pending
**Methods used:** 5 Whys, Timeline Analysis, ForgeRCA domain mapping (Software/SRE)

---

## 1. Summary

At the start of the current session the ForgeCircle working tree contained **1,261 deleted tracked files**, including `AGENTS.md`, `README.md`, audit screenshots, SQL schema files, source code, tests, and reports. The deletions were **not intentional** and are consistent with a broad non-hidden-file deletion (most probable: `rm -rf *` or equivalent) executed in the repository root, likely during a disk-cleanup attempt after a recent `ENOSPC` build failure.

All 1,261 tracked files were recovered from git with `git restore .`. However, several **untracked** audit artifacts created in the previous session were permanently lost because they had never been committed.

---

## 2. Impact

| Category | Impact |
|---|---|
| Tracked files | 1,261 files deleted from working tree; recoverable from git. No HEAD changes. |
| Untracked artifacts | Multiple reports/RCAs lost (see §8). Not recoverable from git. |
| Source code | `apps/`, `packages/`, `scripts/`, `tests_archive/` files deleted — build would have failed. |
| Schema / migrations | 606 `.sql` files under `supabase/` deleted — local DB and CI at risk. |
| Documentation | `AGENTS.md`, `README.md`, `apps/docs/`, `docs/` files deleted. |
| Visual audit evidence | 192 `.png` screenshots deleted. |
| Time | Session diverted to restore + investigate before continuing build/config checks. |

---

## 3. Timeline (reconstructed)

| Time (approx) | Event |
|---|---|
| 2026-07-21 | Previous session completes Privacy Center, Profile, Support, Platform Gaps audits; creates evidence reports; starts production build. |
| 2026-07-21 (late) | Build fails with `ENOSPC: no space left on device` (per prior summary). Disk cleanup attempted. |
| 2026-07-21 → 2026-07-22 | A broad deletion command removes all non-hidden files in the repo root. Hidden dirs (`.git`, `.devin`, `.forgerouter`, `.windsurf`, etc.) survive. |
| 2026-07-22 (start of session) | User observes 1,261 deletions in `git status`; flags as major repo-health risk. |
| 2026-07-22 | Agent runs `git restore .`; all 1,261 tracked files restored; working tree becomes clean. |
| 2026-07-22 | `git fsck --full` run; repository object store intact with expected dangling objects. |

---

## 4. Evidence

### 4.1 Git status at detection
```
$ git status --short
 D AGENTS.md
 D README.md
 D apps/docs/audits/screenshots/visual-audit/...     (192 .png files)
 D apps/...                                           (345 files)
 D supabase/...                                       (592 files)
 D tests_archive/...                                  (237 files)
 ...
Total: 1,261 deleted tracked files, 0 additions, 0 modifications.
```

### 4.2 File-type breakdown
| Extension | Count | Likely content |
|---|---|---|
| `.sql` | 606 | Schema blueprints, migrations, fix scripts |
| `.png` | 192 | Visual-audit screenshots |
| `.md` | 174 | Reports, docs, `AGENTS.md`, `README.md` |
| `.ts` | 151 | Tests, types, scripts |
| `.js` | 88 | Source, scripts |
| `.jsx` | 30 | React components |
| `.html` | 5 | Static pages |
| `.tsx` | 1 | Component |

### 4.3 Top-level directory breakdown
| Directory | Deletions |
|---|---|
| `supabase/` | 592 |
| `apps/` | 345 |
| `tests_archive/` | 237 |
| `archive/` | 51 |
| `docs/` | 10 |
| `automation/` | 10 |
| `apps/reports/` (subset) | 6 |
| `scripts/` | 5 |
| `prompts/` | 2 |
| `packages/` | 1 |
| `README.md` | 1 |
| `AGENTS.md` | 1 |

### 4.4 Surviving hidden directories
The following hidden directories survived, which is the exact pattern expected from `rm -rf *` (shell globs do not match leading-dot entries):
- `.git/`
- `.claude/`
- `.codex/`
- `.devin/`
- `.forgerouter/`
- `.forge/`
- `.turbo/`
- `.vscode/`
- `.windsurf/`
- `node_modules/.bin/`
- `node_modules/.pnpm/`
- `node_modules/.vite/`
- `supabase/.branches/`
- `supabase/.temp/`

### 4.5 Git reflog
No `git reset --hard`, `git checkout <old-commit>`, or destructive git operation appears in `git reflog`. The deletions occurred only in the working tree.

### 4.6 Shell history
The accessible shell history (`~/.zsh_history`) contains cleanup commands for external paths (e.g., `rm -rf .../acp-events-backup`) and temporary files, but **does not contain the exact command that deleted the ForgeCircle files**. The exact command was either run in a different shell/session or not persisted.

---

## 5. Root Cause Analysis (5 Whys)

**Why were 1,261 tracked files deleted from the working tree?**
→ A broad deletion command was executed in the repository root.

**Why was a broad deletion command executed?**
→ A disk-cleanup operation was attempted after a `vite build` failed with `ENOSPC: no space left on device`.

**Why did the cleanup delete source/repo files instead of only build artifacts?**
→ The command matched all non-hidden files (consistent with `rm -rf *` or `find . -not -path '*/\.*' -delete`) and had no path or file-type exclusions for source, schema, docs, or reports.

**Why was a destructive command used without verifying what would be deleted?**
→ No dry-run (`git clean -fdxn`, `rm -rf` on explicit paths, or `du` review) and no `git status` pre-check were performed.

**Why was there no safety gate?**
→ No repository cleanup SOP exists; cleanup was done ad-hoc on the working tree rather than in a disposable build directory or container.

### Root cause (most probable)
A broad, ungated deletion command such as `rm -rf *` executed in the ForgeCircle repository root as part of disk cleanup, deleting every non-hidden tracked and untracked file while leaving hidden directories intact.

### Confidence
- **Pattern match:** High — the survival of only hidden directories is the hallmark of a shell-glob-based deletion.
- **Exact command:** Not proven — no shell log or transcript captured it.
- **Intent:** Low — the deletions were not intentional source removal; they correlate with the ENOSPC/cleanup context.

---

## 6. Contributing Factors

1. **Build output consumed disk space** — `apps/web/build/`, `node_modules/`, and large `.png` audit screenshots reduced free space until the production build failed.
2. **Untracked audit artifacts existed** — evidence reports and RCAs created in the previous session were not committed, so they were not recoverable.
3. **Cleanup targeted the repo root** — instead of a disposable build directory (`apps/web/build/`, `dist/`, `.turbo/`, `node_modules/.cache/`), the cleanup operation apparently ran from the repository root.
4. **No protected-file check** — `AGENTS.md` and `README.md` were deleted alongside everything else.
5. **No post-cleanup verification** — `git status` was not checked after cleanup, allowing the deletions to persist across sessions.

---

## 7. Remediation Already Applied

| Action | Result |
|---|---|
| `git restore .` | All 1,261 tracked files restored to working tree. |
| `git status --short` | Clean (0 changes). |
| `git fsck --full` | Object store intact; dangling objects present but no corruption. |
| `ls -l AGENTS.md README.md` | Both present and readable. |
| `du -sh apps/docs/audits/screenshots/visual-audit` | 14 MB restored. |

---

## 8. Untracked Artifacts Lost (Not Recoverable from Git)

These files were created in the previous session but never committed. They were deleted in the same event and cannot be recovered via git:

- `RCA_JIRA_BOARD_NOT_UPDATED.md`
- `apps/reports/MODULE_PRIVACY_CENTER_EVIDENCE.md`
- `apps/reports/MODULE_PROFILE_EVIDENCE.md`
- `apps/reports/MODULE_SUPPORT_EVIDENCE.md`
- `apps/reports/MODULE_PLATFORM_GAPS_EVIDENCE.md`
- Any other untracked files created during the previous session that were not captured by git or the conversation summary.

**Recommendation:** Regenerate these reports from the live Supabase/state data or recover from an external backup if one exists.

---

## 9. Prevention Actions

1. **Never run `rm -rf *` in a repo root.** Use explicit, scoped cleanup commands or `git clean` with dry-run first.
2. **Dry-run before destructive cleanup.** Use `git clean -fdxn` or `rm -rf` on explicit build directories only.
3. **Commit audit artifacts immediately.** Any report, RCA, or evidence file that should survive must be `git add` + `git commit` before the session ends.
4. **Pre-cleanup `git status` gate.** Before any bulk deletion, run `git status --short` and confirm the list is empty or limited to intended build artifacts.
5. **Scope cleanup to known build directories.** Prefer cleaning:
   - `apps/web/build/`
   - `apps/landing/build/`
   - `.turbo/`
   - `node_modules/.cache/`
   - `supabase/.temp/`
   rather than the repo root.
6. **Post-cleanup verification.** After any cleanup, run `git status --short` and, if needed, `git restore .` before proceeding.
7. **Add a repo cleanup SOP.** Document the approved safe-clean command and require a second person or dry-run approval for any root-level deletion.

---

## 10. Verification Checklist

- [x] `git status --short` is empty.
- [x] `AGENTS.md` and `README.md` exist.
- [x] `apps/docs/audits/screenshots/visual-audit/` restored (14 MB).
- [x] `git fsck --full` shows no corruption.
- [ ] Build passes after restore (run separately).
- [ ] Lost untracked reports regenerated and committed.

---

## 11. Open Questions

1. What was the exact command that caused the deletion? (Shell history/tracing did not capture it.)
2. Is there a Time Machine, Devin snapshot, or other backup that contains the lost untracked reports?
3. Should the lost evidence reports be regenerated now, or are the Jira comment summaries sufficient?

---

*Generated by Devin — ForgeRCA Software/SRE method (5 Whys + Timeline)*
