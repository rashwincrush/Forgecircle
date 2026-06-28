# Stage 4F-C2-A — n8n Shared Runtime Boundary Audit Report

**Gate tag:** `STAGE-4F-C2-A-N8N-SHARED-RUNTIME-BOUNDARY-AUDIT`

**Audit date:** 2026-06-28 11:17:35 UTC

**Auditor:** Devin / Marketing Automation Lab — LeadOps

**Scope:** Read-only audit of the local n8n runtime at `http://localhost:5678` to identify LeadOps workflows, detect cross-project sharing, and verify no mutation risk.

---

## 1. Executive Summary / Final Verdict

**Final verdict: WARN**

The audit completed read-only. n8n is reachable at `http://localhost:5678`. The runtime contains **85 workflows**, of which **82 are LeadOps-related**, **3 are non-LeadOps** (Founder Daily Briefing / Airtable project), and **0 active workflows**. All LeadOps target workflows (`VYqMNaxB0DflC4g0`, `QVruX9hUjc00QNXp`) were located, confirmed inactive, and not mutated.

**Why WARN, not PASS:** The same n8n instance is shared by at least two distinct projects (Marketing Automation Lab / LeadOps and Founder Daily Briefing / Airtable). Additionally, the credential used by the LeadOps Supabase workflow is a generic `Bearer Auth account` rather than a clearly named `Leadops Supabase Service Role` credential, creating ambiguity and cross-project credential-selection risk.

---

## 2. n8n Runtime Summary

| Item | Value |
|---|---|
| Runtime URL | `http://localhost:5678` |
| Reachability | `/health` returns HTTP 200 |
| n8n version | Not exposed via public `/rest/settings` endpoint during this audit |
| Total workflows | 85 |
| Active workflows | 0 |
| Inactive workflows | 85 |
| Workflows with MCP access | 84 (1 LeadOps workflow unavailable in MCP) |
| Tags used | None (all workflows have empty tags) |

---

## 3. Workflow Inventory Summary

| Classification | Count | Notes |
|---|---|---|
| LeadOps-related | 82 | Includes all Stage 1–4 test/debug workflows plus helper workflows |
| Non-LeadOps (Founder Daily Briefing / Airtable) | 3 | `Test Telegram Bot`, `Daily Founder Briefing`, `Setup Founder Airtable Schema v4` |
| Unknown / unclassifiable | 0 | All workflows classified by name and node inspection |

---

## 4. LeadOps Target Workflows (Detailed)

### 4.1 `VYqMNaxB0DflC4g0` — Stage 4C Founder Approval Gate Test

| Field | Value |
|---|---|
| ID | `VYqMNaxB0DflC4g0` |
| Name | Stage 4C Founder Approval Gate Test |
| Active | NO |
| Created | 2026-06-27T19:22:32.338Z |
| Updated | 2026-06-27T19:27:13.758Z |
| Tags | - |
| Node types | manualTrigger, googleSheets, code, if, merge |
| Supabase target | None (uses Google Sheets) |
| Status | Unchanged, inactive, LeadOps-owned |

### 4.2 `QVruX9hUjc00QNXp` — Stage 4F-C Supabase Credential Test

| Field | Value |
|---|---|
| ID | `QVruX9hUjc00QNXp` |
| Name | Stage 4F-C Supabase Credential Test |
| Active | NO |
| Created | 2026-06-28T10:17:38.125Z |
| Updated | 2026-06-28T10:17:38.125Z |
| Tags | - |
| Node types | manualTrigger, httpRequest (Supabase), code |
| Supabase URL | `https://jmzoadcvxvettpdcfttg.supabase.co/rest/v1/leads?lead_id=eq.LEAD-0035&test_mode=eq.true&select=*` |
| Credential type bound | `httpBearerAuth` (generic Bearer Auth) |
| Credential actually bound | Yes — workflow references `$credentials.httpBearerAuth.token` |
| Matching credential | `Bearer Auth account` (the only `httpBearerAuth` credential in the runtime) |
| `updatedAt` changed after manual UI action | **NO** — `updatedAt` remains identical to `createdAt` |

