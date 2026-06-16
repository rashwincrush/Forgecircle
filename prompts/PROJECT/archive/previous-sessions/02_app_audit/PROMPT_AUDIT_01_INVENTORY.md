# PROMPT_AUDIT_01_INVENTORY.md

**Audit Date:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** b6f2eb4  

---

## SUMMARY

The master audit prompt referenced a "prompt library" of ~169 files. After exhaustive filesystem search, **the vast majority of referenced files do not exist in this repository**. What exists are:
- **1** file explicitly named as a prompt library (`docs/TESTING_IMPLEMENTATION_PROMPTS.md`)
- **12** persona workflow files (`.devin/workflows/*.md`, duplicated identically in `.windsurf/workflows/*.md`)
- **1** system orchestration file (`AGENTS.md`)
- **~250+** audit reports, documentation, and project artifacts (not prompts)

---

## INVENTORY TABLE

### Explicitly Referenced Prompt Files (from master prompt list)

| File Path (as referenced) | Exists? | Actual Location | Type | Status | Purpose | Relevant? | Key Instructions / Finding |
|---|---|---|---|---|---|---|---|
| `PROMPT_LIBRARY_COMPLETE_INDEX.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `MASTER_AUDIT_PROMPT_FOR_WINDSURF.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `ALUMNI_360_DEGREE_TESTING_AUDIT.md` | **NO** | `docs/COMPREHENSIVE_360_TESTING_AUDIT.md` exists instead | Audit doc | ACTIVE | Testing audit framework | YES | E2E testing strategy, coverage targets, test matrix |
| `E2E_TESTING_COMPLETE_GUIDE.md` | **NO** | `docs/testing/E2E_TESTING_GUIDE.md` exists instead | Guide | ACTIVE | E2E test authoring | YES | Playwright patterns, fixtures, seeding |
| `1_PRODUCT_RULEBOOK.md` | **NO** | `PRODUCT_RULEBOOK_COMPLETE.md` exists instead | Rulebook | ACTIVE | Product rules & constraints | YES | Feature boundaries, constraints, role definitions |
| `2_FEATURE_SPEC_TEMPLATE.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `3_AUDIT_FRAMEWORK.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `4_HOW_TO_USE_FRAMEWORK.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `CONSOLIDATED_MASTER_PROMPTS/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `Devin-Prompts/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `Devin-Prompts/personas/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `Devin-Prompts/AGENTS.md` | **NO** | `AGENTS.md` exists at root | Orchestration | ACTIVE | FADOS system rules | YES | 12-persona system, safety rules, workflow gates |
| `Devin-Prompts/MCP_AGENT_SKILLS_REGISTRY.md` | **NO** | N/A | N/A | MISSING | N/A | N/A | File not found anywhere in repo |
| `From Windsurf/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `03_PROJECT_ASSETS/FORGECIRCLE/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `03_PROJECT_ASSETS/AMET/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |
| `_ARCHIVE/project_reports/*` | **PARTIAL** | `archive/AUDIT/` exists, `Done till 11am backend supabase audit/` exists | Archive | LEGACY | Historical audit artifacts | NO | Old remediation reports; superseded by P3/P4 |
| `_ARCHIVE/validation_duplicates/*` | **NO** | N/A | N/A | MISSING | N/A | N/A | Directory not found anywhere in repo |

### Files That Do Exist and Function as Prompts/Instructions

| File Path | Type | Status | Purpose | Relevant? | Key Instructions Extracted |
|---|---|---|---|---|---|
| `AGENTS.md` | System Orchestration | ACTIVE | FADOS delivery OS | YES | 12 persona system, validation gates, safety rules, handoff protocol |
| `.devin/workflows/01-FOUNDER-OS.md` | Persona Prompt | ACTIVE | Founder/CEO persona | YES | Business validation, scope control, go/no-go decisions |
| `.devin/workflows/02-PRODUCT-MANAGER-OS.md` | Persona Prompt | ACTIVE | PM persona | YES | Requirements, user stories, acceptance criteria |
| `.devin/workflows/03-CTO-ARCHITECT-OS.md` | Persona Prompt | ACTIVE | CTO persona | YES | System design, API contracts, data flow |
| `.devin/workflows/04-DATABASE-RLS-EXPERT-OS.md` | Persona Prompt | ACTIVE | Database persona | YES | Schema design, RLS policies, migrations |
| `.devin/workflows/05-BACKEND-ENGINEER-OS.md` | Persona Prompt | ACTIVE | Backend persona | YES | API implementation, business logic |
| `.devin/workflows/06-FRONTEND-ENGINEER-OS.md` | Persona Prompt | ACTIVE | Frontend persona | YES | UI implementation, state management |
| `.devin/workflows/07-UI-UX-DESIGNER-OS.md` | Persona Prompt | ACTIVE | Designer persona | YES | Flows, wireframes, component specs |
| `.devin/workflows/08-QA-TEST-ENGINEER-OS.md` | Persona Prompt | ACTIVE | QA persona | YES | Validation, testing, quality gates |
| `.devin/workflows/09-SECURITY-AUDITOR-OS.md` | Persona Prompt | ACTIVE | Security persona | YES | Threat modeling, compliance, security review |
| `.devin/workflows/10-DEVOPS-ENGINEER-OS.md` | Persona Prompt | ACTIVE | DevOps persona | YES | Deployment, CI/CD, monitoring |
| `.devin/workflows/11-SALES-GTM-OS.md` | Persona Prompt | ACTIVE | Sales persona | YES | Feature positioning, customer value |
| `.devin/workflows/12-DOCUMENTATION-OS.md` | Persona Prompt | ACTIVE | Docs persona | YES | User docs, guides, runbooks |
| `docs/TESTING_IMPLEMENTATION_PROMPTS.md` | Prompt Library | ACTIVE | E2E testing prompts | YES | 18 step-by-step prompts for E2E test implementation |
| `PRODUCT_RULEBOOK_COMPLETE.md` | Rulebook | ACTIVE | Product constraints | YES | Feature boundaries, role definitions, data rules |
| `docs/COMPREHENSIVE_360_TESTING_AUDIT.md` | Audit Guide | ACTIVE | Testing strategy | YES | Test taxonomy, coverage requirements, frameworks |
| `docs/E2E_WORKFLOW_AUDITING_FRAMEWORK.md` | Framework | ACTIVE | E2E workflow audit | YES | Route-to-DB field mapping, mismatch detection |

### Duplicate Detection

| File Set | Count | Status |
|---|---|---|
| `.devin/workflows/*.md` vs `.windsurf/workflows/*.md` | 12 files | **EXACT DUPLICATES** — `.windsurf` copies are redundant |

### Other Markdown Files (Project Artifacts, Not Prompts)

| Category | Count | Examples |
|---|---|---|
| Audit/Remediation Reports | ~80 | `AUDIT_00` through `AUDIT_08`, `P3_*`, `P4_*`, `REMEDIATION_*`, `FORGECIRCLE_*` |
| ADRs | 2 | `ADR_001_MESSAGING_ARCHITECTURE.md`, `ADR_002_NAVIGATION_CONTRACTS.md` |
| Skills/References | ~50 | `.agents/skills/supabase*/references/*.md` |
| Docs/Activity Logs | ~15 | `docs/Activity/*.md`, `docs/FEATURES_STATUS.md`, etc. |
| Legal/Contract | ~10 | `legal/*.md` |

---

## EXTRACTION STATUS

| File Type | Total Found | Parsed Successfully | Extraction Failed |
|---|---|---|---|
| `.md` | 270 | 270 | 0 |
| `.txt` | ~10 | ~10 | 0 |
| `.docx` | 0 | 0 | 0 |
| `.pdf` | 0 | 0 | 0 |

**Note:** No DOCX or PDF files were found anywhere in the repository.
