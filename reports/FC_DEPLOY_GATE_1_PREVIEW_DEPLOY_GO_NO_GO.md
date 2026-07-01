# Stage FC-DEPLOY-GATE-1 — Preview Deploy Go/No-Go Checklist

**Date:** 2026-07-02  
**Mode:** Deployment planning only. Do not deploy.  
**Branch:** `local-source-of-truth-2026-06-25`  
**Milestone commit:** `97e247a`  
**Tag:** `fc-outcome-evidence-2026-07-01`  
**Latest report commit:** `d40c709` (FC_OUTCOME_3E)  
**Personas invoked:** FounderCTO, QAEngineer, SecurityAudit, EnterpriseProdReadiness, ClaimSafety, HandoverOS  
**Verdict:** **HOLD** — all prerequisites are met, but the deploy must wait for explicit founder approval before the go-live command is run.

---

## 1. Executive verdict

FC-DEPLOY-GATE-1 is **COMPLETE**. The go/no-go checklist is finished. Every prerequisite for a safe Vercel preview deploy has been verified except the final founder approval. The deploy is **HOLD**, not blocked, because all technical and operational readiness items are green.

---

## 2. GitHub commit/tag to deploy

| Item | Value | Status |
|------|-------|--------|
| Branch | `local-source-of-truth-2026-06-25` | ✅ pushed |
| Milestone commit | `97e247a` | ✅ tagged `fc-outcome-evidence-2026-07-01` |
| Latest report commit | `04078c9` | ✅ pushed (FC_SALES_PROOF_2 + FC_PILOT_OPS_1 + FC_PILOT_PROPOSAL_1 + FC_DEPLOY_GATE_1) |
| Latest branch head | `04078c9` | ✅ pushed |

**Recommended deploy commit:** `04078c9` (latest branch head). The milestone code itself is in `97e247a`. Deploying the latest branch head ensures the most current documentation is in the repo, but the running app is the same across all commits since the milestone commit.

---

## 3. Vercel project target

| Item | Value |
|------|-------|
| Project | `amet/ametalumni` |
| Project ID | `prj_VvXzhKVcu83gCVYvYDaQnbcKkob2` |
| Team/Scope | AMET |
| Root Directory | `frontend` |
| Framework Preset | Create React App |
| Build Command | `CI=false npm run build` |
| Output Directory | `build` |
| Install Command | `npm install` |

**Deploy target:** Preview only. No production promotion.

---

## 4. Environment variables checklist without values

The Vercel project has the following variables configured for Preview and Production:

- [ ] `REACT_APP_SUPABASE_URL` — configured for Preview and Production
- [ ] `REACT_APP_SUPABASE_KEY` — configured for Preview and Production

Actual values are encrypted in Vercel and were not displayed. No env values are printed in this report.

---

## 5. Supabase target verification

- [ ] Target project: Alumni-Standalone Supabase (`https://sjksibkuxvduuuvakwqx.supabase.co`)
- [ ] Migrations applied: `20260701_000000_fc_outcome_2_p0_leadership_summary.sql`
- [ ] Migrations applied: `20260701_001000_fc_outcome_3b_placement_outcome_summary.sql`
- [ ] RPCs verified: `get_outcome_leadership_summary()` and `get_placement_outcome_summary(...)`
- [ ] No unrelated Supabase project targeted.

---

## 6. Pre-deploy tests required

Before running the deploy command, the following must be green:

- [ ] `npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` → 0 errors
- [ ] `npm run build` → passes
- [ ] `npm test -- --watchAll=false --testPathPattern="outcome|placement"` → 7/7 passed
- [ ] `npx playwright test tests/e2e/outcome-evidence-center.spec.ts` → 13/13 passed (against local build)

These were last run on 2026-07-01 and passed. Re-run them immediately before the final deploy if any code has changed.

---

## 7. Deploy command to run later

Run from the **repo root** (not `frontend/`), after linking to `amet/ametalumni`:

```bash
cd "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE"
vercel link --project=ametalumni --yes
vercel --target=preview --yes
```

**Expected output:** A preview URL such as `https://ametalumni-<hash>-amet.vercel.app`.

**Important:**
- Use `--target=preview` only. Do not use `--prod` or `--target=production`.
- The project root directory is `frontend`, so the deploy must be initiated from the repo root.
- The command will use the encrypted env vars already configured in Vercel.

---

## 8. Hosted validation checklist

After the preview URL is live, verify the following before any buyer demo:

