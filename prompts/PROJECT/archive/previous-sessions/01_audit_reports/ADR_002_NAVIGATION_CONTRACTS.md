# ADR 002 - Canonical Route Builders

Date: 2026-06-05  
Status: Accepted

## Context

Several active components manually constructed app URLs. This created dead links and inconsistent query contracts, including an employer dashboard route that did not exist.

## Decision

Add `frontend/src/utils/canonicalRoutes.js` with route builders for messages, profiles, companies, jobs, and mentorship.

## Rule Enforced

Feature-to-feature navigation must use canonical builders when a route carries app context. Plain static links can remain as literal strings when there is no context or ambiguity.

## Consequences

- Route names and query keys become searchable and centralized.
- Components still using manual routes are now visible backlog rather than implicit policy.
- The helper is intentionally small and framework-neutral so it can be used from components, hooks, and notification mapping code.
