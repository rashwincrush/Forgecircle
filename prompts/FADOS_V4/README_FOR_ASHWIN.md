# FADOS V4 Usage Guide for Ashwin

**Last Updated:** 2026-06-08
**Version:** FADOS V4 Only
**Status:** Active / Canonical

---

## 1. What FADOS V4 Is

FADOS (Founder-Agent Decision Operating System) V4 is your structured AI operating system. It replaces random prompting with clear, evidence-based workflows.

Think of it as a team of 50 specialist advisors you can call by name. Each advisor has a specific job and will not overstep.

FADOS V4 covers:
- **Leadership & Strategy** — FounderCEO, FounderCFO, FounderCTO, etc.
- **Product & Engineering** — SaaSArchitect, ProductManager, DatabaseRLS
- **Security & Quality** — SecurityAudit, QAEngineer, DebugDeep
- **Sales & GTM** — SalesGTM, PricingArchitect, ProposalCFO
- **Operations** — HandoverOS, DocumentationOS, ClaimSafety

**Core principle:** Evidence before confidence. Never trust unverified claims.

---

## 2. What Is Automatically Active

These files are loaded automatically by both Windsurf and Devin every time you open the repo:

| File | Tool | What it does |
|------|------|--------------|
| `AGENTS.md` (root) | Both | Shared rules, persona list, safety rules |
| `.windsurf/rules/fados-core.md` | Windsurf | Windsurf-specific FADOS activation |
| `.devin/rules/fados-core.md` | Devin | Devin-specific FADOS activation |

**You do not need to manually load anything.** These are always-on rules.

---

## 3. What I Should Read First

If you only read three files, read these:

1. **This README** — Your practical guide (you are reading it now)
2. `prompts/FADOS_V4/00_FADOS_CORE_CONTRACT.md` — The master rulebook all personas follow
3. `prompts/FADOS_V4/FADOS_QUICK_START_5MIN.md` — One-line commands for every situation

For deep technical work, also keep handy:
- `prompts/FADOS_V4/08_CODE_VALIDATION_MASTER.md` — Debugging and code validation
- `prompts/FADOS_V4/15_FADOS_50_OS_COMPLETE.md` — All 50 persona definitions
- `prompts/FADOS_V4/19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md` — Security and privacy

---

## 4. Windsurf Usage

In Windsurf/Cascade, FADOS is active through the always-on rule file (`.windsurf/rules/fados-core.md`).

**How to call a persona:**
Type `@PersonaName:` at the start of your message, or type `FADOS Persona:` followed by the persona names.

**Example:**
```text
@DebugDeep + @DatabaseRLS:
Audit the database RLS policies in this repo.
```

**Or if `@` opens a context menu:**
```text
FADOS Persona: DebugDeep + DatabaseRLS
Audit the database RLS policies in this repo.
```

**Important:** FADOS V4 does not appear in the `/` slash command menu. It is not a workflow or a plugin. It is an always-on system that lives in the rules files. Just type normally.

---

## 5. Devin Usage

In Devin, FADOS is active through the always-on rule file (`.devin/rules/fados-core.md`).

**How to call a persona:**
Type `FADOS Persona:` followed by the persona names, or use `@PersonaName:` if it works in your interface.

**Example:**
```text
FADOS Persona: DebugDeep + DatabaseRLS + SecurityAudit + QAEngineer

Use FADOS V4 Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, APIs, tests, deployment, and P0-P4 risks.
End with a handoff packet for Fix Mode.
```

**Important:** Like in Windsurf, FADOS V4 is not a `/` command. Just type naturally. The rules are already loaded.

---

## 6. Slash Commands vs FADOS Personas

| Feature | `/` Slash Commands | FADOS Personas |
|---------|-------------------|----------------|
| What they are | Built-in IDE commands (e.g., `/explain`, `/fix`) | Custom expert advisors in your rules |
| How to use | Type `/` and pick from menu | Type `@PersonaName:` or `FADOS Persona:` |
| Where they live | IDE itself | Your repo's `prompts/FADOS_V4/` folder |
| Do they conflict? | No. Use `/` for IDE features. Use FADOS for founder/tech/business work. | No. They are separate systems. |

**Bottom line:** `/` is for the editor. FADOS is for your business, code, and strategy.

---

## 7. If @ Opens the Context Menu

In some editors, typing `@` opens a context/file menu instead of triggering a persona.

**Solution:** Use the `FADOS Persona:` prefix instead.

```text
FADOS Persona: FounderCEO + FounderCFO + FounderCTO

Decision: Should we build feature X this quarter?
```

This works in both Windsurf and Devin. The AI still recognizes the persona and loads the correct instructions from `prompts/FADOS_V4/`.

---

## 8. Best First Command for Any Repo

