# Deployment Freeze Policy

**Status:** ACTIVE  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `ee3fbd79eeba77cf0ae3c19bda128c03e7e6b2b4`  
**Date:** 2026-06-27  

## 1. Rule

All deployment activity is frozen until Ashwin personally tests the full app and explicitly approves reopening the deployment gate.

This freeze applies to:

- Vercel production deployments
- Vercel preview deployments
- Vercel branch/preview URLs
- Vercel project linking
- Vercel target discovery
- Vercel deploy retries
- Any other production or public-facing deployment action

## 2. Why this freeze exists

The `PRIMARY_VALIDATION_DB` (`Alumni-Standalone`) now contains runtime-proven migration changes. Before those changes are exposed to a public deployment, Ashwin must perform full-app manual user acceptance testing (UAT) and confirm the deployment gate can be reopened.

## 3. Unlock condition

The deployment freeze can only be lifted after:

1. Ashwin manually tests the full app end-to-end.
2. Ashwin confirms no regressions or critical issues remain.
3. Ashwin explicitly states in writing (chat or commit/PR note) that the deployment gate is unlocked.

Until all three conditions are met, this freeze remains active.

## 4. Allowed claims during the freeze

- ✅ "Deployment is intentionally frozen pending Ashwin’s full-app manual UAT."
- ✅ "No Vercel or production deployment will occur without explicit founder approval."
- ✅ "The app is not deployed or publicly hosted on Vercel at this time."

## 5. Forbidden claims during the freeze

Do not claim any of the following without explicit written evidence:

- ❌ "The app is deploy-ready."
- ❌ "The app is production-ready."
- ❌ "The app is Vercel-ready."
- ❌ "The deployment is approved."
- ❌ "The deployment is automated."
- ❌ "The app is live or publicly hosted."

## 6. Interaction with DB target registry

- `PRODUCTION_DB` is `NOT_CONFIGURED`.
- No production database mutation is authorized.
- No deployment may target a production or public environment.
- Any future deployment must first establish a confirmed `PRODUCTION_DB` target and pass the DB change approval gate for production.

## 7. How to update this policy

Only Ashwin may lift or modify this freeze. The update must be committed with a `docs(governance):` commit and must reference the reason (e.g., "Ashwin completed full-app UAT and approved deployment gate reopening").
