# Layer 4: Infrastructure Resilience Layer

**Enterprise Readiness Score Weight:** 10/100
**Primary Personas:** @SaaSArchitect, @DebugDeep, @FounderCTO
**Date:** 2026-06-15
**Scope:** Connection pooling, rate limiting, health checks, CDN, read replicas, load balancing

---

## 1. Connection Pooling: The Invisible Bottleneck

### The Problem

PostgreSQL creates a new OS process for every connection. At ~5MB per connection, 1,000 concurrent connections = 5GB RAM just for connection overhead. Each connection also consumes CPU for context switching.

**Counterintuitive truth:** Increasing `max_connections` beyond ~200 often makes your database *slower*, not faster.

### Solution: Connection Pooler

A connection pooler sits between your app and the database, maintaining a small pool of actual connections and multiplexing many client connections over them.

**PgBouncer (The Classic):**
- Single binary, ~2MB RAM per 1,000 clients.
- Three modes:
  - **Session mode:** One backend connection per client. Least efficient, needed if you use `SET`, `PREPARE`, or temporary tables.
  - **Transaction mode:** Backend connection assigned per transaction, returned to pool after `COMMIT`. **Best for most web apps.**
  - **Statement mode:** Backend connection per statement. Fastest, but breaks most applications.

**pgcat (The Modern Rust Rewrite):**
- Adds read/write query routing to replicas.
- Multi-tenant sharding support.
- Configuration-as-code.

**Supavisor (Cloud-Native / Elixir):**
- Built for multi-tenant cloud environments.
- Tenant-aware routing.
- Used by Supabase.

### Configuration Best Practices

```ini
; PgBouncer example (pgbouncer.ini)
[databases]
yourapp = host=localhost port=5432 dbname=yourapp

[pgbouncer]
listen_port = 6432
listen_addr = 0.0.0.0
auth_type = hba
auth_file = /etc/pgbouncer/userlist.txt

pool_mode = transaction       ; Use transaction mode for REST APIs
max_client_conn = 10000         ; How many app connections you accept
default_pool_size = 25          ; Actual Postgres connections per database
min_pool_size = 10              ; Keep warm connections ready
reserve_pool_size = 5           ; Emergency connections for priority clients
reserve_pool_timeout = 3        ; How long to wait before using reserve pool
server_idle_timeout = 600       ; Close backend connections after 10 min idle
server_lifetime = 3600          ; Force reconnect every hour (prevent memory leaks)
```

**Do's:**
- Always use a pooler in production. Never let apps connect directly to Postgres at scale.
- Set `default_pool_size` based on your DB's `max_connections` divided by number of app instances.
- Monitor `cl_active`, `cl_waiting`, `sv_active`, `sv_idle` metrics.
- Use transaction mode for stateless REST/GraphQL APIs.
- Use session mode only for long-running background jobs or analytics tools.

**Don'ts:**
- Do NOT set `max_connections = 1000` in PostgreSQL without a pooler.
- Do NOT use session mode for high-concurrency web APIs — you'll exhaust connections.
- Do NOT forget to handle `server_lifetime` — stale connections can accumulate locks.
- Do NOT pool across tenants without per-tenant limits (noisy neighbor).

---

## 2. Rate Limiting: Protecting Against Abuse and Accidents

### Types of Rate Limits

| Type | Scope | Purpose | Example |
|------|-------|---------|---------|
| **Request Rate** | IP address | DDoS / bot protection | 100 requests/minute per IP |
| **User Rate** | User ID | Prevent account abuse | 50 API calls/minute per user |
| **Tenant Rate** | Organization | Enforce plan limits | 10,000 requests/hour per tenant |
| **Resource Rate** | Endpoint | Protect expensive operations | 5 report generations/hour |
| **Concurrency** | Connection | Prevent connection exhaustion | 20 concurrent connections per user |

### Implementation Patterns

**Token Bucket Algorithm:**
- Each client gets a bucket with N tokens.
- Every request consumes 1 token.
- Tokens refill at a fixed rate (e.g., 10 tokens/second).
- If bucket empty, request is rejected with 429.

**Sliding Window Algorithm:**
- Count requests in the last N seconds.
- More accurate than fixed window but more memory.
- Better for strict compliance (e.g., payment APIs).

**Implementation Stack:**
- **Redis + Lua:** Fast, distributed, but adds dependency.
- **In-memory (local):** Fastest, but doesn't work across multiple app servers.
- **Postgres:** Use `pg_rate_limit` extension or custom counter table (slower, but no new dependency).
- **API Gateway:** Kong, AWS API Gateway, Cloudflare — rate limit at edge.

### Enterprise Rate Limiting