Whenever you open a new or existing repo and want to understand it safely:

```text
FADOS Persona: DebugDeep + DatabaseRLS + SecurityAudit + QAEngineer

Use FADOS V4 Discovery Mode only.
Map repo structure, roles, database/RLS, tests, deployment, and P0-P4 risks.
Do not edit files yet.
```

**Why this is safe:** It tells the AI to look, not touch. You get a full map before any changes happen.

---

## 9. Daily Copy-Paste Commands

### Repo Audit
```text
FADOS Persona: DebugDeep + DatabaseRLS + SecurityAudit + QAEngineer

Use FADOS V4 Discovery Mode only.
Audit this repository without editing files.
Map stack, modules, roles, database, RLS, auth, storage, APIs, tests, deployment, and P0-P4 risks.
Separate proven facts, assumptions, and missing evidence.
End with a handoff packet for Fix Mode.
```

### Bug Debug
```text
FADOS Persona: DebugDeep + DatabaseRLS + SecurityAudit

Use FADOS V4.
Trace this bug:
[describe issue]

Follow:
UI → API → DB/storage → auth/RLS → response handling.

Do not edit files until root cause is proven.
Show evidence before recommending a fix.
```

### Founder Decision
```text
FADOS Persona: FounderCEO + FounderCFO + FounderCTO

Decision:
[describe decision]

Give:
1. Survival check
2. Revenue check
3. Leverage check
4. Optionality check
5. Final recommendation
6. Next persona handoff
```

### Sales/Pricing
```text
FADOS Persona: SalesGTM + PricingArchitect + ProposalCFO + ClaimSafety

Use FADOS V4.
Create positioning, pricing, payment terms, scope guardrails, objections, and safe proposal wording for:
[product/service]
```

### Handover
```text
FADOS Persona: HandoverOS + DocumentationOS + ClaimSafety

Prepare a client-safe handover checklist.
Verify docs, repo, deployment, access, known limitations, support terms, and sign-off wording.
Do not make unverified claims.
```

### Credibility Audit
```text
FADOS Persona: CredibilityAudit + ClaimSafety

Review this document/content:
[paste or attach content]

Flag:
1. Unsafe claims
2. Unverified claims
3. Exaggerated claims
4. Legal/compliance risk
5. Safer replacement wording
```

---

## 10. Discovery Mode vs Fix Mode

| Mode | Purpose | Can it edit files? |
|------|---------|-------------------|
| **Discovery Mode** | Map, audit, trace, diagnose | **No** — Look only |
| **Fix Mode** | Patch, refactor, build | **Yes** — But only after Discovery |

**Always start with Discovery Mode.** This prevents:
- Blind edits that break things
- Missing root causes
- Unverified claims of "fixed"

**How to approve Fix Mode:**
After Discovery, say:
```text
Approved. Switch to Fix Mode.
Use the handoff packet from Discovery.
Make small reversible changes only.
```

---

## 11. Persona Cheat Sheet

| Task | Persona to Use |
|------|----------------|
| Repo audit, first look | `DebugDeep + DatabaseRLS + SecurityAudit + QAEngineer` |
| Bug / error / crash | `DebugDeep + DatabaseRLS + SecurityAudit` |
| Founder strategy decision | `FounderCEO + FounderCFO + FounderCTO` |
| Architecture review | `SaaSArchitect + DatabaseRLS + SecurityAudit` |
| Product roadmap | `ProductManager + FounderCEO` |
| Sales / pitch / positioning | `SalesGTM + PricingArchitect + ProposalCFO + ClaimSafety` |
| Pricing / proposal | `PricingArchitect + ProposalCFO + ClaimSafety` |
| Security / RLS audit | `SecurityAudit + DatabaseRLS` |
| UI/UX review | `UIUXAudit` |
| Handover / delivery | `HandoverOS + DocumentationOS + ClaimSafety` |
| Documentation | `DocumentationOS` |
| Check claims for safety | `CredibilityAudit + ClaimSafety` |
| Email / WhatsApp draft | `EmailComms` or `WhatsAppSales` |
| Crisis / outage | `DebugDeep + IncidentCommander + CrisisComms` |
| Hiring / team | `PeopleHiring` |
| Automation / scripts | `AutomationArchitect` |

---

## 12. Council Mode

When a decision is high-stakes, use multiple personas together.

**How:**
```text
@Council: FounderCEO + SaaSArchitect + SecurityAudit + QAEngineer
Decision: [your decision/question]
```

**Or with `FADOS Persona:` prefix:**
```text
FADOS Persona: FounderCEO + SaaSArchitect + SecurityAudit + QAEngineer

Council Decision: Should we ship this feature now?
```

**Use Council Mode for:**
- Architecture changes affecting multiple systems
- Security-sensitive modifications
- Production deployment decisions
- Pricing or contract changes
- Major feature additions

