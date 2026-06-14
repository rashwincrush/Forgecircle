# Stage 8: CLOSE AND MOVE ON — Groups/Chapters Module
**Personas:** @HandoverOS, @ClaimSafety, @FounderCEO

## Evidence Reconciliation

### What is Proven
- Module has defined schema, 28 RLS policies, and 15+ RPC security layer
- Basic page rendering and navigation smoke tests pass (6 tests)
- Rate limits, role checks, and alumni-only checks exist in RPCs
- Frontend has centralized ACL helpers (`acl.js`)
- Storage upload has client-side validation (avatar type/size)
- Feature flags gate module and campaigns

### What is Assumed
- `group_memberships` table is legacy and should not be used
- `groups.js` is the canonical import (build default)
- All RLS policies are active in deployed database
- `guardEmployers()` in `groups.ts` is not reachable code

### What is Unknown
- Whether `group_memberships` has any active production data
- Whether UPDATE/DELETE on polls/resources is exploitable right now
- Whether `group_avatars` bucket has proper RLS
- Runtime performance with 100+ members / 1000+ posts
- Whether email invites actually send (SMTP config)

### What is Contradicted
- `groups.ts` claims "preferred for new code" but build uses `groups.js`
- `GroupDetail.js` queries `group_memberships` while docs say `group_members` is canonical
- `hasMore` pagination state exists but no actual pagination implemented

### What is Not Tested
- Deep membership lifecycle
- Content CRUD (posts, comments, polls, resources, announcements)
- Realtime comment updates
- Rate limiting at boundary
- RLS penetration resistance
- Employer blocking end-to-end

## Claim Safety Verdict

| Claim | Status | Reason |
|-------|--------|--------|
| "Groups module loads and renders" | ✅ PROVEN | Smoke E2E confirms |
| "Basic security controls exist" | ✅ PROVEN | RLS + RPCs + ACL present |
| "Groups module is production-ready" | ❌ FORBIDDEN | 2 P0 + 8 P1 gaps open |
| "Groups module is enterprise-secure" | ❌ FORBIDDEN | XSS, missing RLS, upload gaps |
| "Groups module is fully tested" | ❌ FORBIDDEN | Only 6 smoke tests |
| "Groups module is GDPR-compliant" | ❌ FORBIDDEN | No data export for group content |

## Gate Tag
**[CONDITIONAL — 2 P0 + 8 P1 security/data gaps remain; deep E2E missing]**

## Next Action
**Await human approval to enter Fix Mode for Batch A (P0) and Batch B (P1).**

## Rollback Notes
- All proposed fixes are additive or policy-level
- `groups.js` deletion requires import verification
- RLS changes use `CREATE OR REPLACE` / `DROP IF EXISTS`
- No destructive schema changes required

## Handoff Packet
- **Scope:** Groups/Chapters, all pages, tabs, sub-features
- **Discovery:** 27 frontend files, 9 tables, 15 RPCs, 28 RLS policies
- **Reverse Engineering:** 5 data flows mapped, 5 contradictions found
- **Missing Layers:** 19 gaps (2 P0, 8 P1, 6 P2, 3 P3)
- **Hardening Plan:** 4 batches prioritized
- **E2E Status:** 6 smoke tests; deep coverage missing
- **Proof Status:** Conditional readiness; fix approval required
- **Closure:** Not production-ready; staging/internal use acceptable with tracking
