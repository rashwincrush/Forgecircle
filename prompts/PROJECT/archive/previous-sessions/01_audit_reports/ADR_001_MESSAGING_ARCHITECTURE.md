# ADR 001 - Messaging And Cross-Feature Chat Context

Date: 2026-06-05  
Status: Accepted for current implementation

## Context

Messaging is reached from Directory, Jobs, Events, Mentorship, Notifications, and dashboards. Before this pass, callers built `/messages?...` URLs manually, using different parameter names such as `peer`, `threadId`, `conversationId`, `relationshipId`, and `requestId`.

Mentorship chat has a stricter product requirement than ordinary DMs: it must show relationship status and update when a relationship ends. That status lives in Supabase, not in the URL.

## Decision

- Keep `send_dm_message`, `ensure_dm_thread_with`, `v_my_dm_threads`, and `dm_messages` as the DM foundation.
- Keep mentorship chat creation behind `mentorship_open_chat`.
- Treat URL params as navigation metadata only.
- Reconstruct mentorship relationship context from `mentorship_relationships`; when legacy links provide only `requestId`, resolve through `mentorship_requests`.
- Use `frontend/src/utils/canonicalRoutes.js` for new cross-feature navigation.

## Consequences

- Callers no longer need to know every message query parameter by hand.
- `ChatWindow` can support both canonical `relationshipId` links and legacy `requestId` links.
- Backend/RLS remains the authority for whether a message can actually be sent.
- Remaining manual links should be migrated incrementally to avoid broad unrelated churn.

## Alternatives Considered

- Store all context in URL params: rejected because refresh/back behavior would depend on ephemeral client-provided metadata.
- Create separate mentorship chat UI: rejected for now because the codebase already converges mentorship chat into the DM system.
- Refactor every route in one pass: deferred because the worktree already contains extensive unrelated changes, increasing commit and regression risk.
