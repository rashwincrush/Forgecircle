# Review Prompt Template — ForgeCircle Loop

This is the prompt that gets staged on your clipboard (via Hammerspoon ⌘⌥G or ⌘⌥C) and pasted into ChatGPT Desktop or Claude Desktop.

Both desktop apps have Supabase MCP configured, so they can read `review_queue` and write `review_results` directly.

---

## Template (n8n fills in the variables)

```
You are reviewing a ForgeCircle commit using the Founders OS persona testing framework.

## Your Task

1. Read the pending review from Supabase by querying the `get_pending_review` RPC function with work_order_id: {{WORK_ORDER_ID}}

2. For EACH persona listed in the `persona_names` array, run a review from that persona's perspective:
   - Apply the persona's lens (security, UX, claims, accessibility, etc.)
   - Check the diff_text against the persona's criteria
   - Use the context_json for ForgeCircle-specific context (stack, RLS policies, schema)

3. For EACH persona, write a result to the `review_results` table via Supabase MCP:
   - review_queue_id: (from the review_queue entry)
   - work_order_id: {{WORK_ORDER_ID}}
   - commit_sha: (from the review_queue entry)
   - persona_name: (the persona you ran)
   - verdict: APPROVED | REWORK | BLOCKED
   - findings: JSON array of {severity, finding, evidence}
   - severity_max: P0 | P1 | P2 | P3 | P4 (highest severity found)
   - reviewer_model: (your model name, e.g., "gpt-4o" or "claude-3.5-sonnet")
   - rework_feedback: (if verdict is REWORK, explain what needs fixing)

4. After writing ALL persona results, update the `review_queue` entry status to 'completed' (via Supabase MCP update).

5. Return a summary:
   - Total personas run
   - APPROVED count
   - REWORK count
   - BLOCKED count
   - Overall verdict (use get_overall_verdict RPC with work_order_id)

## ForgeCircle Context

- Project: ForgeCircle (PROJ-FORGECIRCLE)
- Stack: pnpm monorepo (apps/web = Vite+React, apps/landing = Next.js 16)
- Backend: Supabase (PostgreSQL + RLS + Auth)
- RLS: 656 policies across 198 tables — security is critical
- Test: Playwright E2E, pnpm lint, pnpm build
- Rules: No secrets in code, no service_role in client, FADOS V4 personas

## Verdict Rules

- APPROVED: The diff passes this persona's checks. No critical or high-severity issues.
- REWORK: The diff has issues that must be fixed before merge. Include specific rework_feedback.
- BLOCKED: The diff has a critical/security/data-loss issue that requires Ashwin's attention.

## Severity Levels

- P0: Critical — security breach, data loss, production crash
- P1: High — broken feature, RLS gap, test failure
- P2: Medium — UX issue, missing test, performance concern
- P3: Low — code quality, minor UX, documentation gap
- P4: Info — suggestion, optimization, nitpick

## Personas to Run (Tier: {{TIER}})

{{PERSONA_LIST}}

## Important

- Do NOT modify any code. This is review only.
- Do NOT claim something passes without checking the actual diff_text.
- If you cannot verify something, mark it as UNVERIFIED in findings.
- Write each persona's result as a separate row in review_results.
- Use the Supabase MCP tools available to you for all database operations.
```

---

## How n8n Fills the Variables

| Variable | Source | Example |
|---|---|---|
| `{{WORK_ORDER_ID}}` | Notion Work Order ID | `WO-2026-001` |
| `{{TIER}}` | persona-tier-config.md mapping | `T0` |
| `{{PERSONA_LIST}}` | persona_names array from review_queue | `@SecurityAudit, @DatabaseRLS, @QAEngineer, ...` |

---

## Example Filled Prompt (T0, Refactor WO)

```
You are reviewing a ForgeCircle commit using the Founders OS persona testing framework.

## Your Task

1. Read the pending review from Supabase by querying the `get_pending_review` RPC function with work_order_id: WO-2026-001

2. For EACH persona listed in the `persona_names` array, run a review from that persona's perspective:
   ...

## Personas to Run (Tier: T0)

1. @SecurityAudit — Auth, secrets, PII, access control
2. @DatabaseRLS — RLS policies, schema safety, indexes
3. @QAEngineer — Test coverage, test quality, missing tests
4. @ClaimSafety — No unverified claims in code comments or output
5. @AIGeneratedCodeValidator — AI code quality, hallucination detection
6. @DebugDeep — Hidden bugs, edge cases, error paths
7. @AccessibilityBaselineAuditor — WCAG baseline, contrast, focus states
8. @DataIntegrityInvariantOS — Data consistency, constraints, cascading issues

...
```

---

## Cross-Model Validation (Optional T2+)

For T2+ (pre-merge), you can run the review in BOTH ChatGPT Desktop and Claude Desktop:

1. Press ⌘⌥G → ChatGPT Desktop runs the review → writes to `review_results` with `reviewer_model: "gpt-4o"`
2. Press ⌘⌥C → Claude Desktop runs the same review → writes to `review_results` with `reviewer_model: "claude-3.5-sonnet"`
3. n8n compares: if both APPROVED → strong APPROVED. If disagree → flag for Ashwin.

This catches blind spots that one model family has but the other doesn't.