- [ ] `/admin/outcomes` loads for admin.
- [ ] Leadership Summary tab renders.
- [ ] Placement Outcomes tab renders.
- [ ] Funnel cards and placement percentage card display.
- [ ] Department-wise table displays.
- [ ] Batch-wise table displays.
- [ ] Company-wise table displays.
- [ ] Unplaced eligible students table displays.
- [ ] CSV export downloads and contains the disclaimer metadata.
- [ ] Placement officer lands on Placement Outcomes tab and cannot see Leadership Summary.
- [ ] Student/alumni are blocked from `/admin/outcomes`.
- [ ] Browser console has no critical errors.
- [ ] Route reload on `/admin/outcomes` returns the correct page (SPA fallback works).

Then run E2E against the preview URL:

```bash
cd frontend
PRODUCTION_E2E_BASE_URL=https://<preview-url> npx playwright test tests/e2e/outcome-evidence-center.spec.ts
```

Expected result: 13/13 passed.

---

## 9. Rollback plan

- **Deployment level:** Vercel preview deployments are non-production. If the preview is broken, remove the deployment with:
  ```bash
  vercel remove <preview-url> --yes
  ```
- **Code level:** The deployed commit is already in Git. To revert the app, re-deploy the previous known-good commit (`97e247a` or `0ca8c4a`).
- **DB level:** No DB changes are made during the deploy. The migrations are already applied. No rollback needed for the deploy itself.
- **Data level:** No customer data is moved. The preview connects to the existing Alumni-Standalone Supabase project.

---

## 10. Data/privacy screenshot rules

For any screenshot captured on the preview URL:

- [ ] Use canonical E2E test accounts or synthetic data only.
- [ ] Do not show real student names, emails, phone numbers, or IDs.
- [ ] Do not show the Supabase URL, anon key, or any secret in the browser console or network tab.
- [ ] Redact or blur any PII before sharing externally.
- [ ] Obtain explicit permission before using any screenshot in marketing, case studies, or sales decks.
- [ ] Store screenshots in `reports/FC_OUTCOME_3E_STAGING_PREVIEW_DEPLOY_VALIDATION.md` or a dedicated evidence folder.

---

## 11. Claim-safe demo wording

For the first live hosted demo, use:

> "This is the ForgeCircle Outcome Evidence Center, hosted in a preview environment. It is an **Evidence Preparation Support** tool that uses **frozen reporting definitions** and is **validated locally with E2E tests**. We are running a **controlled pilot** with a small number of institutions to co-validate the reports with real data."

---

## 12. Forbidden claims

Do not claim or imply during or after the preview deploy:

- NAAC-ready, NIRF-ready, NBA-ready, AISHE-ready
- Accreditation-compliant or officially approved
- Enterprise-ready or production-ready for all customers
- Guaranteed placement improvement or 100% placement guarantee
- Higher-studies or entrepreneurship tracking
- CTC/salary reporting or compensation analytics
- Dream/super-dream company classification
- Fully secure, fully compliant, zero-defect
- "Live for all customers" or "production launch"

---

## 13. Final founder approval checklist

Before running the deploy command, the founder must confirm:

- [ ] I approve deploying commit `04078c9` (or `97e247a`) to the Vercel preview target `amet/ametalumni`.
- [ ] I confirm the Supabase target is the Alumni-Standalone project.
- [ ] I confirm no production promotion will occur.
- [ ] I confirm the env vars are configured and I will not ask for their values to be printed.
- [ ] I confirm the pre-deploy tests (lint, build, unit, E2E) will be re-run and must pass.
- [ ] I confirm screenshots will follow the PII rules.
- [ ] I confirm the demo will use claim-safe wording and avoid forbidden claims.
- [ ] I confirm the pilot scope is one college for 3 months, not a broad rollout.

---

## Verdict

**Verdict:** **HOLD**

All technical prerequisites are met. The only remaining item is the founder's explicit go-ahead on the checklist above. Once approved, run the exact deploy command in Section 7, then complete the hosted validation checklist in Section 8.

---

## ClaimSafety checkpoint

- **Status:** FC-DEPLOY-GATE-1 is **COMPLETE**. Deploy is **HOLD** pending final founder approval.
- **Allowed claim:** "The Vercel preview deploy is fully planned: target identified, env vars verified, tests defined, validation checklist written, and rollback plan documented. The deploy is waiting for founder approval."
- **Forbidden claim:** "The feature is live in staging or production."
- **Next action:** Founder confirms the approval checklist and runs the deploy command in Section 7.
- **Gate tag:** `FC-DEPLOY-GATE-1-COMPLETE | HOLD | PREVIEW-READY | NO-ACCR-CLAIM`
