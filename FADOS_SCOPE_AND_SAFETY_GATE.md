# FADOS Scope and Safety Gate — Alumni Giving Module

**Date:** 2026-06-14
**Mode:** Discovery Only (Read-Only)
**Branch:** 12th-june
**Council:** @SearchIntelligence + @ReverseEngineeringOS + @SystemArchaeologist + @DatabaseRLS + @SecurityAudit + @QAEngineer + @UIUXAudit + @AccessibilityQA + @ClaimSafety + @DocumentationOS + @EnterpriseProdReadiness

---

## 1. Scope — What Is In Scope

This discovery audit covers the **Alumni Giving module** end-to-end:

- **Frontend surfaces:** All React pages, components, hooks, and API files in `frontend/src/pages/AlumniGiving*`, `frontend/src/components/AlumniGiving/`, `frontend/src/api/alumniGiving.js`, `frontend/src/hooks/useAlumniGiving.js`
- **Backend database:** All Supabase tables, RLS policies, RPCs, functions, and enums related to alumni_giving
- **Legacy system integration:** Bridge RPCs to event payments (`payments.js`, `usePayments.js`) and group campaigns (`campaigns.js`, `useCampaigns.js`, `CampaignDetail.jsx`, `GroupCampaignsTab.jsx`, `EventDetail.js`)
- **E2E tests:** All Playwright tests covering giving flows (`alumni-giving-smoke.spec.ts`, `alumni-giving-role-guards.spec.ts`, `alumni-giving-lifecycle.spec.ts`)
- **Security posture:** RLS policies, RPC admin guards, auth boundaries, data exposure risks, cascade delete risks
- **Accessibility:** WCAG compliance, ARIA attributes, keyboard navigation, screen reader support
- **UX quality:** Form validation, error states, loading states, empty states, mobile responsiveness
- **Testability:** `data-testid` coverage, test fixture gaps
- **Documentation truth:** 20 existing docs in `docs/alumni-giving/` for contradictions with code

---

## 2. Scope — What Is Out of Scope

- Other modules (Directory, Events standalone, Job Portal, Mentorship, Groups standalone, Content, Admin Dashboard core)
- Auth system internals (login, registration, password reset, approval workflow)
- Payment gateway integration (Stripe/Razorpay/PayU — not implemented)
- Tax receipt / 80G / FCRA automation (not implemented)
- Marketing website or landing pages
- Mobile app (if any)
- CI/CD pipeline configuration
- Infrastructure beyond Supabase + Vercel
- Third-party analytics (PostHog, Sentry) configuration

---

## 3. Hard Exclusions (Do Not Touch)

- Secrets, credentials, API keys, JWT tokens
- Production environment values
- Raw user PII in database dumps
- Client-sensitive data
- Alumni Standalone folders (per FADOS rules)
- FADOS prompt source files themselves

---

## 4. Environment Status

| Check | Status |
|-------|--------|
| Working directory | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |
| Current branch | `12th-june` |
| Dirty files | `frontend/tests/e2e/alumni-giving-smoke.spec.ts`, `frontend/tests/e2e/alumni-giving-lifecycle.spec.ts`, `frontend/tests/e2e/alumni-giving-role-guards.spec.ts`, `supabase/migrations/20260614_alumni_giving_admin_queue_rpc_security_patch.sql` |
| Build status | Last known: PASS (`npm run build` exit 0) |
| Local dev server | Not running (tests connect to staging) |
| Supabase local | Not running (Docker unavailable) |
| MCP access | Supabase MCP server available for remote queries |
| Commit permission | YES (user authorized prior commits) |
| Push permission | NOT REQUESTED |
| Deploy permission | NOT REQUESTED |

---

## 5. Safety Verdict

```
SAFE_TO_DISCOVER
```

Rationale:
- This is a read-only discovery exercise
- No file edits, DB changes, or deployments will occur
- All subagents were instructed as read-only
- Prior work on this module has established context
- No secrets will be exposed in outputs

---

## 6. Gate Before Fix Mode

Before transitioning to Fix Mode, the following must be explicitly approved:

1. **P1 security fixes** identified in this discovery (`inventory_legacy_alumni_giving_data()` missing admin guard)
2. **P1 data integrity fixes** (nullable `verified_by`/`verified_at` for confirmed contributions)
3. **P2 audit trail fixes** (nullable `reviewed_by`/`reviewed_at` for reviewed items)
4. **P2 cascade delete review** (audit events lost on profile deletion)
5. **P2 accessibility fixes** (missing ARIA, data-testid, inline validation)
6. **Scope of fixes** — whether to fix only P1/P2 or include P3 (mobile responsiveness, constants extraction)

---

## 7. Persona Evidence Summary

| Persona | Key Finding Count | Highest Severity |
|---------|------------------|------------------|
| DatabaseRLS + SecurityAudit | 15 findings | P1 (missing admin guard on inventory RPC) |
| Frontend UI/UX + AccessibilityQA | 25+ findings | P2 (critical accessibility gaps, no data-testid) |
| QAEngineer + SystemArchaeologist | 20+ findings | P1 (no unit/integration tests; 1 unused function) |
| ClaimSafety + DocumentationOS | 10+ findings | P2 (docs contradictions, screenshot references missing) |
| EnterpriseProdReadiness | 8 findings | P2 (no rate limiting on contribution submission, no high-value alerts) |

---

*Gate tag: [STAGE-SAFE]*
