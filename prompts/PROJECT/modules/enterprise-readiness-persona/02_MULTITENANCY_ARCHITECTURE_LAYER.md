# Layer 2: Multi-Tenancy & Deployment Architecture Layer

**Enterprise Readiness Score Weight:** 12/100 (non-negotiable for B2B)
**Primary Personas:** @SaaSArchitect, @DatabaseRLS, @FounderCTO
**Date:** 2026-06-15
**Scope:** Tech-agnostic multi-tenancy patterns, data isolation, and deployment flexibility

---

## 1. Why Enterprises Care About Tenancy

An enterprise customer evaluating your SaaS asks three critical questions:

1. **"Will my data mix with my competitor's data?"** (Logical isolation concern)
2. **"Can you deploy in our AWS account / our region / our private cloud?"** (Deployment flexibility)
3. **"If another tenant has a traffic spike, will it slow us down?"** (Noisy neighbor concern)

If your architecture cannot answer these with evidence, you lose the deal.

---

## 2. Tenancy Models: The Spectrum

### 2.1 Shared Everything (Multi-Tenant Shared)

**Architecture:** One database, one app deployment. All tenants share compute and storage. Tenant identified by a `tenant_id` column on every table.

**Best for:** Early-stage SaaS, consumer apps, cost-sensitive products.

**Pros:**
- Lowest infrastructure cost
- Single deployment pipeline
- Easiest maintenance and updates
- Best resource utilization (no idle capacity)

