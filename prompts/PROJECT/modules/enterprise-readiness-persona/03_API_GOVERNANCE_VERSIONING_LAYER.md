# Layer 3: API Governance & Versioning Layer

**Enterprise Readiness Score Weight:** 8/100
**Primary Personas:** @APIArchitect, @SaaSArchitect, @QAEngineer
**Date:** 2026-06-15
**Scope:** Tech-agnostic API lifecycle management, versioning strategies, deprecation discipline

---

## 1. Why API Governance Matters for Enterprise

Enterprise customers don't just use your UI — they integrate your platform into their internal workflows:
- HR systems sync user data via your API every night.
- BI tools pull analytics via your API into Tableau/PowerBI.
- Automation platforms (Zapier, Make, Workato) call your endpoints.
- Custom dashboards hit your API every 30 seconds.

If you break your API without warning:
- Their nightly batch jobs fail.
- Their executives see blank dashboards.
- Their compliance reports miss data.
- **They sue you or churn.**

---

## 2. API Versioning Strategies

### 2.1 URI Path Versioning (Most Common)

```
GET /v1/users
GET /v2/users
POST /v2/projects
```

**Pros:** Explicit, cache-friendly, easy to document.
**Cons:** URL proliferation, requires routing logic.

**Best practices:**
- Use major versions only (`v1`, `v2`) — NOT `v1.2.3`.
- Major version = breaking change. Minor changes go into the same major version.
- Support N and N-1 versions simultaneously (e.g., v2 and v3, not v1/v2/v3/v4).
- Sunset N-1 version with 6-12 months notice.

---

### 2.2 Header Versioning

```
GET /users
Accept: application/vnd.yourapp.v2+json
```

**Pros:** Clean URLs, version negotiation possible.
**Cons:** Harder to cache, harder to test in browsers, less discoverable.

**Best practices:**
- Use custom media type (`application/vnd.yourapp.v2+json`) not `Accept-Version`.
- Fall back to latest version if header omitted (but log deprecation warnings).

---

### 2.3 Query Parameter Versioning

```
GET /users?api-version=2023-01-01
```

**Pros:** Date-based clarity, easy to switch.
**Cons:** URLs not stable for caching, parameter can be forgotten.

**Best practices:**
- Use dates, not numbers (`2023-01-01` not `v3`).
- Azure and Stripe use this pattern successfully.
- Make the parameter REQUIRED after a transition period.

---

### 2.4 GraphQL: Schema Evolution Without Versioning

GraphQL is designed to evolve without breaking changes:
- Add fields freely.
- Deprecate fields with `@deprecated(reason: "Use newField instead")`.
- Clients request exactly what they need — unused fields don't break them.

**Pros:** No version proliferation, additive-only changes.
**Cons:** Harder to cache, harder to rate limit by endpoint, requires client awareness.

**Best practices:**
- Track deprecated field usage — remove only when usage drops below threshold.
- Use Apollo Studio or similar for schema change monitoring.
- Implement query complexity analysis to prevent expensive queries.

---

## 3. The Deprecation Lifecycle

Every breaking change must follow a documented deprecation lifecycle:

```
Phase 1: Announce (Day 0)
  → Blog post, email to API consumers, documentation update
  → Add Sunset header to affected endpoints

Phase 2: Dual Support (Day 0 to Day 180)
  → Old version continues to work
  → New version is available and documented
  → SDKs support both versions

Phase 3: Warning Escalation (Day 180 to Day 270)
  → Add deprecation warnings to response headers
  → Log aggressive warnings for integrations still using old version
  → Reach out to top 20 API consumers individually

Phase 4: Hard Deprecation (Day 270 to Day 365)
  → Return 410 Gone or 404 with migration guide link
  → Keep 410 response for 90 days with helpful error message
  → Maintain migration documentation permanently
```

