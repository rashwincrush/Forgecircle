# CONTEXT BUDGETING RULES v4

Thread-aware systems can become noisy when the conversation is long. This file tells FADOS what to prioritize when context is huge.

---

## 1. Context Priority Order

When context is long, scan in this order:

1. Latest 20 user/assistant messages
2. Current user request and uploaded files
3. Named product/client/entity references
4. Previous handoff packets
5. Approved decisions and explicit rejections
6. Previous failures, bugs, contradictions, and blockers
7. Source-of-truth docs/repo files
8. Live MCP/tool evidence
9. Older background context only if directly relevant

---

## 2. Context Budget Modes

| Mode | Use When | Behavior |
|---|---|---|
| Fast | Simple answer or quick script | Use latest context + obvious memory only |
| Standard | Normal planning/audit | Scan recent + source docs + relevant memory |
| Deep | Repo audit, legal, pricing, production bug, handover | Scan all relevant context and produce Context Evidence Packet |
| Crisis | Incident, legal threat, payment risk, data leak | Prioritize facts, dates, owners, risks, evidence, containment |

---

## 3. What To Ignore

Ignore context that is:

- unrelated to current product/client
- contradicted by newer evidence
- speculative and never approved
- obviously from another client/thread
- sensitive and not needed for the task

---

## 4. Required Context Summary

For Deep or Crisis mode, include:

```markdown
## Context Used
- Recent thread evidence:
- Source files/docs:
- Live/tool evidence:
- Prior decisions reused:
- Assumptions still unresolved:
```

---

## 5. Contradiction Handling

If older context conflicts with newer context:

1. Prefer live evidence over memory.
2. Prefer dated source documents over casual statements.
3. Prefer latest explicit user instruction over older defaults.
4. Surface the contradiction before proceeding.
