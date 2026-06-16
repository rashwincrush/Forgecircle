# Layer 5: Observability & SLA Commitment Layer

**Enterprise Readiness Score Weight:** 9/100
**Primary Personas:** @DebugDeep, @SaaSArchitect, @QAEngineer
**Date:** 2026-06-15
**Scope:** Monitoring, logging, tracing, SLAs, SLOs, status pages, incident response

---

## 1. The Three Pillars of Observability

Observability is not "having dashboards." It is the ability to answer unknown-unknowns about your system's behavior.

### 1.1 Metrics (The What)

Time-series data about system behavior:
- Request rate: `http_requests_total{method="GET",status="200"}`
- Error rate: `http_errors_total{status=~"5.."}`
- Latency: `http_request_duration_seconds_bucket{le="0.5"}`
- Resource utilization: `cpu_usage_percent`, `memory_usage_bytes`
- Business metrics: `orders_created_total`, `payment_success_rate`

**Key Metric Types:**
| Type | Use Case | Example |
|------|----------|---------|
| Counter | Things that only increase | Total requests, errors |
| Gauge | Things that go up and down | Queue depth, temperature, active connections |
| Histogram | Distribution of values | Request duration, payload size |
| Summary | Pre-computed quantiles | p95 latency, p99 latency |

**The RED Method (for services):**
- **Rate:** Requests per second
- **Errors:** Error rate per second
- **Duration:** Distribution of request latencies

**The USE Method (for resources):**
- **Utilization:** Percent of resource busy
- **Saturation:** Queue length / work queued
- **Errors:** Count of errors

---

### 1.2 Logs (The Why)

Structured, timestamped records of discrete events.

**Structured Log Format (JSON):**
```json
{
  "timestamp": "2025-06-15T09:23:17.342Z",
  "level": "ERROR",
  "service": "api-gateway",
  "trace_id": "trace_8f3a9b2c1d4e",
  "span_id": "span_a1b2c3d4",
  "message": "Database connection timeout",
  "error": {
    "type": "ConnectionTimeout",
    "code": "DB_CONN_TIMEOUT",
    "detail": "Failed to acquire connection from pool after 5000ms"
  },
  "context": {
    "user_id": "usr_12345",
    "tenant_id": "ten_abc123",
    "endpoint": "POST /api/v2/orders",
    "duration_ms": 5003,
    "pool_size": 25,
    "pool_active": 25,
    "pool_waiting": 47
  }
}
```

**Log Levels for Production:**
| Level | When to Use | Retention |
|-------|------------|-----------|
| DEBUG | Local development only | 0 days (never in prod) |
| INFO | Normal operations | 7-30 days |
| WARN | Unexpected but handled | 30-90 days |
| ERROR | Failed operations requiring attention | 90-365 days |
| FATAL | System crash, data corruption | 1-7 years |

**Do's:**
- Always use structured logs (JSON) — don't parse strings.
- Include `trace_id` in every log line for request correlation.
- Add `tenant_id` and `user_id` to every log for multi-tenant debugging.
- Sample DEBUG logs at 1% in production if absolutely needed.
- Centralize logs (Datadog, Splunk, ELK, Grafana Loki, CloudWatch).

**Don'ts:**
- Do NOT log PII (passwords, tokens, credit cards, health data) without masking.
- Do NOT log inside tight loops at INFO level — you'll flood the system.
- Do NOT use `console.log` in production — use a structured logger.
- Do NOT ignore log cardinality explosion (unique values per label).

---

### 1.3 Traces (The Where)

Distributed traces follow a request across service boundaries.

**Trace Structure:**
```
Trace: trace_8f3a9b2c1d4e (represents one user request)
  ├─ Span: api-gateway (500ms)
  │   ├─ Span: auth-service (45ms)
  │   ├─ Span: database-query (12ms)
  │   │   ├─ Span: connection-pool-acquire (2ms)
  │   │   └─ Span: query-execution (8ms)
  │   ├─ Span: external-api-call (200ms)
  │   └─ Span: cache-lookup (3ms)
  └─ Span: background-job (1500ms)
```