```http
HTTP/1.1 429 Too Many Requests
Retry-After: 60
X-RateLimit-Limit: 1000
X-RateLimit-Remaining: 0
X-RateLimit-Reset: 1718505600
X-RateLimit-Policy: 1000perHour
```

**Do's:**
- Return `Retry-After` header so clients can back off intelligently.
- Allow enterprise customers to purchase higher limits.
- Provide a dashboard showing current usage vs. quota.
- Log all 429 responses for capacity planning.
- Separate "hard limits" (security) from "soft limits" (plan enforcement).

**Don'ts:**
- Do NOT return 403 for rate limit violations — 429 is the correct code.
- Do NOT block health check endpoints or monitoring probes.
- Do NOT apply the same rate limit to all endpoints — `/health` needs different limits than `/export-report`.
- Do NOT forget to handle distributed rate limits across regions.

---

## 3. Health Checks & Graceful Degradation

### Health Check Endpoints

Every service must expose:

```
GET /health
{
  "status": "healthy",        // or "degraded", "unhealthy"
  "version": "2.1.3",
  "timestamp": "2025-06-15T09:23:17Z",
  "checks": {
    "database": { "status": "pass", "response_time_ms": 12 },
    "redis": { "status": "pass", "response_time_ms": 3 },
    "external_api": { "status": "pass", "response_time_ms": 145 },
    "storage": { "status": "pass" }
  }
}
```

**Types of Health Checks:**

| Type | Purpose | Endpoint |
|------|---------|----------|
| **Liveness** | Is the process running? | `GET /health/live` |
| **Readiness** | Is it ready to accept traffic? | `GET /health/ready` |
| **Deep** | Are all dependencies healthy? | `GET /health` |

**Do's:**
- Liveness should be cheap (just check process is alive).
- Readiness should check database connection pool has available connections.
- Deep health checks should timeout quickly (2 seconds max) — slow checks cause cascading failures.
- Return non-200 for readiness when database is unavailable so the load balancer stops sending traffic.
- Include dependency response times in health check payload for debugging.

**Don'ts:**
- Do NOT run full database queries in liveness probes.
- Do NOT return 200 if a non-critical dependency is down (return "degraded" instead).
- Do NOT expose sensitive info in health checks (connection strings, internal IPs).
- Do NOT forget to add health checks to background workers and queue processors.

---

## 4. CDN & Edge Caching

### Why CDN Matters for Enterprise

- Latency: US-East to Mumbai is 250ms. CDN edge in Mumbai cuts it to 20ms.
- Availability: If your origin is down, CDN can serve stale content.
- Bandwidth cost: Serving 1GB image from CDN is cheaper than from your server.
- DDoS protection: Major CDNs absorb volumetric attacks.

### CDN Configuration for SaaS

| Asset Type | Cache Strategy | TTL |
|------------|---------------|-----|
| Static images, logos | Cache aggressively | 1 year (immutable with hash in filename) |
| CSS/JS bundles | Cache aggressively | 1 year (immutable with content hash) |
| API responses | Cache selectively | Varies by endpoint (0 to 5 minutes) |
| User-generated content | Cache moderate | 1 hour to 1 day |
| HTML pages | Cache minimal | 0 to 5 minutes (for authenticated apps) |

**Cache Invalidation Patterns:**
1. **Versioned filenames:** `app.v2.a3f9b2c.js` — never invalidate, just deploy new file.
2. **Cache tags:** Tag assets by tenant or content type, invalidate by tag.
3. **Soft purge:** Mark as stale but serve if origin is down.

**Do's:**
- Use content-based hashing for JS/CSS bundles.
- Enable Brotli compression (better than gzip).
- Set `Cache-Control: private` for authenticated API responses.
- Use `Vary: Authorization` for per-user cached content.
- Enable HTTP/2 and HTTP/3 (QUIC) on edge.

**Don'ts:**
- Do NOT cache authenticated API responses without `private` directive.
- Do NOT ignore cache invalidation on user data changes.
- Do NOT serve user PII from cache without encryption.

---

## 5. Database Read Replicas

### When to Use Replicas

| Use Case | Replica Benefit |
|----------|----------------|
| Analytics / reporting | Offload heavy queries from primary |
| Search / autocomplete | Low-latency read-heavy workloads |
| Data export | Large table scans don't impact writes |
| Multi-region | Local reads for users in other regions |

### Read Replica Patterns

**Pattern A: Automatic Read Routing**
```javascript
// Route SELECT queries to replicas, INSERT/UPDATE/DELETE to primary
const db = query.trim().startsWith('SELECT') ? replicaPool : primaryPool;
```

**Pattern B: Explicit Read Preference**
```javascript
// Let the caller decide consistency needs
const user = await db.readReplica.query('SELECT * FROM users WHERE id = $1', [id]);
const updated = await db.primary.query('UPDATE users SET ...');
```

