# Stage 5: HARDENING PLAN — Groups/Chapters Module
**Personas:** @SecurityAudit, @SaaSArchitect, @QAEngineer, @FounderCTO

## Batch A: P0 — Close First (Security + Integrity)
| # | Gap | Fix | Effort |
|---|-----|-----|--------|
| A1 | G-SEC-01 | Replace `group_memberships` query in `GroupDetail.js` with `group_members` pending check | S |
| A2 | G-SEC-02 | Consolidate `groups.js` and `groups.ts` into single canonical TS file; update all imports | M |
| A3 | G-SEC-03 | Add UPDATE/DELETE RLS policies for `group_polls` and `group_resources` (admin/owner/creator) | S |

## Batch B: P1 — Close Next (Security + UX + Data)
| # | Gap | Fix | Effort |
|---|-----|-----|--------|
| B1 | G-SEC-04 | Switch `AdminGroupsPage` to `fetchGroupsRpc()` or add filters | S |
| B2 | G-SEC-05 | Add server-side file type validation for avatar upload (storage policy or RPC) | S |
| B3 | G-SEC-06 | Add server-side image validation for announcement uploads | S |
| B4 | G-SEC-07 | Add DOMPurify sanitization for rendered post/comment/content | S |
| B5 | G-DAT-01 | Add member pagination to `GroupManage.jsx` and `GroupDetail.js` | M |
| B6 | G-DAT-02 | Implement post pagination (limit/offset) in `fetchGroupPosts` | M |
| B7 | G-TST-01/02 | Expand E2E: create-join-approve-post-comment lifecycle | L |

## Batch C: P2 — Harden (Performance + Observability)
| # | Gap | Fix | Effort |
|---|-----|-----|--------|
| C1 | G-SEC-08 | Add email validation to `invite_member_by_email` RPC | S |
| C2 | G-SEC-09 | Consider rolling window for rate limits (optional) | S |
| C3 | G-DAT-03 | Atomic increment RPC for resource download count | S |
| C4 | G-DAT-04 | Retry logic for poll vote on 23505 | S |
| C5 | G-OBS-01/02/03 | Add Sentry tags and performance spans | M |
| C6 | G-TST-03/04/05 | Unit tests for ACL and API helpers | M |

## Batch D: P3 — Polish
| # | Gap | Fix | Effort |
|---|-----|-----|--------|
| D1 | G-UX-03 | Fix CommentsThread channel leak | S |
| D2 | G-UX-01 | Add missing aria-labels | S |
| D3 | G-UX-04 | Mobile tab E2E coverage | S |

## Risk Matrix
| Batch | Risk if NOT fixed | Safety of fix |
|-------|-------------------|---------------|
| A | Data inconsistency, security bypass, unauthorized mutations | High (additive / policy changes) |
| B | Unauthorized data exposure, XSS, poor UX at scale | High (mostly additive) |
| C | Race conditions, missing telemetry | Medium |
| D | Accessibility gaps | Low |
