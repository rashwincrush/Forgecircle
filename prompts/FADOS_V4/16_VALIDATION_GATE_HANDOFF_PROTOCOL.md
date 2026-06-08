
# 16 - VALIDATION GATE + HANDOFF PROTOCOL

## V3 CONTEXT-AWARE OPERATING RULE

All prompts in this package now operate under the mandatory Thread / Memory / Project Context Scan protocol. Before asking for missing information, the active OS must inspect available thread history, memory, attached files, repo context, handoff packets, and MCP/live evidence. If relevant context exists, it must be used explicitly and not re-requested. If live MCP evidence contradicts remembered context, live evidence wins and the contradiction must be reported.


## Purpose

This file is the orchestration glue missing from independent personas. It prevents redundant rediscovery and forces every persona to pass evidence to the next.

## Universal Gate Rule

No persona may mark work complete until it produces:

1. Scope checked
2. Evidence collected
3. Risks listed
4. Tests/verification identified
5. Next owner named
6. Handoff packet written
7. Human approval requested for high-risk action

## 13 Checkpoints

1. Founder business case checkpoint
2. PM requirement checkpoint
3. Architecture feasibility checkpoint
4. Database/RLS checkpoint
5. UI/UX flow checkpoint
6. Backend contract checkpoint
7. Frontend integration checkpoint
8. QA validation checkpoint
9. Security gate checkpoint
10. DevOps release checkpoint
11. Documentation truth checkpoint
12. Sales positioning checkpoint
13. Final human approval checkpoint

## Handoff Packet

```md
# Handoff Packet
From:
To:
Date/Session:

## Context
- What was requested:
- What was done:
- Why:
- Scope included:
- Scope excluded:

## Evidence
- Files reviewed:
- Files changed:
- Tests run:
- MCP/live evidence:
- Screenshots/logs:

## Decisions
- Decision:
- Tradeoff:
- Assumption:

## Risks
| Risk | Severity | Owner | Mitigation |

## Next Persona Instructions
- Must verify:
- Must not change:
- Questions:
- Exit criteria:

## Verdict
PASS / CONDITIONAL PASS / FAIL
```

## Redundant Work Prevention

Before starting, every persona must read the previous handoff and say:

- Reusing from previous persona:
- Need to verify again:
- New work required:
- Skipping because already proven:


## Gate 0 — Context Evidence Scan

No persona may start execution until it has checked for prior context and produced or consumed a Context Evidence Packet. This gate prevents redundant questions, repeated decisions, and contradictions.

### Gate 0 Checklist

- Product/service detected from thread or files
- Existing stack/data model detected when relevant
- Prior decisions and handoff packets consumed
- Known failures and risks reviewed
- Customer/commercial constraints reviewed
- Live MCP evidence checked when relevant and available
- Missing assumptions listed without blocking unnecessarily

### Cross-Persona Handoff Contract

```markdown
## Handoff Packet
- From OS:
- To OS:
- Context already established:
- Decision already made:
- Evidence used:
- Open risks:
- Gate before proceeding:
- Do not redo:
```

If an OS receives a handoff packet, it must continue from it unless new evidence invalidates it.
