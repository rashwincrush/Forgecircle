---
trigger: always_on
---

# Forge OS Library — Always-On Rule (Devin + Windsurf)

Use the Forge OS Library as the only active operating system for this repository.

## Canonical Source Files

- `prompts/FADOS_V4/00_FADOS_CORE_CONTRACT.md`
- `prompts/FADOS_V4/FADOS_QUICK_START_5MIN.md`
- `prompts/FADOS_V4/15_FADOS_50_OS_COMPLETE.md`
- `prompts/FADOS_V4/08_CODE_VALIDATION_MASTER.md`
- `prompts/FADOS_V4/19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md`

## Rules

1. **Follow root `AGENTS.md`.**
2. **Read the Core Contract** before major work.
3. **Use the correct Forge OS Library persona or council.**
4. **Build a Context Evidence Packet** before asking questions.
5. **Use Discovery Mode before Fix Mode** for code/repo/debug/security work.
6. **Make small reversible edits only.**
7. **Do not touch secrets, credentials, raw PII, JWT tokens, or production env values.**
8. **Run available validation after edits.**
9. **Produce evidence, rollback notes, and a handoff packet.**
10. **Ignore old prompt workflows** unless the user explicitly asks to review them.

## Recommended Routing

| Task Type | Persona/Council |
|-----------|-----------------|
| Bugs/errors/uploads/login/RLS issues | `@DebugDeep + @DatabaseRLS + @SecurityAudit` |
| Production incidents | `@DebugDeep + @IncidentCommander + @CrisisComms` |
| Architecture | `@SaaSArchitect + @DatabaseRLS + @SecurityAudit` |
| Sales/pricing | `@SalesGTM + @PricingArchitect + @ProposalCFO + @ClaimSafety` |
| Handover | `@HandoverOS + @DocumentationOS + @ClaimSafety` |
| Founder decisions | `@FounderCEO + @FounderCFO + @FounderCTO` |

## Council Mode

For high-risk decisions, use multiple personas:

```text
@Council: FounderCEO + SaaSArchitect + SecurityAudit + QAEngineer
Decision: [task]
```

## Default Safe First Command

```text
@DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer:
Use Forge OS Library Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, API, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

## Evidence Before Confidence

Never claim something is complete, secure, compliant, enterprise-grade, production-ready, or tested without verification.

## Usage Help

For human instructions, read:

- `prompts/FADOS_V4/README_FOR_ASHWIN.md`

If Ashwin asks how to use Forge OS Library in Devin or Windsurf, explain using this README and provide a copy-paste command.

Note: Forge OS Library does not require `/` slash workflows. Use `Forge OS Persona:` or `@PersonaName:` in normal chat.

---

## Context Scanning

Before responding to any request:
- Scan thread/chat history for prior decisions and constraints
- Do not ask for information already mentioned
- Flag contradictions between new input and thread context
- Apply evidence-before-confidence rule (no fake certainty)
- Separate proven facts from assumptions
