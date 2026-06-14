# Stage 4: MISSING LAYERS — Groups/Chapters Module
**Personas:** @SecurityAudit, @DatabaseRLS, @QAEngineer, @UIUXAudit

## Security (10 gaps)
| ID | Sev | Gap |
|----|-----|-----|
| G-SEC-01 | P0 | Legacy `group_memberships` table queried in `GroupDetail.js` |
| G-SEC-02 | P0 | Dual API files (`groups.js` / `groups.ts`) with divergent logic |
| G-SEC-03 | P1 | Missing UPDATE/DELETE RLS on `group_polls` and `group_resources` |
| G-SEC-04 | P1 | `AdminGroupsPage` uses direct query, not secure RPC |
| G-SEC-05 | P1 | No server-side file validation for avatar/announcement uploads |
| G-SEC-06 | P1 | No HTML sanitization on rendered post/comment/content |
| G-SEC-07 | P2 | Email format not validated server-side in invite RPC |
| G-SEC-08 | P2 | Rate limit window is calendar-day, not rolling |
| G-SEC-09 | P2 | No soft delete for groups (hard delete via RPC) |
| G-SEC-10 | P2 | No CSRF tokens beyond Supabase anon key |

## Data Integrity (5 gaps)
| ID | Sev | Gap |
|----|-----|-----|
| G-DAT-01 | P1 | No member pagination in `GroupDetail.js` / `GroupManage.jsx` |
| G-DAT-02 | P1 | Posts pagination not implemented (hasMore flag only) |
| G-DAT-03 | P2 | Resource download count race condition (read-modify-write) |
| G-DAT-04 | P2 | Poll vote race condition (only catches 23505) |
| G-DAT-05 | P2 | No optimistic concurrency on group edits |

## UX / Accessibility (4 gaps)
| ID | Sev | Gap |
|----|-----|-----|
| G-UX-01 | P2 | Missing aria-labels on some action buttons |
| G-UX-02 | P2 | `postsError` state not prominently rendered |
| G-UX-03 | P2 | CommentsThread channel leak on rapid remount |
| G-UX-04 | P3 | Mobile tab sheet untested in E2E |

## Observability (3 gaps)
| ID | Sev | Gap |
|----|-----|-----|
| G-OBS-01 | P2 | No Sentry tags for group operations |
| G-OBS-02 | P2 | No performance metrics |
| G-OBS-03 | P3 | No structured logging for membership lifecycle |

## UI/Copy Gaps (1 gap)
| ID | Sev | Gap |
|----|-----|-----|
| G-UI-01 | P3 | Avatar upload label says "PNG or JPG up to 5 MB" but `CreateGroup.js` validates 2MB (`MAX = 2 * 1024 * 1024`) — label/code mismatch |

## Test Coverage (5 gaps)
| ID | Sev | Gap |
|----|-----|-----|
| G-TST-01 | P1 | Only 6 smoke E2E tests; no deep coverage |
| G-TST-02 | P1 | No E2E for create/join/approve/content CRUD |
| G-TST-03 | P2 | No unit tests for ACL helpers |
| G-TST-04 | P2 | No unit tests for groups API |
| G-TST-05 | P2 | No unit tests for group components |
