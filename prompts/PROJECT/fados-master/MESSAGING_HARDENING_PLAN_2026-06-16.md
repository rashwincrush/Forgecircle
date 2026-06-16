# Messaging Module — Enterprise Readiness Hardening Plan
## FADOS V4 Council: @SaaSArchitect + @SecurityAudit + @QAEngineer + @UIUXAudit + @ProductManager

**Date:** 2026-06-16
**Scope:** Messages Module + sub-modules (DM, Attachments, Moderation, Connections)
**Branch:** `14th-June-9PM`

---

## Discovery Summary

**Evidence Sources Scanned:**
- Frontend: 11 messaging components, 3 hooks, 1 API module, 1 admin page
- Backend: 6 migration files (dm_critical_fixes, dm_message_rate_limit, dm_message_reports, dm_message_retention, dm_attachments_security)
- E2E: 10 test files, ~42 tests across send/receive, connection gating, mentorship chat, attachment security, negative permissions, connection lifecycle, mobile responsive, moderation lifecycle, aXe accessibility
- Feature Flags: `messaging_enabled`, `group_messaging_enabled`, `dm_attachments_enabled`, `message_search_enabled`, `read_receipts_enabled`

**Evidence Classification:**
| Status | Count |
|--------|-------|
| PROVEN | 19 |
| ASSUMED | 4 |
| UNKNOWN | 3 |
| NOT TESTED | 12 |

---

## Gap Matrix

### P0 — Security / Data Integrity
| # | Gap | Owner | Fix |
|---|-----|-------|-----|
| 1 | dm.js API calls lack retry logic | @SaaSArchitect | Add `withRetry` to all RPC calls |
| 2 | No unit tests for dm.js API layer | @QAEngineer | Create `dm.test.js` |
| 3 | No unit tests for useDmRealtime hook | @QAEngineer | Create `useDmRealtime.test.js` |
| 4 | dm.js input validation gaps (empty threadId, body length) | @SecurityAudit | Add client-side guards |

### P1 — Enterprise Features / Quality
| # | Gap | Owner | Fix |
|---|-----|-------|-----|
| 5 | `message_search_enabled` flag exists but no search UI in ChatWindow | @ProductManager | Add message search input + filter logic |
| 6 | `read_receipts_enabled` flag exists but read receipt UI is minimal (just "Read" text) | @UIUXAudit | Add double-check icon, timestamp tooltip, seen-by list |
| 7 | No PropTypes on any messaging component | @QAEngineer | Add PropTypes to all 5 major components |
| 8 | AdminMessagingPage stats fetch uses N+1 (4 round-trips) | @SaaSArchitect | Batch into single RPC or grouped query |
| 9 | AdminMessagingPage has no pagination (hard limit 100) | @SaaSArchitect | Add cursor-based pagination |
| 10 | No pagination on messages — loads last 30 days only | @SaaSArchitect | Add "Load more" / before-cursor pagination |

### P2 — UX / Observability
| # | Gap | Owner | Fix |
|---|-----|-------|-----|
| 11 | No keyboard-only navigation tests beyond aXe | @UIUXAudit | Add Escape-to-close, Enter-to-send, Arrow-to-navigate |
| 12 | ChatWindow.js is 1072 lines (monolithic) | @SaaSArchitect | Extract hooks: useChatThread, useConnectionStatus |
| 13 | No GDPR data export for messaging | @SecurityAudit | Add `exportDmData` RPC + UI trigger |
| 14 | No analytics telemetry for message actions | @ProductManager | Add `logActivity` calls for search, report, attach |

### P3 — Future Features
| # | Gap | Owner | Fix |
|---|-----|-------|-----|
| 15 | `group_messaging_enabled` flag exists but no UI | @ProductManager | Document as roadmap item; add placeholder UI |
| 16 | No typing indicators | @UIUXAudit | Document as roadmap item |
| 17 | No delivery status (sent/delivered/failed) | @UIUXAudit | Document as roadmap item |

---

## Persona Consensus

- **@SecurityAudit:** P0 items must land before any release claim. Rate limiting is PROVEN; retry logic is NOT TESTED.
- **@QAEngineer:** Unit test coverage for messaging is 0%. Target: 80% of API + hook paths.
- **@SaaSArchitect:** Admin N+1 is a performance liability at scale. Pagination is required for Enterprise.
- **@UIUXAudit:** Read receipts and search are promised in Plus/Enterprise tiers but undelivered.
- **@ProductManager:** Group messaging is flagged but not scoped for this sprint.

---

## Rollback Notes
- All changes are additive (new files, PropTypes, optional UI flags).
- dm.js retry logic is wrapper-only; no RPC signatures change.
- Pricing doc update is documentation-only.

## Gate Tag: STAGE-HOLD → STAGE-SAFE after fixes 1–10 verified.
