# FADOS Root Artifact Legacy Registry

**Date:** 2026-06-14
**Branch:** 12th-june
**Active Module:** Alumni Giving
**Purpose:** Explicitly mark stale historical FADOS artifacts in repo root so that future `/fados-autopilot` Stage 0 checks can distinguish them from active scope inputs.

---

## Registry Policy

Any file listed in this registry:
- Is considered a **historical artifact**, not an active scope input.
- **May be ignored** by `/fados-autopilot` Stage 0 module contradiction checks.
- **Must NOT be deleted** by the autopilot (human decision required for archive).
- **Must NOT be overwritten** by the autopilot (new artifacts go to `.fados/runs/<timestamp>/`).

Files NOT listed in this registry are treated as active scope inputs and will trigger a P0 halt if they contradict the detected module.

---

## Stale Artifacts

### 1. FADOS_DISCOVERY_REPORT.md
| Attribute | Value |
|-----------|-------|
| File path | `FADOS_DISCOVERY_REPORT.md` (repo root) |
| Claimed module | **Job Portal** |
| Current active module | Alumni Giving |
| Why stale | Produced during a prior FADOS session on Job Portal. Active work (dirty files, scope gate) is now Alumni Giving. |
| Date produced | 2026-06-14 (same date as current work, but from earlier session) |
| Ignorable by Stage 0 | **YES** — explicitly listed in this registry |
| Safe to delete | No — preserve as historical evidence until human archives |

### 2. FADOS_SURFACE_MAP.md
| Attribute | Value |
|-----------|-------|
| File path | `FADOS_SURFACE_MAP.md` (repo root) |
| Claimed module | **Job Portal** |
| Current active module | Alumni Giving |
| Why stale | Same prior session as Discovery Report. Job Portal surface map is not relevant to current Alumni Giving scope. |
| Date produced | 2026-06-14 |
| Ignorable by Stage 0 | **YES** |
| Safe to delete | No |

### 3. FADOS_UNKNOWN_DECISIONS.md
| Attribute | Value |
|-----------|-------|
| File path | `FADOS_UNKNOWN_DECISIONS.md` (repo root) |
| Claimed module | **Job Portal** |
| Current active module | Alumni Giving |
| Why stale | Same prior session. Job Portal unknowns are not current blockers. |
| Date produced | 2026-06-14 |
| Ignorable by Stage 0 | **YES** |
| Safe to delete | No |

---

## Active Scope Inputs (NOT Stale)

These files are **active** and must be honored by Stage 0:

| File | Module | Status |
|------|--------|--------|
| `FADOS_SCOPE_AND_SAFETY_GATE.md` | Alumni Giving | ACTIVE — anchor for current scope |
| `FADOS_V4_CLEANUP_REPORT.md` | N/A (FADOS meta) | ACTIVE — repo-wide cleanup record |
| `FADOS_V4_REPO_AUDIT_COMPLETE_20260609.md` | N/A (FADOS meta) | ACTIVE — repo-wide audit record |

---

## ClaimSafety Note

**Proven:** The three Job Portal artifacts are from a prior session and do not reflect current work.
**Assumed:** Future FADOS sessions on Job Portal will produce new artifacts in `.fados/runs/`, not repo root.
**Unknown:** Whether the human wants to archive these files to `_archive/` or keep them in root for reference.
**Contradicted:** None — the registry resolves the contradiction by explicitly flagging stale artifacts.
**Blocked:** None — registry is now in place; autopilot can proceed after human commits current work.

---

*This registry is read by `/fados-autopilot` Stage 0. Do not edit without understanding the module contradiction detection logic.*