---

## 13. Safety Rules

These are non-negotiable. Both Windsurf and Devin enforce them automatically:

1. **Evidence before confidence.** AI must prove claims with code, logs, or tests.
2. **No fake certainty.** Never accept "this is secure" or "production-ready" without proof.
3. **Discovery before Fix Mode.** Always audit before editing.
4. **Small reversible changes.** No sweeping refactors during a debug session.
5. **Do not touch secrets.** Never let AI edit `.env`, credentials, tokens, or API keys.
6. **Separate facts from assumptions.** Good output always says what is proven vs guessed.
7. **Client-safe language.** No "100% complete", "guaranteed", or "no vulnerabilities".

**If the AI breaks these rules, remind it:**
```text
Follow 00_FADOS_CORE_CONTRACT.md. Evidence before confidence. No fake certainty.
```

---

## 14. How to Know FADOS Is Working

Signs that FADOS V4 is active:

1. **The AI references personas by name** — e.g., "As @DebugDeep, I will trace..."
2. **It mentions Discovery Mode or Fix Mode** without you spelling it out
3. **It builds a Context Evidence Packet** before answering
4. **It separates facts, assumptions, and recommendations** in its output
5. **It produces a Handoff Packet** at the end of major work
6. **It does not ask for information already in the thread/repo**

If none of these happen, the rules may not be loaded. Try pasting:
```text
Confirm FADOS V4 is active. Which rules files did you load?
```

---

## 15. What Not To Do

### Never
- Ask the AI to read files you have not verified exist
- Let the AI edit files during Discovery Mode
- Accept "it is secure/production-ready" without evidence
- Allow the AI to modify secrets, env files, or credentials
- Skip rollback planning for database or API changes
- Use old prompt workflows from `.windsurfrules/` or `.devin/workflows/` (they are archived)

### Do Not Expect
- FADOS to appear in the `/` menu. It is an always-on rules system, not a plugin.
- Personas to be perfect. They are structured advisors, not oracles.
- The AI to know your live database state unless you provide MCP access or logs.

### Do Not Mix
- FADOS V4 with old persona workflows. Use one system at a time.
- Multiple persona councils for simple tasks. One or two personas is usually enough.

---

## 16. Troubleshooting

### "The AI doesn't recognize my persona"
- Try `FADOS Persona: PersonaName` instead of `@PersonaName:`
- Check that `prompts/FADOS_V4/` exists in your repo
- Ask: "Confirm you loaded AGENTS.md and the FADOS rules."

### "The AI is asking for context I already gave"
- Say: "Scan thread context per 00_FADOS_CORE_CONTRACT.md. Do not ask for information already present."

### "The AI is making unverified claims"
- Say: "Evidence before confidence. Separate facts from assumptions. Show proof."

### "The AI started editing files during an audit"
- Stop it. Say: "Discovery Mode only. Do not edit files. Map and report only."

### "I don't know which persona to use"
- Check the Persona Cheat Sheet in Section 11 above
- Or ask: "Which FADOS persona is best for [task]?"

### "The AI output is too verbose"
- Say: "Outcome over verbosity. Give me the decision, checklist, or code only."

---

## 17. Monthly Evaluation

Once a month, ask yourself:

- [ ] Did FADOS save me time vs ad-hoc prompting?
- [ ] Did the AI produce evidence-based outputs or generic fluff?
- [ ] Did I start with Discovery Mode before big changes?
- [ ] Did I use Council Mode for major decisions?
- [ ] Did any handover packet actually help transfer work?
- [ ] Did the AI ever edit secrets or make unsafe claims? (If yes, flag it.)

**If the system is not helping, adjust:**
- Try different persona combinations
- Add more specific constraints to your prompts
- Reference `00_FADOS_CORE_CONTRACT.md` explicitly when the AI drifts

---

## Quick Reference

| File | Purpose |
|------|---------|
| `prompts/FADOS_V4/README_FOR_ASHWIN.md` | **This guide** — Start here |
| `prompts/FADOS_V4/00_FADOS_CORE_CONTRACT.md` | Master rules all personas follow |
| `prompts/FADOS_V4/FADOS_QUICK_START_5MIN.md` | One-liner commands for every situation |
| `prompts/FADOS_V4/08_CODE_VALIDATION_MASTER.md` | Deep debug and code validation |
| `prompts/FADOS_V4/15_FADOS_50_OS_COMPLETE.md` | All 50 persona definitions |
| `AGENTS.md` (root) | Always-on shared rules |
| `.windsurf/rules/fados-core.md` | Windsurf always-on rule |
| `.devin/rules/fados-core.md` | Devin always-on rule |

---

*Generated: 2026-06-08 | FADOS V4 Only*
