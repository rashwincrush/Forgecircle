# Post-Apply UI Validation Commands

**Run these only after Ashwin confirms the migration was applied to `Schoolsphere`.**

## Commands

```bash
cd /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend && npx playwright test tests/e2e/placement-lifecycle-closure.spec.ts --reporter=line
```

```bash
cd /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend && npx playwright test tests/e2e/student-placement-portal.spec.ts --reporter=line
```

```bash
cd /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend && npx playwright test tests/e2e/placement-officer-role-closure.spec.ts --reporter=line
```

## Rules

- UI/browser-facing proof only.
- No direct SQL to prove product behavior.
- No screenshots, videos, or traces.
- No secrets.

## Expected outcomes after migration apply

- `placement-lifecycle-closure.spec.ts`: student sees published drive, applies, officer reviews, offer created.
- `student-placement-portal.spec.ts`: student profile save/load still passes.
- `placement-officer-role-closure.spec.ts`: placement officer routes remain accessible.

## If tests still fail

Capture only the non-secret failure summary and report it.
