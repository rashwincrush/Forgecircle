# API Deprecation Register

**Purpose:** Tracks all deprecated and retired API endpoints/RPCs.  
**Policy:** 90-day minimum notice. Email notification to all API consumers.

---

## Currently Active Deprecations

*None at this time. Platform is on V1.0.*

---

## How to Deprecate an Endpoint

1. Add entry to this register with `deprecated_since` date
2. Add to `DEPRECATED_RPCS` map in `frontend/src/utils/apiClient.js`
3. Add `X-Deprecation-Notice` header to RPC responses (via wrapper)
4. Send notification to affected integrations (see `API_CONTRACT_V1.md`)
5. After 90 days + `remove_after` date: retire the endpoint

---

## Retired Endpoints

*None.*