**Pattern C: Stale Read Tolerance**
```javascript
// Allow up to 5-second replication lag
const result = await db.replica.query('SELECT * FROM orders WHERE user_id = $1', [userId], {
  maxReplicationLagMs: 5000
});
```

**Do's:**
- Monitor replication lag with alerts at 1s, 5s, 10s thresholds.
- Use synchronous replication only for critical financial transactions (impacts performance).
- Promote replica to primary during failover with automated tooling.
- Keep replicas in the same region as primary for synchronous mode; cross-region for async.

**Don'ts:**
- Do NOT assume replicas have zero lag — your app must handle stale reads.
- Do NOT write to replicas directly (unless it's a writable replica by design).
- Do NOT use replicas for real-time collaborative editing (lag causes conflicts).

---

## 6. Load Balancing & Auto-Scaling

### Load Balancer Types

| Type | Use Case | Examples |
|------|----------|----------|
| **Layer 4 (TCP)** | High performance, simple routing | HAProxy, AWS NLB, Envoy |
| **Layer 7 (HTTP)** | Content-based routing, SSL termination | NGINX, AWS ALB, Traefik |
| **Global (DNS)** | Geographic routing, failover | Cloudflare, AWS Route 53, NS1 |

### Auto-Scaling Strategies

| Metric | Scale Up When | Scale Down When |
|--------|--------------|-----------------|
| CPU | > 70% for 2 minutes | < 30% for 10 minutes |
| Memory | > 80% for 2 minutes | < 40% for 10 minutes |
| Request Queue Depth | > 100 pending | < 20 pending |
| Response Time p95 | > 500ms for 3 minutes | < 200ms for 10 minutes |
| Custom Business | Orders/min > threshold | Orders/min < threshold |

**Do's:**
- Use cooldown periods (5 min) to prevent thrashing.
- Scale based on business metrics, not just CPU.
- Pre-warm instances before adding to load balancer.
- Implement graceful shutdown (finish in-flight requests before terminating).

**Don'ts:**
- Do NOT scale based on CPU alone — memory leaks show up as memory pressure, not CPU.
- Do NOT scale down too aggressively — scale-down should be slower than scale-up.
- Do NOT forget to drain connections before instance termination.

---

## 7. Disaster Recovery & Backup Strategy

### Recovery Objectives

| Metric | Definition | Enterprise Target |
|--------|-----------|-------------------|
| **RPO** (Recovery Point Objective) | Max data loss acceptable | < 5 minutes |
| **RTO** (Recovery Time Objective) | Max downtime acceptable | < 1 hour |
| **RLO** (Recovery Location Objective) | Where you recover to | Multi-region |

### Backup Layers

| Layer | Frequency | Retention | Method |
|-------|-----------|-----------|--------|
| Database | Continuous + hourly snapshots | 30 days | WAL archiving + pg_basebackup |
| File storage | Daily | 90 days | Cross-region replication |
| Configuration | On every change | Forever | Git + infrastructure-as-code |
| Application code | On every deploy | Forever | Git tags + container registries |

**Do's:**
- Test restore procedures monthly — untested backups are Schrödinger's backups.
- Encrypt backups at rest and in transit.
- Store backups in a different region from primary.
- Document runbooks for each failure scenario.
- Practice chaos engineering (randomly terminate instances).

**Don'ts:**
- Do NOT rely on cloud provider "automated backups" as your only backup.
- Do NOT store backups in the same AWS account as production.
- Do NOT forget to backup edge configurations (CDN rules, WAF policies).

---

## 8. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Connection pooler | ❌ | ✅ | ✅ | ✅ |
| Database rate limiting | ❌ | ❌ | ✅ | ✅ |
| Application rate limiting | ❌ | ✅ | ✅ | ✅ |
| Health check endpoints | ❌ | ⚠️ Basic | ✅ | ✅ |
| CDN for static assets | ❌ | ✅ | ✅ | ✅ |
| CDN for API caching | ❌ | ❌ | ⚠️ | ✅ |
| Read replicas | ❌ | ❌ | ✅ | ✅ |
| Auto-scaling | ❌ | ⚠️ | ✅ | ✅ |
| Multi-region deployment | ❌ | ❌ | ❌ | ✅ |
| Chaos engineering | ❌ | ❌ | ❌ | ✅ |
| RPO < 5 min / RTO < 1 hr | ❌ | ❌ | ⚠️ | ✅ |

---

*Sources: Medium/PostgreSQL Connection Pooling Guide, PkgPulse PgBouncer vs pgcat vs Supavisor, CISA Infrastructure Resilience 2025, Cloudflare Architecture Blog, AWS SaaS Architecture Patterns, FADOS V4 SaaSArchitect + DebugDeep personas.*
