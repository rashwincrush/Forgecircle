# Coder Prompt Builder Template — ForgeCircle Loop

This template converts a Notion Work Order into the paste-ready prompt for the GLM-5.2 High IDE (via Hammerspoon ⌘⌥P).

---

## Template (n8n fills in the variables)

```
## Work Order: {{WORK_ORDER_ID}}
## Project: ForgeCircle (PROJ-FORGECIRCLE)
## Type: {{WO_TYPE}}
## Tier: {{TIER}}

## Task

{{INSTRUCTIONS}}

## ForgeCircle Context

- Repo: /Users/ashwin/Desktop/AI Projects/ForgeCircle
- Stack: pnpm monorepo (apps/web = Vite+React, apps/landing = Next.js 16)
- Backend: Supabase (PostgreSQL + RLS + Auth)
- Git origin: https://github.com/forgeashtechnologies-wq/Forgecircle.git

## Rules (Non-Negotiable)

1. Use FADOS V4 Discovery Mode before Fix Mode for any code/debug/security work
2. Make small reversible changes only
3. Do NOT touch secrets, credentials, raw PII, JWT tokens, API keys, or production env values
4. Do NOT modify the Penpot template (File ID: 62c64f36-5474-816c-8008-4966822ac04c)
5. Run available lint/build/tests after edits:
   - pnpm install
   - cd apps/web && pnpm lint
   - cd apps/web && pnpm build
   - cd apps/web && npx playwright test tests/e2e/messaging/
6. Produce rollback notes for any non-trivial change
7. Do NOT push to remote — commit locally on the scoped branch only
8. Do NOT claim anything is complete, secure, or production-ready without evidence

## Branch

Create or continue on: agent/PROJ-FORGECIRCLE/{{WORK_ORDER_ID}}-{{SLUG}}

## Acceptance Criteria

{{ACCEPTANCE_CRITERIA}}

## After Completing

1. Commit your changes to the scoped branch
2. Run: git log --oneline -5 (show recent commits)
3. Run: git diff HEAD~1 --stat (show changed files summary)
4. List every claim you make and tag it: PROVEN / ASSUMED / UNTESTED
5. For PROVEN claims, cite the exact command output or test result
```

---

## How n8n Fills the Variables

| Variable | Source | Example |
|---|---|---|
| `{{WORK_ORDER_ID}}` | Notion Work Order page ID / title | `WO-2026-001` |
| `{{WO_TYPE}}` | Notion Work Order type field | `Refactor / cleanup` |
| `{{TIER}}` | persona-tier-config.md mapping | `T0` |
| `{{INSTRUCTIONS}}` | Notion Work Order Instructions field | `Refactor the messaging module to reduce coupling...` |
| `{{SLUG}}` | Auto-generated from WO title | `refactor-messaging-coupling` |
| `{{ACCEPTANCE_CRITERIA}}` | Notion Work Order acceptance criteria field | `1. No circular imports 2. All tests pass 3. No new lint errors` |

---

## Example Filled Prompt

```
## Work Order: WO-2026-001
## Project: ForgeCircle (PROJ-FORGECIRCLE)
## Type: Refactor / cleanup
## Tier: T0

## Task

Refactor the messaging module in apps/web/src/features/messaging/ to reduce coupling
between the conversation list component and the message detail component. Extract
shared types to a separate types.ts file.

## ForgeCircle Context

- Repo: /Users/ashwin/Desktop/AI Projects/ForgeCircle
- Stack: pnpm monorepo (apps/web = Vite+React, apps/landing = Next.js 16)
...

## Branch

Create or continue on: agent/PROJ-FORGECIRCLE/WO-2026-001-refactor-messaging-coupling

## Acceptance Criteria

1. No circular imports between conversation list and message detail
2. Shared types extracted to types.ts
3. All existing Playwright E2E tests pass
4. No new lint errors
5. No breaking changes to the messaging API

## After Completing

1. Commit your changes to the scoped branch
2. Run: git log --oneline -5
3. Run: git diff HEAD~1 --stat
4. List every claim and tag: PROVEN / ASSUMED / UNTESTED
5. For PROVEN, cite exact command output
```

---

## Safety Header (Always Prepended)

The following safety header is prepended to every coder prompt, sourced from the existing `automation/claude-devin-control/PROMPT_BANK.md`:

```
SAFETY HEADER:
- This is a ForgeCircle Work Order execution.
- Stay within the ForgeCircle repo only.
- Do NOT query, modify, or call MCP tools for other projects.
- Do NOT push to remote.
- Do NOT modify the Penpot template.
- Do NOT touch production Supabase.
- Make small reversible changes only.
- Run lint/build/tests after edits.
- Produce evidence for every claim.
```