**Important:** The workflow points to the correct LeadOps Supabase project (`jmzoadcvxvettpdcfttg`), but it does not use a dedicated credential named `Leadops Supabase Service Role`. It uses the generic `Bearer Auth account` credential.

---

## 5. Non-LeadOps Workflows (Another Project on Same Runtime)

| ID | Name | Active | Node types | Notes |
|---|---|---|---|---|
| `usiLnGEx7OSFqSJt` | Test Telegram Bot | NO | manualTrigger, telegram | Utility for the other project |
| `ElJ6SBrflICgaU8w` | Daily Founder Briefing | NO | scheduleTrigger, airtable, code, agent, lmChatGroq, telegram | Scheduled briefing project |
| `V42PjDuVCMm9y4IZ` | Setup Founder Airtable Schema v4 | NO | manualTrigger, httpRequest (Airtable), airtable, code | Airtable schema setup for the other project |

These workflows are **not** part of Marketing Automation Lab / LeadOps. They share the same local n8n runtime and use the same `Telegram account` and `Airtable Personal Access Token account` credentials, increasing the risk of selecting the wrong credential when editing workflows.

---

## 6. Credential Inventory (Names and Types Only)

| Credential ID | Name | Type | Notes |
|---|---|---|---|
| `5SuZLRPJPFUHdmQ0` | Bearer Auth account | `httpBearerAuth` | Generic; used by LeadOps Supabase workflow |
| `KjVo8u9YZpe67NR3` | Telegram account | `telegramApi` | Shared with Daily Founder Briefing |
| `PNkkynD04O5swuUZ` | IMAP account | `imap` | LeadOps reply tracking |
| `RF4038yLnpnd7SbZ` | Groq account | `groqApi` | Daily Founder Briefing AI |
| `oj1m3M68cSe05oqI` | Google Sheets account | `googleSheetsOAuth2Api` | LeadOps + other project (if used) |
| `ucLtaRcBfPx7A2WR` | SMTP account | `smtp` | LeadOps email sends |
| `wTAaHOGqQ65XLsFB` | Google Gemini(PaLM) Api account | `googlePalmApi` | Not observed in sampled workflows |
| `x16fuu83advoZMv2` | Airtable Personal Access Token account | `airtableTokenApi` | Daily Founder Briefing |

**Key findings:**

- **No credential named `Leadops Supabase Service Role` exists.**
- The only `httpBearerAuth` credential is the generic `Bearer Auth account`.
- The LeadOps Supabase workflow (`QVruX9hUjc00QNXp`) is bound to the `httpBearerAuth` credential type, which resolves to `Bearer Auth account` in this runtime.

---

## 7. Shared-Runtime Risk Assessment

| Risk | Severity | Evidence | Mitigation recommendation |
|---|---|---|---|
| Multiple projects on same n8n instance | Medium | 3 non-LeadOps workflows identified (Daily Founder Briefing, Airtable schema, Telegram bot) | Use separate n8n projects/folders or dedicated local instances; tag workflows by project |
| Wrong workflow edited | Medium | No tags; workflow names are project-specific but not enforced | Apply mandatory tags (e.g., `leadops`, `founder-briefing`) and project folders |
| Wrong credential selected | Medium | Generic `Bearer Auth account` name; shared Telegram/Airtable credentials | Rename credentials to include project prefix (e.g., `Leadops Supabase Service Role`, `Leadops SMTP`) |
| Shared credential confusion | Medium | `Telegram account` and `Airtable` credentials used by both projects | Scope credentials to specific projects; avoid global credentials |
| Accidental execution of another project workflow | Low | All workflows inactive; no auto-executed triggers in LeadOps sample | Keep workflows inactive; use manual triggers only for tests; review before execution |
| Credential secret exposure | Low | No secrets were printed or exported in this audit | Continue read-only audit practice; never log credential values |

