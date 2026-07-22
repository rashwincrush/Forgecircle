---
trigger: always_on
---

# Forge OS Library — Always-On Rule (Devin + Windsurf)

Use the Forge OS Library as the only active operating system for this repository.

## Canonical Source

- Personas, councils, playbooks, skills, engines, and layers: Founder OS Supabase DB (schema `founder_operating_system_library_v1` — V1 Library, canonical since 2026-07-22).
- Task routing: invoke `forge-router` or `founders-os-persona-router`.
- The `fos-db.py` connector defaults to V1 schema. Use `--schema public` only for legacy queries.
- Do not use local `prompts/FADOS_V4/` copies or hardcoded persona lists; the canonical copy has been archived.

## Rules

1. **Follow root `AGENTS.md`.**
2. **Use `forge-router` to select the correct persona/council** before major work.
3. **Build a Context Evidence Packet** before asking questions.
4. **Use Discovery Mode before Fix Mode** for code/repo/debug/security work.
5. **Make small reversible edits only.**
6. **Do not touch secrets, credentials, raw PII, JWT tokens, or production env values.**
7. **Run available validation after edits.**
8. **Produce evidence, rollback notes, and a handoff packet.**
9. **Ignore old prompt workflows** unless the user explicitly asks to review them.
10. **LOCKED PENPOT TEMPLATE:** Do not modify the Employer Dashboard Map template in Penpot (File ID: `62c64f36-5474-816c-8008-4966822ac04c`, Page ID: `f64b61a4-508e-8005-8008-4a17144ab354`). This template with the teal/green sidebar design (`#111b2e` sidebar background) is the approved design system foundation. Use it as reference only. Do not create, modify, or delete any elements in this specific Penpot file/page even if requested.
11. **PROJECT SCOPE LOCK:** When a task is given for ForgeCircle, stay strictly within ForgeCircle. Do not query, modify, deploy, or call MCP tools for other projects unless Ashwin explicitly asks. References to other projects are examples only.

## Default Safe First Command

```text
Use forge-router to select an audit council from the Founder OS DB.
Use Forge OS Library Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, API, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

## Evidence Before Confidence

Never claim something is complete, secure, compliant, enterprise-grade, production-ready, or tested without verification.

## Context Scanning

Before responding to any request:
- Scan thread/chat history for prior decisions and constraints
- Do not ask for information already mentioned
- Flag contradictions between new input and thread context
- Apply evidence-before-confidence rule (no fake certainty)
- Separate proven facts from assumptions
