# VERSION GOVERNANCE & CHANGE CONTROL v4

This file prevents FADOS from becoming messy as it evolves across V1, V2, V3, V4, and future releases.

---

## 1. Version Naming

Use this pattern:

```text
FADOS vX.Y.Z - short codename
```

- Major version: architecture change, such as V3 thread-aware or V4 core-contract.
- Minor version: new personas, protocols, or environment editions.
- Patch version: typo fixes, small copy edits, non-behavioral changes.

---

## 2. Required Change Log Fields

Every release must record:

| Field | Required |
|---|---|
| Version | Yes |
| Date | Yes |
| Owner | Yes |
| Reason for change | Yes |
| Files changed | Yes |
| Behavior changed? | Yes/No |
| Backward compatibility | Yes/No/Partial |
| Migration notes | Yes |
| Evaluation harness score | Recommended |

---

## 3. Change Risk Levels

| Level | Meaning | Required Review |
|---|---|---|
| P0 | Safety, privacy, legal, destructive edit rules | Must run harness + manual review |
| P1 | Core Contract, handoff, persona triggers, debug rules | Run relevant harness tasks |
| P2 | New persona or domain expansion | Test affected tasks |
| P3 | Copy clarity, formatting, examples | Quick review only |

---

## 4. Deprecation Policy

When replacing files:

- Keep old file for one version as `*_LEGACY_VX.md`.
- Mark it clearly as deprecated.
- Point users to the new file.
- Remove after the next stable version if no longer needed.

---

## 5. Release Checklist

Before shipping a ZIP:

- [ ] Manifest updated
- [ ] Start Here updated
- [ ] Core Contract updated if shared behavior changed
- [ ] Privacy protocol reviewed if data rules changed
- [ ] Persona library count verified
- [ ] Evaluation harness run or marked not run
- [ ] ZIP extracted and file count verified
- [ ] Deprecated files marked clearly
