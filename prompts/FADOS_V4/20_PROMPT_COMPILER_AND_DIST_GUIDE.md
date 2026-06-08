# PROMPT COMPILER & DIST GUIDE v4

FADOS is now modular. The masters reference `00_FADOS_CORE_CONTRACT.md` instead of duplicating shared rules. That improves maintainability, but it creates one practical issue: some AI environments cannot automatically read referenced files.

This guide defines how to produce environment-ready prompt bundles.

---

## 1. Why a Prompt Compiler Exists

Use a compiler when you need a single copy-paste prompt for a target environment.

Canonical source files:
- `00_FADOS_CORE_CONTRACT.md`
- one master file, such as `08_CODE_VALIDATION_MASTER.md`
- optional persona stubs from `15_FADOS_50_OS_COMPLETE.md`
- optional safety protocols such as `19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md`

Compiled output examples:
- `dist/chatgpt/08_DEBUG_DEEP_CHATGPT.txt`
- `dist/devin_windsurf/08_DEBUG_DEEP_DEVIN.txt`
- `dist/claude_code/08_DEBUG_DEEP_CLAUDE_CODE.txt`

---

## 2. Distribution Targets

| Target | Include | Strip / Adapt |
|---|---|---|
| ChatGPT / Claude Web | Core Contract, thread-only scan, relevant persona, output contract | Repo edits, MCP commands, terminal assumptions |
| Devin / Windsurf | Full Core Contract, full master, MCP/tool rules, repo guardrails, handoff packet | Nothing unless context budget requires shortening |
| Claude Code / Cursor | Core Contract, full master, bash/file editing guardrails | Replace MCP examples with shell/db/log commands |

---

## 3. Manual Compile Recipe

1. Paste `00_FADOS_CORE_CONTRACT.md`.
2. Paste the selected master or persona stub.
3. Paste the task.
4. If sensitive data is involved, paste the relevant section of `19_DATA_SANITIZATION_AND_PRIVACY_PROTOCOL.md`.
5. Add environment-specific constraints from `ENVIRONMENT_SPECIFIC_EDITIONS.md`.

---

## 4. Automated Build Recommendation

Create a small script that reads canonical markdown and writes target-specific prompt bundles.

Pseudo-flow:

```text
for each master:
  read core_contract
  read master
  read environment_rules
  remove unsupported sections for target
  write dist/{target}/{master_name}.txt
```

Keep generated files out of manual editing. Edit only the canonical source files.

---

## 5. Drift Prevention

- Do not edit compiled prompts directly.
- After changing Core Contract, regenerate all dist editions.
- Run `PROMPT_EVALUATION_HARNESS.md` after every major change.
- Update `21_VERSION_GOVERNANCE_AND_CHANGE_CONTROL.md` with the reason for change.
