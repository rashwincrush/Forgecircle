# Multi-Tenancy Architecture

**Status:** Foundation Deployed — Single-Tenant Mode Active  
**Target:** Row-Based Multi-Tenancy (Shared Infrastructure, Isolated Data)  
**Date:** 2026-06-16  

---

## Current State (Single-Tenant)

The platform currently operates in **single-tenant mode**: one deployment serves one institution. All users belong to the `default` tenant (`00000000-0000-0000-0000-000000000001`).

## Target State (Multi-Tenant)

One deployment serves multiple universities. Each university is a **tenant** with:
- Their own branding (logo, colors)
- Their own feature flag overrides
- Their own user base (isolated by RLS)
- Their own domain routing

## Tenant Isolation Model

```
┌─────────────────────────────────────────────────┐
│                   Shared Infrastructure          │
│  ┌─────────────────────────────────────────┐    │
│  │         Supabase PostgreSQL             │    │
│  │                                         │    │
│  │  Tenant A (MIT)    Tenant B (Harvard)   │    │
│  │  ┌───────────┐    ┌───────────┐        │    │
│  │  │ profiles  │    │ profiles  │        │    │
│  │  │ messages  │    │ messages  │        │    │
│  │  │ events    │    │ events    │        │    │
│  │  └───────────┘    └───────────┘        │    │
│  │       RLS isolates by tenant_id         │    │
│  └─────────────────────────────────────────┘    │
└─────────────────────────────────────────────────┘
```

## Migration Path: Single → Multi-Tenant

### Phase 1 (Current): Foundation ✅
- `tenants` table created
- `tenant_feature_flags` table created  
- `tenant_memberships` table created
- `get_tenant_feature_flags()` RPC created
- `useTenantConfig()` hook created
- Default tenant seeded

### Phase 2: Add tenant_id to Core Tables
When a second tenant is onboarded:
```sql
ALTER TABLE public.profiles ADD COLUMN tenant_id uuid REFERENCES public.tenants(id);
ALTER TABLE public.events ADD COLUMN tenant_id uuid REFERENCES public.tenants(id);
ALTER TABLE public.dm_threads ADD COLUMN tenant_id uuid REFERENCES public.tenants(id);
-- Update RLS policies to filter by tenant_id
```

### Phase 3: Domain Routing
- Add subdomain routing: `mit.platform.com`, `harvard.platform.com`
- Tenant resolution via `sso_provider_configs.domain_hint`
- Tenant context stored in React context for the session

### Phase 4: Tenant Admin Console
- Per-tenant admin panel with branding controls
- Feature flag toggle UI for tenant admins
- Usage metrics per tenant (for billing)

## Plan Limits

| Plan | Users | Modules | SSO | Support |
|------|-------|---------|-----|---------|
| **Starter** | 500 | Core only | Google OAuth | Email |
| **Growth** | 5,000 | All modules | Google + Azure | Priority |
| **Enterprise** | Unlimited | All + custom | SAML/SCIM | Dedicated CSM |

---

*Tables: `tenants`, `tenant_feature_flags`, `tenant_memberships`*  
*Hook: `frontend/src/hooks/useTenantConfig.js`*
