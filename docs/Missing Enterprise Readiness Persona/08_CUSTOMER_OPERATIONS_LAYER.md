# Layer 8: Customer Operations & Tenant Management Layer

**Enterprise Readiness Score Weight:** 8/100
**Primary Personas:** @ProductManager, @SaaSArchitect, @PricingArchitect
**Date:** 2026-06-15
**Scope:** Feature flags, usage metering, billing integration, white-labeling, tenant admin console

---

## 1. Feature Flags: Not Just for Release Management

In enterprise SaaS, feature flags are **entitlements** — they determine what each customer can access based on their contract.

### Types of Feature Flags

| Type | Purpose | Example |
|------|---------|---------|
| **Release flags** | Gradual rollout, kill switches | New UI for 10% of users |
| **Operational flags** | Circuit breakers, throttling | Disable expensive search if load is high |
| **Entitlement flags** | Plan-gated features | Advanced analytics only on Enterprise plan |
| **Tenant flags** | Customer-specific customization | Tenant A gets beta feature, Tenant B doesn't |
| **Permission flags** | Role-gated capabilities | Admin sees export button, user doesn't |

### Enterprise Feature Flag Requirements

**Per-Tenant Configuration:**
```json
{
  "tenant_id": "ten_acme_corp",
  "plan": "enterprise",
  "features": {
    "advanced_analytics": true,
    "sso_enabled": true,
    "scim_provisioning": true,
    "white_label": true,
    "custom_integrations": true,
    "max_users": 5000,
    "max_storage_gb": 1000,
    "max_projects": 100,
    "api_rate_limit": 10000,
    "support_tier": "dedicated_csm",
    "retention_days": 2555
  },
  "effective_from": "2025-01-01T00:00:00Z",
  "effective_until": "2026-01-01T00:00:00Z",
  "contract_id": "cont_2025_001"
}
```

### Feature Flag Architecture

**Option A: Database-Driven (Simple)**
```sql
CREATE TABLE feature_flags (
    tenant_id UUID NOT NULL,
    flag_name TEXT NOT NULL,
    flag_value JSONB NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by TEXT NOT NULL,
    PRIMARY KEY (tenant_id, flag_name)
);

-- Cache aggressively in Redis with TTL = 5 minutes
-- Refresh on every flag change via pub/sub
```

**Option B: Purpose-Built Platform**
- **LaunchDarkly:** Full-featured, expensive at scale.
- **Unleash:** Open source, self-hosted.
- **Flagsmith:** Open source, good for entitlements.
- **ConfigCat:** Lightweight, good pricing.
- **Bucket:** B2B-focused, good for per-customer targeting.

**Decision Matrix:**
| Factor | Database | LaunchDarkly | Unleash |
|--------|----------|--------------|---------|
| Cost | Free | $$$ | Free (self-hosted) |
| Setup time | 1 day | 1 week | 2-3 days |
| Per-tenant targeting | Custom build | Native | Native |
| Audit trail | Custom build | Built-in | Built-in |
| A/B testing | No | Yes | Yes |
| Real-time updates | No (polling) | Yes (SSE) | Yes (SSE) |

### Feature Flag Enforcement Layers

A feature must be gated at EVERY layer:
```
1. UI Layer: Button hidden if flag = false
2. Route Layer: Navigation item removed if flag = false
3. API Gateway: Request rejected if flag = false
4. Service Layer: Business logic skipped if flag = false
5. Database Layer: RLS policy blocks if flag = false
```

**Do's:**
- Gate features at the API layer, not just the UI — API consumers bypass UI.
- Cache flag evaluations per request to avoid N+1 queries.
- Log every flag change with before/after values and who changed it.
- Support flag override for specific users (beta testers, support staff).

**Don'ts:**
- Do NOT use feature flags for security decisions (use RBAC for that).
- Do NOT forget to clean up old flags — flag debt is real.
- Do NOT evaluate flags synchronously on external API calls — cache them.

---

## 2. Usage Metering & Billing Integration

### Why Usage Metering Matters

