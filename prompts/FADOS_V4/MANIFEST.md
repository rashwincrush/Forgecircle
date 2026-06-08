# MANIFEST — FADOS v4

## Package Contents

### Core (New in v4)
- `00_FADOS_CORE_CONTRACT.md` — 252 lines — **Single source of truth** for context scan, safety rules, input intake, output contracts, anti-redundancy, auto-triggers, council mode, and predictive debugging. All masters reference this. Do not duplicate.
- `FADOS_QUICK_START_5MIN.md` — 121 lines — One copy-paste command per situation. Zero reading required.
- `PROMPT_EVALUATION_HARNESS.md` — 183 lines — 20-task test suite with 5-dimension scoring rubric. Run before shipping prompt updates.
- `ENVIRONMENT_SPECIFIC_EDITIONS.md` — 128 lines — Adaptation guide for ChatGPT vs Devin/Windsurf vs Claude Code.
- `19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md` — 164 lines — Data classification, redaction, regulated-industry rules, incident response.

### 13 Masters
- `01_FOUNDER_LEADERSHIP_OS_MASTER.md` — 221 lines
- `02_PRODUCT_DESIGN_UIUX_MASTER.md` — 370 lines
- `03_PRODUCT_DEV_ARCHITECTURE_MASTER.md` — 354 lines
- `04_SALES_POSITIONING_MASTER.md` — 320 lines
- `05_FINANCIAL_OPS_MASTER.md` — 303 lines
- `06_LEGAL_COMPLIANCE_MASTER.md` — 205 lines
- `07_SPECIALIST_PERSONAS_MASTER.md` — 285 lines
- `08_CODE_VALIDATION_MASTER.md` — 576 lines
- `09_OPERATIONAL_STRATEGY_MASTER.md` — 292 lines
- `10_PROJECT_HANDOVER_MASTER.md` — 336 lines
- `11_EMAIL_COMMUNICATION_MASTER.md` — 248 lines
- `12_CREDIBILITY_AUDIT_MASTER.md` — 222 lines
- `13_REFERENCE_UTILITIES_MASTER.md` — 282 lines

### Protocols & Guides
- `14_MCP_LIVE_DATA_WIRING_GUIDE.md` — 58 lines
- `15_FADOS_50_OS_COMPLETE.md` — 299 lines — **Complete persona library** with quick-activation stubs for all 50 OS personas.
- `16_VALIDATION_GATE_HANDOFF_PROTOCOL.md` — 83 lines
- `17_DEEP_SECURITY_DEBUG_PLAYBOOK.md` — 64 lines
- `18_CONTEXT_MEMORY_THREAD_SCANNING_PROTOCOL.md` — 155 lines (canonical; now referenced via Core Contract)
- `DEVIN_WINDSURF_USAGE_GUIDE.md` — 60 lines
- `DUPLICATE_AND_OVERLAP_REPORT.md` — 37 lines
- `PROMPT_UPGRADE_CHANGELOG.md` — 78 lines
- `QUICK_ACCESS_INDEX.md` — 48 lines
- `SOURCE_PROMPT_MAPPING_MATRIX.md` — 193 lines
- `V3_THREAD_AWARE_IMPLEMENTATION_REPORT.md` — 27 lines

---

## V4 Upgrade Summary

### Fixed: Catastrophic Duplication (P0)
- Extracted all duplicated protocol blocks from 13+ files into `00_FADOS_CORE_CONTRACT.md`.
- Masters now reference the contract instead of copy-pasting 60-line blocks.
- Maintenance burden reduced from 15 files per change to 1 file.

### Fixed: Missing Persona Stubs (P1)
- `15_FADOS_50_OS_COMPLETE.md` now contains actual quick-activation stubs for all 50 personas, not just a registry table.
- Every stub includes: authority, inputs, boundaries, protocol, deliverable, and handoff target.

### Fixed: No Onboarding (P2)
- Added `FADOS_QUICK_START_5MIN.md` with one copy-paste command per situation.
- New users can be productive in 5 minutes without reading 300+ line masters.

### Fixed: No Quality Assurance (P1)
- Added `PROMPT_EVALUATION_HARNESS.md` with 20 representative tasks and a 5-dimension scoring rubric.
- Run monthly or after every prompt edit to catch regressions.

### Fixed: Universal Prompt Problem (P2)
- Added `ENVIRONMENT_SPECIFIC_EDITIONS.md` with adaptation rules for ChatGPT (strip repo/MCP), Devin/Windsurf (full power), and Claude Code (bash-replace MCP).

### Fixed: Security Hygiene (P2)
- Added `19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md` covering data classification, thread redaction, regulated-industry rules, handoff sanitization, and leak incident response.

### Structural
- `00_START_HERE_NAVIGATION.md` simplified. Removed redundant V2/V3 sections. Single clear path forward.
- `MANIFEST.md` updated to reflect v4 file inventory.

---

## Design Principles Maintained

- **Evidence before confidence** — unchanged across all versions.
- **No fake certainty** — safety culture preserved.
- **Handoff packet architecture** — the core differentiator remains.
- **Thread-aware context scanning** — V3 behavior preserved, now centralized in Core Contract.
