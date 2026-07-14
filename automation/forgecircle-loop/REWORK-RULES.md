# Rework Rules — ForgeCircle Loop

The auto-rework cycle prevents infinite loops while enforcing quality.

---

## The 2-Cycle Auto-Rework Limit

| Cycle | What happens | Who acts |
|---|---|---|
| Cycle 0 | Initial coding → commit → review | GLM-5.2 High codes, ChatGPT/Claude reviews |
| Cycle 1 | If REWORK: feedback sent back → re-code → re-review | GLM-5.2 High re-codes with feedback |
| Cycle 2 | If REWORK again: feedback sent back → re-code → re-review | GLM-5.2 High re-codes with feedback |
| Cycle 3 | If REWORK a 3rd time: **BLOCKED** → escalate to Ashwin | n8n sets status = BLOCKED, notifies Ashwin |

**Rule: Maximum 2 rework cycles. On the 3rd REWORK verdict, escalate.**

---

## Verdict Handling

| Verdict | Action | n8n behavior |
|---|---|---|
| APPROVED | All personas passed | Set Notion status = READY_FOR_CODEX, write quality score |
| REWORK (cycle ≤ 2) | At least 1 persona found fixable issues | Stage new coding prompt with rework_feedback, increment rework_cycle in persona_test_runs |
| REWORK (cycle = 3) | Still failing after 2 retries | Set Notion status = BLOCKED, create Notion Blocker entry, notify Ashwin via Hammerspoon |
| BLOCKED | Critical/security/data-loss issue | Set Notion status = BLOCKED immediately, create Blocker, notify Ashwin |
| PENDING | Review not yet complete | n8n keeps polling review_results (timeout: 30 min) |

---

## Timeout Rules

| Stage | Timeout | Action on timeout |
|---|---|---|
| Waiting for Ashwin to paste coding prompt (⌘⌥P) | No timeout | Waits indefinitely (Ashwin controls pace) |
| Waiting for GLM-5.2 High to code + commit | 60 min | Notify Ashwin: "Coding taking longer than expected" |
| Waiting for Ashwin to paste review prompt (⌘⌥G/⌘⌥C) | No timeout | Waits indefinitely |
| Waiting for ChatGPT/Claude to complete review | 30 min | Mark review as TIMEOUT, notify Ashwin |
| Waiting for n8n to poll review_results | 5 min poll interval | Continues polling until verdict or timeout |

---

## Rework Feedback Format

When a persona returns REWORK, the `rework_feedback` field in `review_results` must contain:

```
## Rework Required by @PersonaName

### Issue
[What is wrong]

### Fix
[What specifically needs to change]

### Files
[Which files need editing]

### Verification
[How to verify the fix is correct]
```

n8n collects all REWORK feedback from all personas, merges it into the next coding prompt, and stages it on Hammerspoon for ⌘⌥P.

---

## Quality Score Calculation

After all personas complete (APPROVED or after rework cycles), n8n calculates a quality score:

```
quality_score = (pass_count / total_personas) * 100

Example:
  8 personas run, 7 PASS, 1 WARN
  quality_score = (7 / 8) * 100 = 87.5

  8 personas run, 6 PASS, 1 WARN, 1 FAIL
  quality_score = (6 / 8) * 100 = 75.0
```

| Score range | Meaning |
|---|---|
| 90-100 | Excellent — ready for merge |
| 75-89 | Good — minor issues, safe to merge |
| 50-74 | Concerning — review WARN findings before merge |
| 0-49 | Failing — do not merge, rework or block |

Quality score is written to `persona_test_runs.quality_score` and to the Notion Devin Run field.

---

## Escalation to Ashwin

When a Work Order is BLOCKED (either by verdict or rework limit), n8n:

1. Sets Notion Work Order status = BLOCKED
2. Creates a Notion Blockers & Next Steps entry with:
   - Blocker description
   - Persona that found the issue
   - Severity (P0/P1)
   - Rework cycle count
   - Link to the review_results
3. Sends a Hammerspoon notification: "WO-XXX BLOCKED — check Notion Blockers"
4. Stops the loop for this Work Order until Ashwin intervenes

Ashwin can:
- Manually fix the issue and set status back to READY_FOR_DEVIN
- Adjust the Work Order instructions and restart
- Override the block (set status = READY_FOR_CODEX with a note)