**HTTP Headers for Deprecation:**
```http
Deprecation: true
Sunset: Wed, 01 Jan 2026 23:59:59 GMT
Link: <https://docs.yourapp.com/migration-guide-v2-to-v3>; rel="sunset"
```

**Do's:**
- Give minimum 12 months notice for major version deprecation.
- Provide a machine-readable changelog (JSON or RSS).
- Offer SDK migration scripts where possible.
- Monitor API usage by version to understand blast radius.

**Don'ts:**
- Do NOT sunset an API version without direct outreach to active consumers.
- Do NOT change response field names without keeping old names as aliases.
- Do NOT remove pagination parameters without a replacement.
- Do NOT return different structures for the same endpoint based on auth context.

---

## 4. API Contract Discipline

### 4.1 OpenAPI / Swagger Specification

Every public API must have an OpenAPI 3.0+ specification:
```yaml
openapi: 3.0.3
info:
  title: YourApp API
  version: 2.1.0
  description: |
    ## Changelog
    ### 2.1.0 (2025-03-15)
    - Added `department` field to User object
    - Deprecated `team` field in favor of `department`
    
    ### 2.0.0 (2024-11-01)
    - Breaking: `created_at` format changed from Unix timestamp to ISO 8601
servers:
  - url: https://api.yourapp.com/v2
paths:
  /users:
    get:
      summary: List users
      parameters:
        - name: page
          in: query
          schema:
            type: integer
            default: 1
      responses:
        '200':
          description: Successful response
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/UserList'
```

**Do's:**
- Auto-generate OpenAPI from code OR validate code against OpenAPI.
- Publish interactive documentation (Swagger UI, Redoc, Stoplight).
- Include request/response examples for every endpoint.
- Document error codes exhaustively.

**Don'ts:**
- Do NOT let OpenAPI drift from actual API behavior — it's worse than no docs.
- Do NOT document internal-only endpoints in public OpenAPI.
- Do NOT skip error response schemas.

---

### 4.2 Error Taxonomy

Enterprise integrations need predictable errors:

```json
{
  "error": {
    "code": "USER_NOT_FOUND",
    "message": "The requested user does not exist or you do not have permission to view them.",
    "hint": "Verify the user ID is correct and check your access permissions.",
    "request_id": "req_8f3a9b2c1d4e",
    "documentation_url": "https://docs.yourapp.com/errors/USER_NOT_FOUND"
  }
}
```

**Required error fields:**
- `code`: Machine-readable constant (snake_case, stable across versions)
- `message`: Human-readable description
- `hint`: Actionable remediation guidance
- `request_id`: For support correlation
- `documentation_url`: Link to detailed docs

