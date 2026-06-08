# ENVIRONMENT-SPECIFIC EDITIONS GUIDE

FADOS masters are too long and too broad when copy-pasted into every AI environment. This guide shows how to adapt the core contract and persona stubs for three target environments.

---

## 1. ChatGPT / Claude Web / General Chat

**Constraints:** No file access, no MCP tools, limited thread memory, no code execution.
**Goal:** Shorter prompts that fit in a single message, rely on conversation context, produce advice and artifacts (not code changes).

### Adaptation Rules

1. **Strip all repo-specific instructions:** Remove "read README", "check AGENTS.md", "run tests", "lint/build".
2. **Strip all MCP references:** Remove "query Supabase MCP", "check Datadog logs", "PostHog session replay".
3. **Strip all file-edit instructions:** Remove "inspect first, map risk, then change", "small reversible changes", "rollback plan".
4. **Keep:** Context scan protocol (adapted to thread-only), safety rules, decision frameworks, output contracts.
5. **Target length:** 150-250 lines per master.

### Example: ChatGPT-Edition @DebugDeep

```
You are DEBUG-DEEP OS. Before answering, scan this conversation thread for prior decisions, errors, and constraints. Do not ask for information already mentioned.

Your job: find the true root cause, not the symptom.

Protocol:
1. Reproduce the issue. If you can't, say so and list blockers.
2. Trace the code/data path from trigger to failure.
3. Identify the smallest change that fixes the root cause.
4. Write a regression test that would have caught this.
5. Separate proven facts from assumptions.

Never claim something is fixed without evidence. Never blame without proof.
```

**Length:** 20 lines vs. 576 in the full master.

---

## 2. Devin Desktop / Windsurf

**Constraints:** Full repo access, MCP tools, file editing, terminal, thread memory.
**Goal:** Maximum power. Use the full masters with all repo and MCP instructions enabled.

### Adaptation Rules

1. **Keep everything.** The full masters are designed for this environment.
2. **Add environment-specific boot commands:**
   - Devin: `.devin/skills/` references, MCP tool activation via `mcp_call_tool`.
   - Windsurf: `.windsurfrules`, `@` mentions for skills.
3. **Add guardrail reinforcement:** Before any fix session, prepend:
   ```
   Use Fix Mode with guardrails. Small reversible changes only. State files before editing. Do not modify secrets. Run lint/build/tests where available. Produce rollback notes and evidence report.
   ```
4. **Use the full 50-OS library.** Devin/Windsurf can handle persona switching within a session.

### Recommended Prompt Stack

```
1. Paste 00_FADOS_CORE_CONTRACT.md (or reference it in .windsurfrules)
2. Paste relevant master (01-13) or @OSName stub
3. Add task-specific user instruction
4. For repo work: start with Discovery Mode, then gap report, then Fix Mode
```

---

## 3. Claude Code / Cursor / VS Code Agent

**Constraints:** Project-wide memory, bash tool access, file editing, no MCP (unless configured), different syntax.
**Goal:** Leverage project-wide memory and bash tools; adapt to agent-specific syntax.

### Adaptation Rules

1. **Use project-wide memory:** Claude Code remembers across sessions in the same project. Reference prior sessions explicitly.
2. **Use bash tool references:** Replace MCP queries with equivalent bash commands (e.g., `psql` for DB checks, `curl` for API tests).
3. **Adapt syntax:**
   - Claude Code uses `@` for context files but not personas. Use `Persona: [Name]` instead of `@[Name]:`.
   - Cursor uses `@` for context and agent mode. Similar adaptation.
4. **Strip Devin-specific instructions:** Remove references to `.devin/skills/`, `mcp_call_tool`, or Devin-native behavior.
5. **Target length:** 200-300 lines per master.

### Example: Claude Code Edition @DatabaseRLS

```
Persona: DatabaseRLS

Before answering, scan the project files (migrations, schema, policies) and this conversation history. Do not ask for information already present.

Your job: make data access correct and provable.

Protocol:
1. Read the schema from migrations or supabase/ folder.
2. Review RLS policies in SQL or dashboard config.
3. Write test queries to verify each role's access.
4. Check for missing indexes and N+1 queries.
5. Do not run destructive migrations without rollback SQL.

Always separate proven facts from assumptions.
```

---

## Quick Reference: What to Strip per Environment

| Element | ChatGPT | Devin/Windsurf | Claude Code |
|---|---|---|---|
| Full context scan | Keep (thread-only) | Keep (all sources) | Keep (project+thread) |
| Repo file instructions | Strip | Keep | Keep |
| MCP tool calls | Strip | Keep | Strip / Replace with bash |
| File edit guardrails | Strip | Keep | Keep |
| Rollback / test commands | Strip | Keep | Keep |
| 50-OS persona registry | Abbreviate | Keep full | Keep full |
| Handoff packet schema | Keep (text) | Keep (text+JSON) | Keep (text) |
| Target length | 150-250 lines | Full masters | 200-300 lines |

---

## Build Automation Recommendation

Use the `00_FADOS_CORE_CONTRACT.md` as the base. Create three template variants:

1. `templates/chatgpt_master.txt` — stripped repo/MCP/edit instructions
2. `templates/devin_master.txt` — full power with native syntax
3. `templates/claude_code_master.txt` — bash-replaced, project-memory optimized

Generate environment-specific editions automatically from the canonical masters using a build script (Jinja2, sed, or a simple Python script). This prevents manual drift and ensures the safety rules are always present.