**OpenTelemetry (OTel) — The Industry Standard:**
- Vendor-neutral instrumentation.
- Automatic instrumentation for most frameworks.
- Exporters for Jaeger, Zipkin, Datadog, New Relic, Honeycomb.

**Critical Spans to Instrument:**
- Every HTTP/API request
- Every database query
- Every external API call
- Every queue job processing
- Every cache hit/miss

**Do's:**
- Propagate `traceparent` header across all service boundaries.
- Add business-level span tags (tenant_id, user_id, feature_flag).
- Set span error status on exceptions.
- Sample traces: 100% for errors, 1-10% for successes.

**Don'ts:**
- Do NOT trace health check endpoints — noise.
- Do NOT create spans for every function call — overhead matters.
- Do NOT forget to close spans in error paths (leaked spans = broken traces).

---

## 2. SLA / SLO / SLI Framework

### Definitions

| Term | Definition | Who Sets It |
|------|-----------|-------------|
| **SLI** (Service Level Indicator) | A measurable metric | Engineering |
| **SLO** (Service Level Objective) | Target value for an SLI | Engineering + Product |
| **SLA** (Service Level Agreement) | Contractual commitment with penalties | Business + Legal |

**Example:**
- SLI: "HTTP request latency for API endpoints"
- SLO: "p95 latency < 200ms over a 30-day window"
- SLA: "If p95 latency exceeds 200ms for > 1% of requests in a month, customer receives 10% service credit"

### Common Enterprise SLAs

| Tier | Uptime SLA | Response Time | Support Hours | Monthly Cost |
|------|-----------|-------------|---------------|--------------|
| Free / Trial | None | Best effort | Community | $0 |
| Starter | 99.5% (43.8h downtime/year) | < 4 hours | Business hours | ~$50-500 |
| Professional | 99.9% (8.76h downtime/year) | < 1 hour | Business hours | ~$500-5K |
| Enterprise | 99.95% (4.38h downtime/year) | < 30 minutes | 24/5 | ~$5K-50K |
| Mission Critical | 99.99% (52.6m downtime/year) | < 15 minutes | 24/7/365 | ~$50K+ |

### SLA Math: The Error Budget

An SLA is not just a target — it's a **budget**.

```
99.9% SLA = 0.1% error budget = 43.8 minutes of downtime per month

If you burn 30 minutes in week 1:
  → Freeze non-critical deploys
  → Prioritize reliability work
  → No feature launches until budget recovers
```

**Do's:**
- Set SLOs stricter than SLAs (e.g., 99.95% internal target for 99.9% SLA).
- Calculate error budgets weekly.
- Automate deployment freezes when error budget is exhausted.
- Publish historical SLA achievement on your status page.

**Don'ts:**
- Do NOT promise 99.999% (5 nines) unless you have:
  - Multi-region active-active architecture
  - 24/7 NOC/SOC
  - Automated failover < 30 seconds
  - Redundant everything
- Do NOT count planned maintenance against uptime without explicit windows.
- Do NOT ignore "degraded" performance — slow is down.

---

## 3. Status Pages & Incident Communication

### Status Page Requirements

Enterprise customers expect transparency:

**Public Status Page:**
- Real-time system health (green/yellow/red per component)
- Historical uptime graphs (30/90/365 days)
- Incident history with post-mortems
- RSS/Atom feed for incident updates
- Subscribe by email/SMS/Slack/Webhook

**Components to Monitor:**
```
YourApp Status
├── API (REST/GraphQL)
├── Web Application
├── Authentication / SSO
├── Webhook Delivery
├── File Uploads / Storage
├── Search
├── Real-time (WebSockets / SSE)
└── Third-party Integrations
```

### Incident Communication Template