**HTTP Status Code Rules:**
| Code | Use When |
|------|----------|
| 200 OK | Successful GET/PUT/PATCH |
| 201 Created | Successful POST creating resource |
| 204 No Content | Successful DELETE |
| 400 Bad Request | Validation error (client's fault) |
| 401 Unauthorized | Missing or invalid auth credentials |
| 403 Forbidden | Valid auth, but insufficient permissions |
| 404 Not Found | Resource doesn't exist (or user lacks permission — same response for security) |
| 409 Conflict | Resource state conflict (e.g., duplicate unique value) |
| 410 Gone | Resource permanently removed |
| 422 Unprocessable Entity | Semantic validation failure |
| 429 Too Many Requests | Rate limit exceeded |
| 500 Internal Server Error | Your bug — never return stack traces |
| 503 Service Unavailable | Temporary outage, include Retry-After header |

---

## 5. Rate Limiting & Quotas

Enterprise customers expect predictable API behavior:

**Standard Rate Limit Model:**
```http
X-RateLimit-Limit: 1000
X-RateLimit-Remaining: 945
X-RateLimit-Reset: 1718505600
```

**Tiered Quotas:**
| Plan | Requests/Minute | Burst Allowance | Webhooks |
|------|----------------|----------------|----------|
| Free | 60 | 10 | No |
| Starter | 300 | 50 | No |
| Professional | 1000 | 200 | Yes |
| Enterprise | Custom | Custom | Yes + SLA |

**Do's:**
- Return 429 with `Retry-After` header.
- Offer webhook-based push instead of polling for high-volume integrations.
- Allow enterprise customers to purchase quota increases.
- Log rate limit hits for customer success outreach.

**Don'ts:**
- Do NOT silently throttle without telling the client.
- Do NOT reset rate limits at unpredictable times — use fixed windows or sliding windows.
- Do NOT count health check endpoints against customer quotas.

---

## 6. Webhook Contracts

Enterprise integrations rely on webhooks for real-time events:

**Webhook Delivery Contract:**
```
1. Deliver within 30 seconds of event occurrence
2. Retry with exponential backoff: 1s, 2s, 4s, 8s, 16s, 32s, then hourly for 24h
3. Include signature header for verification (HMAC-SHA256)
4. Include event ID for idempotency
5. Allow customers to configure endpoint + custom headers
6. Provide event log in admin dashboard
```

**Webhook Payload Structure:**
```json
{
  "event_id": "evt_8f3a9b2c1d4e",
  "event_type": "user.created",
  "api_version": "2024-11-01",
  "created_at": "2025-06-15T09:23:17Z",
  "data": {
    "object": "user",
    "id": "usr_12345",
    "email": "alice@company.com",
    "role": "admin"
  }
}
```

**Do's:**
- Sign webhooks with HMAC-SHA256 and provide verification libraries.
- Support webhook endpoint testing (send test event).
- Allow filtering by event type — don't spam every endpoint with everything.
- Provide webhook delivery logs with HTTP status codes and retry counts.

**Don'ts:**
- Do NOT fire webhooks synchronously in the request path — use a queue.
- Do NOT retry 4xx errors indefinitely — if the endpoint returns 410, disable it.
- Do NOT expose PII in webhook payloads without encryption at rest.

---

## 7. API Key Management

Enterprise integrations often use API keys instead of user sessions:

**API Key Best Practices:**
- Prefix keys for identification: `ya_live_...` (production), `ya_test_...` (sandbox).
- Store only hashed keys in database (bcrypt or Argon2id).
- Allow scoped permissions per key (read-only, write, admin).
- Support key rotation without downtime (primary + secondary key).
- Allow per-key rate limits separate from user quotas.
- Log all API key usage with IP, endpoint, and response time.

**Do's:**
- Provide a "Developer Portal" where enterprise admins create and manage keys.
- Allow key revocation with immediate effect (cache invalidation).
- Support IP allowlisting for API keys.

**Don'ts:**
- Do NOT allow API keys in query parameters (URL logs leak them) — header only.
- Do NOT return the full API key after creation — show it once, then hash.
- Do NOT share API keys across environments (prod key should never work on staging).

---

## 8. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Public REST API exists | ✅ | ✅ | ✅ | ✅ |
| OpenAPI specification published | ❌ | ✅ | ✅ | ✅ |
| Versioned endpoints | ❌ | ⚠️ | ✅ | ✅ |
| Deprecation policy documented | ❌ | ❌ | ✅ | ✅ |
| Machine-readable changelog | ❌ | ❌ | ⚠️ | ✅ |
| Webhooks with signatures | ❌ | ❌ | ✅ | ✅ |
| API keys with scoped permissions | ❌ | ❌ | ✅ | ✅ |
| Developer portal | ❌ | ❌ | ❌ | ✅ |
| SDKs for major languages | ❌ | ❌ | ❌ | ✅ |
| API uptime SLA | ❌ | ❌ | ❌ | ✅ |

---

*Sources: Postman 2025 State of API Report, Speakeasy API Design Guides, Digital Applied API Versioning Matrix, Moesif API Best Practices, Stripe API Design Guide, FADOS V4 APIArchitect persona.*
