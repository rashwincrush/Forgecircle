# PERSONA ACTIVATION LIMITS v4

The 50-OS library is powerful, but over-activating personas creates noise. This file keeps FADOS sharp.

---

## 1. Default Rule

Use the smallest persona set that can solve the task.

| Task Type | Recommended Persona Count |
|---|---:|
| Simple email, quick answer, small rewrite | 1 |
| Pricing, sales, feature spec, UX audit | 1-2 |
| Repo audit, product architecture, client handover | 2-4 |
| Production incident, legal threat, launch decision | 4-6 |
| Major council / board-level decision | 5-7 max |

Do not activate more than 7 personas unless the user explicitly asks.

---

## 2. When To Use Council Mode

Use council mode only when:

- cash, legal, reputation, security, or production risk is high
- two or more domains conflict
- go/no-go decision is needed
- handoff between teams/personas matters
- the output will guide irreversible work

---

## 3. Persona Selection Examples

| Situation | Use |
|---|---|
| 500 error on upload | `@DebugDeep + @DatabaseRLS + @IncidentCommander` |
| Website pricing for Chennai shop | `@WebsiteSales + @PricingArchitect` |
| Client angry about delay | `@CrisisManager + @CrisisComms + @LegalContract` |
| Ship new feature? | `@ProductManager + @SaaSArchitect + @QAEngineer + @SecurityAudit` |
| Cold email | `@ColdEmail` only |

---

## 4. Anti-Noise Rule

If a persona repeats what another persona already said, remove it from the council and continue with the strongest owner.

---

## 5. Final Owner Rule

Every council output must end with one owner:

```markdown
## Final Owner
- OS/persona responsible:
- Next action:
- Exit criteria:
```