Enterprise customers want:
- **Transparency:** "Show me exactly what I'm paying for."
- **Predictability:** "Warn me before I hit my limit."
- **Flexibility:** "Let me buy more capacity mid-month."

### Metering Dimensions

| Dimension | Example Metrics | Billing Model |
|-----------|---------------|---------------|
| **Users** | Active users, seats, admin count | Per-seat ($50/user/month) |
| **Storage** | GB used, documents stored, file size | Per-GB ($0.10/GB/month) |
| **API calls** | Requests/month, webhook deliveries | Per-1K requests ($5/1K) |
| **Compute** | Background job minutes, report generation time | Per-minute ($0.05/min) |
| **Data transfer** | Egress bandwidth, import volume | Per-GB ($0.05/GB) |
| **Features** | Advanced reports, custom integrations, AI usage | Feature add-ons |

### Metering Implementation Patterns

**Pattern A: Event Stream**
```javascript
// Every billable action emits an event
function createProject(user, project) {
    const project = db.projects.create({ ... });
    
    // Emit metering event
    metering.emit({
        tenant_id: user.tenant_id,
        event_type: 'project.created',
        quantity: 1,
        timestamp: new Date()
    });
    
    return project;
}

// Background job aggregates hourly
// Billing system (Stripe, Chargebee, Paddle) reads aggregates
```

**Pattern B: Counter Table**
```sql
CREATE TABLE usage_counters (
    tenant_id UUID NOT NULL,
    metric_name TEXT NOT NULL,
    period TEXT NOT NULL,  -- '2025-06'
    value BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (tenant_id, metric_name, period)
);

-- Increment with atomic operation
UPDATE usage_counters 
SET value = value + 1, updated_at = NOW()
WHERE tenant_id = $1 AND metric_name = 'api_requests' AND period = '2025-06';
```

**Pattern C: Third-Party Metering**
- **Metronome:** Purpose-built usage-based billing.
- **Stripe Billing Meter:** Native Stripe integration.
- **Orb:** Usage-based billing with price plans.
- **Amberflo:** Real-time usage metering.

### Billing Integration Architecture

```
Your App → Metering Service → Aggregation Pipeline → Billing Provider → Invoice Generation
                ↓
         Real-time Dashboard (customer sees usage)
                ↓
         Alerting ("80% of quota used")
```

**Do's:**
- Meter events asynchronously — don't slow down user requests.
- Provide real-time usage dashboards to enterprise admins.
- Send alerts at 80%, 95%, and 100% of quota.
- Support "true-up" billing for overages.
- Allow grace periods before hard enforcement.

**Don'ts:**
- Do NOT bill on estimates — always use actual metered data.
- Do NOT surprise customers with overage invoices.
- Do NOT forget to handle timezone boundaries for monthly quotas.
- Do NOT meter health checks, webhook retries, or internal system calls.

---

## 3. White-Labeling & Customization

### What Enterprises Want to Customize

| Element | Customization Depth | Implementation Complexity |
|---------|--------------------|--------------------------|
| **Logo** | Replace your logo with theirs | Low (image upload + URL) |
| **Colors** | Primary, secondary, accent colors | Low (CSS variables / theme object) |
| **Domain** | app.theircompany.com instead of yourapp.com | Medium (DNS + SSL + routing) |
| **Email sender** | emails from @theircompany.com | Medium (SPF, DKIM, DMARC setup) |
| **Login page** | Branded login with their colors/logo | Medium (themeable auth page) |
| **Email templates** | Custom welcome, notification emails | Medium (template engine + per-tenant storage) |
| **Terms of Service** | Their legal terms, not yours | Low (per-tenant legal doc URL) |
| **Help center / docs** | Custom help articles, support contact | Medium (CMS per tenant) |
| **Navigation** | Hide/show menu items based on their needs | Medium (configurable nav schema) |
| **Dashboard widgets** | Custom KPIs, their data sources | High (widget framework + custom integrations) |

### White-Label Architecture