```
[Identified] Service Degradation — API Latency Elevated

Status: Investigating
Impact: API p95 latency elevated to 800ms (normal: 150ms)
Scope: All regions
Start Time: 2025-06-15 09:15 UTC
Updates:
  09:15 UTC — Monitoring alerts triggered
  09:23 UTC — On-call engineer paged
  09:45 UTC — Root cause identified: database connection pool exhaustion
  10:05 UTC — Mitigation deployed: pool size increased, replica traffic shifted
  10:30 UTC — Latency returned to normal. Monitoring continues.

Next Update: 11:00 UTC or upon significant change
```

**Do's:**
- Communicate early and often — even if you don't know the root cause yet.
- Use consistent severity levels: Sev1 (outage), Sev2 (degradation), Sev3 (minor).
- Publish post-mortems within 48 hours of resolution.
- Include "What happened," "Why it happened," "How we fixed it," "What we're doing to prevent recurrence."

**Don'ts:**
- Do NOT downplay severity to avoid SLA penalties.
- Do NOT go silent during an incident.
- Do NOT blame third parties without evidence.
- Do NOT skip post-mortems for "small" incidents.

---

## 4. Alerting: Signal vs. Noise

### Alerting Principles

**The Golden Rule:** Every alert must be actionable. If an alert fires and the on-call engineer does nothing, the alert is broken.

**Alert Severity Matrix:**
| Severity | Response Time | Channel | Example |
|----------|--------------|---------|---------|
| P0 (Critical) | < 5 minutes | Page/SMS/Call | Database primary down, 500 errors > 10% |
| P1 (High) | < 15 minutes | Slack + Page | Error rate > 1%, latency p99 > 2s |
| P2 (Medium) | < 1 hour | Slack only | Disk space > 80%, replica lag > 10s |
| P3 (Low) | Next business day | Email digest | SSL cert expires in 30 days |

**Alert Fatigue Prevention:**
- Require 2+ signals to page (e.g., latency + error rate, not just one metric).
- Implement alert grouping: if 50 servers alert, send 1 grouped notification.
- Use runbook links in every alert: "If you see this, do X, then Y."
- Review and tune alerts monthly — remove noisy ones.

**Do's:**
- Page on symptoms (user-facing impact), not causes (disk full — but is it impacting users?).
- Include runbook links, dashboards, and recent deploys in alert context.
- Use different on-call rotations for business hours vs. after-hours.
- Practice alert response with game days.

**Don'ts:**
- Do NOT alert on CPU usage alone — high CPU with no user impact is fine.
- Do NOT page for single request failures — threshold should be % of traffic.
- Do NOT send P0 alerts to Slack — they need paging channels.

---

## 5. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Application error tracking (Sentry) | ✅ | ✅ | ✅ | ✅ |
| Structured logging | ❌ | ✅ | ✅ | ✅ |
| Centralized log aggregation | ❌ | ⚠️ | ✅ | ✅ |
| Metrics collection (Prometheus/CloudWatch) | ❌ | ✅ | ✅ | ✅ |
| Distributed tracing | ❌ | ❌ | ✅ | ✅ |
| Custom dashboards | ❌ | ✅ | ✅ | ✅ |
| Public status page | ❌ | ❌ | ✅ | ✅ |
| Defined SLOs | ❌ | ❌ | ✅ | ✅ |
| Published SLA with credits | ❌ | ❌ | ❌ | ✅ |
| Error budget tracking | ❌ | ❌ | ❌ | ✅ |
| 24/7 on-call rotation | ❌ | ❌ | ⚠️ | ✅ |
| Game days / chaos engineering | ❌ | ❌ | ❌ | ✅ |

---

*Sources: Uptrace SLA/SLO Monitoring Guide, Splunk SLO Management, JustAfterMidnight SaaS SLA Templates, EnterpriseReady.io SLA & Support, Google Cloud Observability SLA, FADOS V4 DebugDeep persona.*