**Recommended labeling/tagging convention:**

- Tag all LeadOps workflows: `leadops`, `stage-X`, `test-only`.
- Tag all Founder Daily Briefing workflows: `founder-briefing`, `daily-automation`.
- Rename `Bearer Auth account` to `Leadops Supabase Service Role` (or create a new dedicated credential) and update `QVruX9hUjc00QNXp` to use it explicitly.
- Use n8n projects/folders to separate workflows by project.

---

## 8. No-Mutation Confirmation

This audit was **read-only**. The following actions were **not** performed:

- No workflow was created, updated, deleted, executed, or exported.
- No credential was created, updated, deleted, or queried for secret values.
- No Supabase project was mutated or queried beyond the workflow URL visible in the node definition.
- No email, calendar event, proposal, payment, or tenant action was taken.
- No git push or deployment was performed.

---

## 9. Recommended Next Action

Before proceeding with Stage 4F-C2 runtime validation:

1. **Create a dedicated LeadOps Supabase credential** named `Leadops Supabase Service Role`.
2. **Open workflow `QVruX9hUjc00QNXp` in the n8n UI**, select the HTTP Request node, and explicitly bind the new credential.
3. **Save the workflow** and verify that `updatedAt` changes.
4. **Re-run the Stage 4F-C2 credential-bound execution test** (manual, safe, test-mode only).
5. **Apply project tags** to all LeadOps workflows and the three non-LeadOps workflows to prevent future cross-project confusion.

---

## 10. Full Workflow Inventory