**Cons:**
- Noisy neighbor risk (one tenant's query can slow others)
- Harder compliance story (data physically co-mingled)
- Complex backup/restore per tenant
- Tenant data export requires careful filtering
- Single database schema change affects all tenants simultaneously

**Implementation Pattern:**
```sql
-- Every table has tenant_id
CREATE TABLE projects (
    id UUID PRIMARY KEY,
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Every query filtered by tenant_id
SELECT * FROM projects WHERE tenant_id = current_tenant_id();

-- RLS policy (PostgreSQL example)
CREATE POLICY tenant_isolation ON projects
    USING (tenant_id = current_setting('app.current_tenant')::UUID);
```

**Do's:**
- Add `tenant_id` to EVERY table — no exceptions.
- Enforce tenant filtering at the database layer (RLS, triggers, or middleware).
- Index `tenant_id` on every table — it's the most queried column.
- Use query plan analysis to catch cross-tenant queries.
- Implement per-tenant rate limits at the application gateway.

**Don'ts:**
- Do NOT rely on application-layer filtering alone — developers will forget.
- Do NOT allow `SELECT *` without `tenant_id` filter in any API endpoint.
- Do NOT store tenant-specific files in shared buckets without path isolation.
- Do NOT run tenant-specific migrations that could lock the whole database.

---

### 2.2 Shared Database, Separate Schema (Schema-per-Tenant)

**Architecture:** One PostgreSQL database, but each tenant gets their own schema. Tables are replicated per schema.

**Best for:** Applications where tenants need schema customization, mid-market B2B.

**Pros:**
- Stronger logical isolation than shared tables
- Tenant-specific schema migrations possible
- Easier per-tenant backup (pg_dump specific schema)
- Can offer tenant-specific extensions or custom fields

**Cons:**
- Schema proliferation overhead (1000 tenants = 1000 schemas)
- Connection pooling more complex (search_path management)
- Shared resource limits still apply (CPU, memory, connections)
- Harder to run cross-tenant analytics or admin queries

**Implementation Pattern:**
```sql
-- Create schema for tenant
CREATE SCHEMA tenant_acme_corp;

-- Set search path per connection
SET search_path TO tenant_acme_corp, public;

-- Now queries operate on tenant-specific tables
SELECT * FROM projects; -- resolves to tenant_acme_corp.projects
```

**Do's:**
- Use connection pooling with `search_path` per connection.
- Keep a `public` schema for shared reference data (plans, feature matrices).
- Automate schema creation on tenant signup.
- Run migrations across all schemas in parallel batches.

**Don'ts:**
- Do NOT exceed PostgreSQL's max schema limit (~32K schemas theoretical, but practical limit much lower).
- Do NOT forget to reset `search_path` between connections in a pool.
- Do NOT store superuser credentials in application config.

---

### 2.3 Database-per-Tenant (Physical Isolation)

**Architecture:** Each tenant gets their own database instance or logical database.

**Best for:** Regulated industries (healthcare, finance), enterprise customers demanding data residency.

**Pros:**
- True data isolation — no possibility of cross-tenant leakage
- Independent scaling per tenant
- Tenant can have their own backup schedule
- Easier compliance story ("your data is in your own database")
- Can migrate a single tenant to a dedicated server without affecting others

**Cons:**
- Highest infrastructure cost
- Connection management complexity (connection pool per database)
- Schema migration explosion (must run on N databases)
- Cross-tenant analytics requires aggregation pipeline
- Operational overhead scales with tenant count

**Implementation Pattern:**
```
-- Tenant signup creates a new database
CREATE DATABASE tenant_acme_corp;
-- Run all migrations on tenant_acme_corp
-- App routes connections based on tenant subdomain
```

**Do's:**
- Use a connection pooler (PgBouncer, pgcat) per database or cluster.
- Automate migration runs with a job queue (Celery, Bull, pg_cron).
- Implement a "control plane" database that tracks tenant → database mapping.
- Monitor per-database connection usage.

**Don'ts:**
- Do NOT create thousands of databases on one server — connection limits will choke.
- Do NOT hardcode database names — use a registry/lookup table.
- Do NOT forget to test your migration runner at scale (1000 databases x 50 migrations = 50,000 operations).

---

### 2.4 Hybrid Model (The Enterprise Sweet Spot)

**Architecture:** Most tenants on shared-everything (cost efficiency). High-value or regulated tenants on dedicated instances (isolation guarantee).

**Best for:** SaaS scaling from mid-market to enterprise.

**How it works:**
- Default signup: shared-everything tenant
- Enterprise plan upgrade: migrate to schema-per-tenant or database-per-tenant
- Control plane tracks deployment type per tenant
- Application code is deployment-type agnostic (same API, different connection string)

**Migration Path:**
```
Shared Tenant → Schema Tenant:
1. Create new schema
2. pg_dump --schema=shared | sed to replace tenant_id filter
3. Run migration to copy data into new schema
4. Update control plane: tenant now routes to schema
5. Delete old shared rows (soft delete first, hard delete after validation)

Schema Tenant → Database Tenant:
1. Create new database
2. pg_dump --schema=tenant_xxx → pg_restore to new DB
3. Update control plane
4. Validate data integrity (row counts, checksums)
```

---

## 3. The Control Plane Pattern

Every multi-tenant SaaS needs a **Control Plane** — a single source of truth for tenant metadata.

```sql
CREATE TABLE tenants (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    subdomain TEXT UNIQUE NOT NULL,    -- acme.yourapp.com
    deployment_type VARCHAR(20) CHECK (deployment_type IN ('shared', 'schema', 'database', 'dedicated_instance')),
    database_host TEXT,
    database_name TEXT,
    schema_name TEXT,
    region TEXT,                        -- us-east-1, eu-west-1, etc.
    plan_tier VARCHAR(20),              -- free, starter, professional, enterprise
    max_users INTEGER,
    max_storage_gb INTEGER,
    feature_flags JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false
);

-- Connection routing lookup
CREATE INDEX idx_tenants_subdomain ON tenants(subdomain);
CREATE INDEX idx_tenants_deployment ON tenants(deployment_type, region);
```

**Request Flow:**
```
Incoming Request (acme.yourapp.com/api/projects)
  → Extract subdomain: "acme"
  → Query control plane: SELECT * FROM tenants WHERE subdomain = 'acme'
  → Get deployment_type, database connection details
  → Route to correct database/schema
  → Set tenant context (RLS variable, search_path, or WHERE clause)
  → Execute query
  → Return response
```

**Do's:**
- Cache tenant metadata aggressively (Redis, in-memory) — every request needs it.
- Keep control plane on a separate, highly available database.
- Validate tenant existence before routing — return 404 for unknown subdomains.
- Include `tenant_id` in every log line for observability.

**Don'ts:**
- Do NOT query control plane database on every request without caching.
- Do NOT allow control plane and tenant data on the same database (failure domain coupling).
- Do NOT forget to handle tenant suspension/deletion at the routing layer.

---

## 4. Data Residency & Regional Deployment

Enterprise customers often require data to stay in specific jurisdictions:

| Requirement | Implementation |
|-------------|---------------|
| EU data stays in EU | Deploy EU control plane + EU tenant databases |
| India data stays in India | Mumbai or Hyderabad region deployment |
| US FedRAMP | GovCloud or Azure Government |
| China | Separate instance with local partner (ICP license required) |

**Pattern: Regional Clusters**
```
Global Control Plane (US-East-1)
  ├─ US-East Cluster (tenant databases)
  ├─ EU-West Cluster (GDPR tenants)
  ├─ AP-South Cluster (India tenants)
  └─ ...
```

**Do's:**
- Let enterprise customers select region during signup.
- Document data flow across regions (what stays, what crosses).
- Implement cross-region replication ONLY for non-PII metadata.

**Don'ts:**
- Do NOT store EU PII in US regions without Standard Contractual Clauses (SCCs).
- Do NOT promise data residency without legal review.

---

## 5. Tenant-Aware Resource Limits

| Resource | Shared Approach | Schema Approach | Database Approach |
|----------|---------------|-----------------|-------------------|
| Max connections | Global pool, per-tenant limit | Schema-level connection limit (PostgreSQL 16+) | Independent pool |
| Storage | Per-tenant quota enforcement | Per-schema size monitoring | Per-database disk limit |
| API rate limit | Middleware counter per tenant | Same | Same |
| Background jobs | Queue partition by tenant | Same | Same |
| File uploads | Path prefix per tenant | Same | Separate bucket per tenant |

---

## 6. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Single-tenant (one deployment = one customer) | ✅ | ❌ | ❌ | ❌ |
| Shared-everything multi-tenant | ❌ | ✅ | ✅ | ✅ |
| Schema-per-tenant option | ❌ | ❌ | ✅ | ✅ |
| Database-per-tenant option | ❌ | ❌ | ❌ | ✅ |
| Dedicated instance option | ❌ | ❌ | ❌ | ✅ |
| Regional deployment | ❌ | ❌ | ⚠️ | ✅ |
| Control plane registry | ❌ | ✅ | ✅ | ✅ |
| Tenant migration tooling | ❌ | ❌ | ⚠️ | ✅ |
| Cross-tenant admin queries | ❌ | ❌ | ✅ | ✅ |
| Per-tenant backups | ❌ | ❌ | ⚠️ | ✅ |

---

*Sources: AWS SaaS Architecture Fundamentals, Microsoft Azure Multi-Tenant Patterns, Clerk.com Architecture Blog, Acropolium Multi-Tenant Guide, FADOS V4 SaaSArchitect persona.*