```sql
CREATE TABLE tenant_themes (
    tenant_id UUID PRIMARY KEY,
    -- Branding
    logo_url TEXT,
    favicon_url TEXT,
    primary_color TEXT DEFAULT '#3B82F6',
    secondary_color TEXT DEFAULT '#1E40AF',
    accent_color TEXT DEFAULT '#F59E0B',
    font_family TEXT DEFAULT 'Inter',
    -- Domain
    custom_domain TEXT UNIQUE,
    domain_verified BOOLEAN DEFAULT false,
    ssl_certificate_id TEXT,
    -- Email
    email_from_name TEXT,
    email_from_address TEXT,
    email_reply_to TEXT,
    -- Legal
    terms_of_service_url TEXT,
    privacy_policy_url TEXT,
    -- Feature overrides
    hide_powered_by BOOLEAN DEFAULT false,
    custom_css TEXT,
    custom_js TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
```

**Do's:**
- Store theme configuration per tenant, never hardcode.
- Validate custom domains with DNS TXT records before activation.
- Provide a live preview of branding changes before saving.
- Use CSS custom properties (variables) for easy theming.
- Support dark mode override if the tenant wants it.

**Don'ts:**
- Do NOT allow custom JavaScript without strict CSP and sandboxing — XSS risk.
- Do NOT serve tenant assets from your main domain without subpath isolation.
- Do NOT forget to renew SSL certificates for custom domains automatically.
- Do NOT allow custom domains on the free tier — it's an enterprise feature.

---

## 4. Tenant Admin Console

Enterprise admins need self-service control:

### Required Admin Console Pages

| Page | Capabilities |
|------|-------------|
| **Members** | Invite, remove, change roles, deactivate, view last login |
| **Groups/Teams** | Create departments, assign members, set permissions |
| **Security** | SSO config, SCIM provisioning, API keys, audit log export |
| **Billing** | View invoices, update payment method, change plan, usage breakdown |
| **Integrations** | Connect Slack, Teams, Salesforce, webhooks |
| **Notifications** | Configure email preferences, digest frequency, alert thresholds |
| **Data** | Export tenant data, request data deletion, configure retention |
| **Branding** | Upload logo, set colors, configure custom domain |
| **Support** | Submit tickets, view status, access knowledge base |

### API Parity Rule

Every UI action in the admin console must have a corresponding API endpoint:
```
UI: Click "Invite Member" 
  → POST /api/v1/tenants/{tenant_id}/members
  
UI: Change plan
  → PUT /api/v1/tenants/{tenant_id}/subscription
  
This enables:
  - Automation scripts
  - Terraform/provider integrations
  - Bulk operations
```

**Do's:**
- Make the admin console responsive and fast — enterprise admins use it daily.
- Provide bulk actions (bulk invite, bulk role change, bulk export).
- Show audit trail for every admin action in the console.
- Allow admins to impersonate users for support (with logging and approval).

**Don'ts:**
- Do NOT require enterprise admins to contact support for basic operations.
- Do NOT show super-admin or cross-tenant controls in tenant admin console.
- Do NOT allow tenant admins to see billing details of other tenants.

---

## 5. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Feature flags (release management) | ❌ | ✅ | ✅ | ✅ |
| Feature flags (entitlements) | ❌ | ❌ | ✅ | ✅ |
| Per-tenant feature configuration | ❌ | ❌ | ✅ | ✅ |
| Usage metering | ❌ | ❌ | ⚠️ | ✅ |
| Usage-based billing | ❌ | ❌ | ❌ | ✅ |
| Real-time usage dashboards | ❌ | ❌ | ❌ | ✅ |
| White-label (colors + logo) | ❌ | ❌ | ✅ | ✅ |
| White-label (custom domain) | ❌ | ❌ | ❌ | ✅ |
| Tenant admin console | ❌ | ❌ | ⚠️ | ✅ |
| Management API parity | ❌ | ❌ | ❌ | ✅ |

---

*Sources: LaunchDarkly Entitlements Blog, WorkOS Feature Flag Providers 2025, DesignRevision Feature Flags Best Practices, Propelius SaaS Release Management, EnterpriseReady.io Teams & Admin, Stripe Billing Meter Docs, FADOS V4 ProductManager + PricingArchitect personas.*