| ID | Name | Active | Created (UTC) | Updated (UTC) | Tags | Classification | Node type summary |
|---|---|---|---|---|---|---|---|
| `usiLnGEx7OSFqSJt` | Test Telegram Bot | NO | 2026-06-28T11:00:41.518Z | 2026-06-28T11:00:41.518Z | - | NON-LEADOPS (Founder Daily Briefing / Airtable) | manualTrigger, telegram |
| `ElJ6SBrflICgaU8w` | Daily Founder Briefing | NO | 2026-06-28T10:57:33.471Z | 2026-06-28T10:57:33.471Z | - | NON-LEADOPS (Founder Daily Briefing / Airtable) | scheduleTrigger, airtable, code, agent, lmChatGroq, telegram |
| `V42PjDuVCMm9y4IZ` | Setup Founder Airtable Schema v4 | NO | 2026-06-28T10:14:07.560Z | 2026-06-28T10:17:57.518Z | - | NON-LEADOPS (Founder Daily Briefing / Airtable) | manualTrigger, httpRequest (Airtable), airtable, code |
| `QVruX9hUjc00QNXp` | Stage 4F-C Supabase Credential Test | NO | 2026-06-28T10:17:38.125Z | 2026-06-28T10:17:38.125Z | - | LEADOPS-RELATED | manualTrigger, httpRequest (Supabase), code |
| `VYqMNaxB0DflC4g0` | Stage 4C Founder Approval Gate Test | NO | 2026-06-27T19:22:32.338Z | 2026-06-27T19:27:13.758Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `MIBp61UAvEHKC645` | Stage 4B v5 Verify Sheet State | NO | 2026-06-27T16:53:10.362Z | 2026-06-27T16:53:10.362Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `CI52gdv6xas9jN5B` | Stage 4B v5 Reset Lead 0035 | NO | 2026-06-27T16:50:52.493Z | 2026-06-27T16:50:52.493Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `trGCHP71orcMmZWa` | Stage 4B v5 Demo Review Task Test | NO | 2026-06-27T16:49:47.806Z | 2026-06-27T16:49:47.806Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `IUmh2Esyu4R2cXLr` | Stage 4B v4 Create Test Data | NO | 2026-06-27T16:48:49.296Z | 2026-06-27T16:48:49.296Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `3o1m0OKTEGyUH4uc` | Stage 4B v4 Demo Review Task Test | NO | 2026-06-27T16:48:13.048Z | 2026-06-27T16:48:13.048Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `6e9kxZZSWIBKevPX` | Stage 4B v3 Demo Review Task Test | NO | 2026-06-27T16:46:53.336Z | 2026-06-27T16:46:53.336Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `niKZPNETEhddcmkp` | Stage 4B v3 Create Test Data | NO | 2026-06-27T16:45:56.645Z | 2026-06-27T16:45:56.645Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `oZpgC0LFiVskwuMX` | Stage 4B Reset Lead 0033 | NO | 2026-06-27T16:44:39.677Z | 2026-06-27T16:44:39.677Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `26ewIfyCj4PUShMq` | Stage 4B v2 Demo Review Task Test | NO | 2026-06-27T16:44:20.798Z | 2026-06-27T16:44:20.798Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `2afSQ2oW6p6p4yqg` | Stage 4B Demo Review Task Test | NO | 2026-06-27T16:42:31.889Z | 2026-06-27T16:42:31.889Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, if, merge |
| `uEmigQ3EKS93c1ne` | Stage 4B v2 Create Reply Activity | NO | 2026-06-27T16:41:04.632Z | 2026-06-27T16:41:04.632Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `LQ2LXQAl2Nv4uQKl` | Stage 4B Create Reply Activity | NO | 2026-06-27T16:40:40.530Z | 2026-06-27T16:40:40.530Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `QCToFjVBlv99rICL` | Stage 4B Create Test Lead | NO | 2026-06-27T16:40:17.311Z | 2026-06-27T16:40:17.311Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `k0lGeDjJ1DXClsMZ` | Stage 3H Verify State | NO | 2026-06-27T16:20:19.438Z | 2026-06-27T16:20:19.438Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `yQZEcYoQHvMhic7l` | Stage 3H Fixed v4 End-to-End Follow-up Verification | NO | 2026-06-27T16:16:29.361Z | 2026-06-27T16:19:24.958Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `dxhP7xdlkqy2SYKJ` | Stage 3H v5 Create Test Lead | NO | 2026-06-27T16:17:55.052Z | 2026-06-27T16:17:55.052Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `oeGt2X6kLnkg8Qpj` | Stage 3H v4 Create Test Lead | NO | 2026-06-27T16:16:44.320Z | 2026-06-27T16:16:44.320Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `blVKRCICQg7OJ3ir` | Stage 3H Fixed v3 End-to-End Follow-up Verification | NO | 2026-06-27T16:14:25.893Z | 2026-06-27T16:14:25.893Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `Z19eg0KqLvpcKezJ` | Stage 3H Create Test Lead | NO | 2026-06-27T16:12:47.109Z | 2026-06-27T16:12:47.109Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `iuVddWOlDlQT0MHV` | Stage 3G Verify State | NO | 2026-06-27T16:00:53.223Z | 2026-06-27T16:00:53.223Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `xVwqsqeJFBYZRocN` | Stage 3G Manual State Update for LEAD-0029 | NO | 2026-06-27T16:00:14.633Z | 2026-06-27T16:00:14.633Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `HAucvTpStRDWGKAL` | Stage 3G v3 Hardened Follow-up Test Send | NO | 2026-06-27T15:59:28.237Z | 2026-06-27T15:59:53.985Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `blvgDc0qO1ryLN46` | Stage 3G v2 Hardened Follow-up Test Send | NO | 2026-06-27T15:53:51.264Z | 2026-06-27T15:58:02.306Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `AgpVGnAAfocpUp9x` | Stage 3G v6 Create Test Lead | NO | 2026-06-27T15:57:48.139Z | 2026-06-27T15:57:48.139Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `DzT1MchoGNZFXZLd` | Stage 3G v5 Create Test Lead | NO | 2026-06-27T15:55:20.427Z | 2026-06-27T15:55:20.427Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `FxYaAZLcGd7bbBzq` | Stage 3G v4 Create Test Lead | NO | 2026-06-27T15:54:04.188Z | 2026-06-27T15:54:04.188Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `5IcohAKe9xUSWqGz` | Stage 3G Hardened Follow-up Test Send | NO | 2026-06-27T15:50:07.136Z | 2026-06-27T15:52:34.187Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `WBD6zShnY5VkcRrS` | Stage 3G v3 Create Test Lead | NO | 2026-06-27T15:52:24.252Z | 2026-06-27T15:52:24.252Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `BQs8VX0gDuDydA4m` | Stage 3G v2 Create Test Lead | NO | 2026-06-27T15:51:29.495Z | 2026-06-27T15:51:29.495Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `ots9rWWdvriqnnHt` | Stage 3G Create Test Lead | NO | 2026-06-27T15:48:40.587Z | 2026-06-27T15:48:40.587Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `jFYnRMJAayFatkcp` | Stage 3F Hardened Follow-up Preview v5 | NO | 2026-06-27T15:39:33.727Z | 2026-06-27T15:41:14.019Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `qauOGOdgCuRfntSI` | Stage 3F Verify Activities | NO | 2026-06-27T15:38:44.695Z | 2026-06-27T15:38:44.695Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `n2uZyJ6kXOOsSluF` | Stage 3F Hardened Follow-up Preview v4 | NO | 2026-06-27T15:37:42.323Z | 2026-06-27T15:37:42.323Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `Jvd0AJrRISqNeCQQ` | Stage 3F Hardened Follow-up Preview v3 | NO | 2026-06-27T15:36:23.351Z | 2026-06-27T15:36:54.653Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `JpDgWHMHjFWCgyTm` | Stage 3F Hardened Follow-up Preview v2 | NO | 2026-06-27T15:34:26.913Z | 2026-06-27T15:34:26.913Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `LoVboN3Vez16yrQk` | Stage 3F Hardened Follow-up Preview | NO | 2026-06-27T15:32:15.041Z | 2026-06-27T15:33:06.169Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `NO7ZoHk7Z9SAAWdC` | Stage 3F Create Test Lead | NO | 2026-06-27T15:30:35.173Z | 2026-06-27T15:30:35.173Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `ImUdSGkRcSvjLA0Z` | Stage 3E Verify Activities | NO | 2026-06-27T15:26:53.821Z | 2026-06-27T15:26:53.821Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `JJzZnQfTVKZc7aHz` | Stage 3E Guard Validation v2 | NO | 2026-06-27T15:25:57.097Z | 2026-06-27T15:26:20.185Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `Gh5uAXj8fFYb3Vr7` | Stage 3E Guard Validation | NO | 2026-06-27T15:23:55.181Z | 2026-06-27T15:25:02.143Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `YzQoOotPJu6rk0YE` | Stage 3E Create Test Fixtures | NO | 2026-06-27T15:22:53.711Z | 2026-06-27T15:22:53.711Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `ZmLfTPmxe7hzLgdi` | Stage 3D Update Campaigns Schema | NO | 2026-06-27T15:17:16.342Z | 2026-06-27T15:17:16.342Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `x3myIKKFTLWsOWuP` | Read Dashboard | NO | 2026-06-27T15:10:52.799Z | 2026-06-27T15:10:52.799Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `sB64QaBMblPUpxx1` | Stage 3C Follow-up Test Send v3 | NO | 2026-06-27T15:07:11.554Z | 2026-06-27T15:10:03.606Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `nEv477nX4FTpdXyQ` | Stage 3C Append Preview Activity | NO | 2026-06-27T15:09:45.760Z | 2026-06-27T15:09:45.760Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `5zV3DUGEEaOZINDh` | Read Stage 3C Activities | NO | 2026-06-27T15:08:55.419Z | 2026-06-27T15:08:55.419Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `YnxDtsfDNZCaO54M` | Read LEAD-0013 | NO | 2026-06-27T15:08:13.402Z | 2026-06-27T15:08:13.402Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `G19ct2NEbz4xwIc4` | Stage 3C Follow-up Test Send v2 | NO | 2026-06-27T15:04:40.926Z | 2026-06-27T15:05:08.617Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `zXEoccpFPd0FWZiB` | Stage 3C Follow-up Test Send | NO | 2026-06-27T15:01:49.757Z | 2026-06-27T15:02:43.476Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `0gF2yTOtueokPkUk` | Stage 3C Create Test Lead | NO | 2026-06-27T14:59:11.083Z | 2026-06-27T14:59:11.083Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `nNoHZ5MYrO9Gm7Gk` | Read Templates and Campaigns | NO | 2026-06-27T14:58:00.748Z | 2026-06-27T14:58:00.748Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `0VNuljnHOS4bSj27` | Read LEAD-0012 Tasks | NO | 2026-06-27T14:30:05.077Z | 2026-06-27T14:30:05.077Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `TdYIBDoNl31D0f1g` | Stage 3A Reply Tracking Test v5 | NO | 2026-06-27T14:11:46.485Z | 2026-06-27T14:29:36.855Z | - | LEADOPS-RELATED | emailReadImap, code, googleSheets, merge |
| `vmDfulQeuR1HdMRP` | Read Dashboard Only | NO | 2026-06-27T14:29:06.804Z | 2026-06-27T14:29:06.804Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `MYytMfotKVAglYsQ` | Inspect IMAP Fields | NO | 2026-06-27T14:10:45.221Z | 2026-06-27T14:10:45.221Z | - | LEADOPS-RELATED | emailReadImap, code (no trigger) |
| `Eue1NqxsCFFsFd5c` | Stage 3A Reply Tracking Test v4 | NO | 2026-06-27T14:04:35.441Z | 2026-06-27T14:04:35.441Z | - | LEADOPS-RELATED | emailReadImap, code, googleSheets, merge |
| `bW1wS6P6qkfR4mkp` | Stage 3A Verify Data | NO | 2026-06-27T14:02:24.281Z | 2026-06-27T14:02:24.281Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `iEWc5w6fmT1ycIQ7` | Stage 3A Reply Tracking Test v3 | NO | 2026-06-27T13:55:27.763Z | 2026-06-27T13:55:27.763Z | - | LEADOPS-RELATED | emailReadImap, code, googleSheets, merge |
| `QntsqiC2y5a2VgTg` | Debug Read LEAD-0012 | NO | 2026-06-27T13:53:48.851Z | 2026-06-27T13:53:48.851Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `MS3gNsyd76CttD9L` | Stage 3A Reply Tracking Test v2 | NO | 2026-06-27T13:48:13.539Z | 2026-06-27T13:52:18.294Z | - | LEADOPS-RELATED | emailReadImap, code, googleSheets, merge |
| `dWh8T94MqV47uWgU` | Stage 3A Reply Tracking Test | NO | 2026-06-27T13:46:35.987Z | 2026-06-27T13:46:35.987Z | - | LEADOPS-RELATED | emailReadImap, code, googleSheets, merge |
| `QruzsTr2gdiOsAvP` | Append Retry Send Lock | NO | 2026-06-27T13:18:30.098Z | 2026-06-27T13:18:30.098Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `fvfjLesQwOZVl2oD` | Update LEAD-0012 Status | NO | 2026-06-27T13:16:03.469Z | 2026-06-27T13:16:03.469Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `KJsYUIHsMX54xDas` | Stage 2B Retry Complete Logging | NO | 2026-06-27T13:15:16.678Z | 2026-06-27T13:15:44.352Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `MotHK5hQdnuwD0t6` | Stage 2B-Retry Single-Send Validation v5 | NO | 2026-06-27T13:13:50.446Z | 2026-06-27T13:13:50.446Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `vmtYxibbKa5kOtIU` | Stage 2B-Retry Single-Send Validation v4 | NO | 2026-06-27T13:11:28.378Z | 2026-06-27T13:12:21.072Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `x8nxRkkT94J7JAGT` | Stage 2B-Retry Single-Send Validation v3 | NO | 2026-06-27T13:06:22.322Z | 2026-06-27T13:10:17.220Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `2nPxm7zgfepLCRFp` | Delete Stale Lock Row | NO | 2026-06-27T13:09:09.912Z | 2026-06-27T13:09:09.912Z | - | LEADOPS-RELATED | manualTrigger, googleSheets |
| `gdBcnEKaCa4BM39Z` | Check Activities Retry Rows | NO | 2026-06-27T13:07:25.407Z | 2026-06-27T13:08:08.460Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `LrxRcknnc4g8XiVg` | Stage 2B-Retry Single-Send Validation v2 | NO | 2026-06-27T13:02:45.683Z | 2026-06-27T13:04:50.588Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `EkgptvSc8Rj0k1nx` | Stage 2B-Retry Single-Send Validation | NO | 2026-06-27T13:00:06.297Z | 2026-06-27T13:00:06.297Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `veoBn2acOqQGOMgn` | Create send_locks Sheet | NO | 2026-06-27T12:56:26.381Z | 2026-06-27T12:56:26.381Z | - | LEADOPS-RELATED | manualTrigger, googleSheets |
| `UOaK8T1fFIJuhkEO` | Create send_locks Tab | NO | 2026-06-27T12:55:47.261Z | 2026-06-27T12:55:47.261Z | - | LEADOPS-RELATED | manualTrigger, googleSheets |
| `wRwMfQSdQ8k8N7c6` | Add LEAD-0012 Helper | NO | 2026-06-27T12:55:13.308Z | 2026-06-27T12:55:13.308Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code (inferred) |
| `fIeS1Tv32cbZAoCW` | Stage 2B First Outreach Test Send | NO | 2026-06-27T12:23:26.275Z | 2026-06-27T12:40:52.238Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `e2F6bESkEWA0WJEy` | Stage 2A First Outreach Preview | NO | 2026-06-27T11:13:20.474Z | 2026-06-27T11:13:20.474Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code, merge, emailSend |
| `1b8E93rwbgyDhbOd` | Dashboard Fix Timestamps | NO | 2026-06-27T11:02:21.253Z | 2026-06-27T11:02:58.978Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `Ux3oP4dOosuk8q5Z` | Dashboard Read Verify | NO | 2026-06-27T11:02:41.574Z | 2026-06-27T11:02:41.574Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `I1DNRkALmwZ35wy4` | Dashboard Create and Verify | NO | 2026-06-27T10:57:53.514Z | 2026-06-27T11:00:56.335Z | - | LEADOPS-RELATED | manualTrigger, googleSheets, code |
| `YFBv3qecN6AgeCW9` | Lead Import - Stage 1B | NO | 2026-06-27T09:45:14.417Z | 2026-06-27T10:10:17.300Z | - | LEADOPS (MCP access disabled) | MCP access disabled; inferred manualTrigger + googleSheets + code |

---

## 11. Claim Safety Checkpoint

- **Status:** `WARN`
- **Allowed claim:** "Stage 4F-C2-A completed a read-only n8n shared runtime boundary audit and identified the LeadOps workflows without mutating n8n, Supabase, or credentials."
- **Forbidden claim:** Do not claim Stage 4F-C2 runtime validation passed; do not claim the Supabase credential binding is fixed; do not claim production readiness.
- **Next action:** Create a dedicated `Leadops Supabase Service Role` credential, explicitly bind it to workflow `QVruX9hUjc00QNXp`, save the workflow, and verify `updatedAt` changes.
- **Gate tag:** `STAGE-4F-C2-A-N8N-SHARED-RUNTIME-BOUNDARY-AUDIT`
