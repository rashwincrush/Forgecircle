# SSO / SAML Architecture

**Status:** Foundation Ready — Awaiting Supabase Enterprise Plan Activation  
**Supported Protocols:** SAML 2.0, OIDC (Google Workspace, Azure AD, Okta)  
**Date:** 2026-06-16  

---

## Overview

The platform supports enterprise SSO via Supabase Auth's native SAML 2.0 and OAuth2/OIDC integrations.

```
University IT (IdP)          Supabase Auth (SP)         Platform App
      │                            │                          │
      │   SAML AuthnRequest        │                          │
      │ ◄──────────────────────── │ ◄── signInWithSSO() ─── │
      │                            │                          │
      │   SAMLResponse (Assertion) │                          │
      │ ──────────────────────────►│                          │
      │                            │  JWT + session           │
      │                            │ ─────────────────────── ►│
      │                            │                          │  /auth/callback
```

## Supported Identity Providers

| Provider | Protocol | Status | Notes |
|----------|----------|--------|-------|
| **Okta** | SAML 2.0 | Ready to configure | Most common in higher ed |
| **Azure AD** | SAML 2.0 / OIDC | Ready to configure | Microsoft 365 universities |
| **Google Workspace** | OIDC | Production-ready | `signInWithOAuth provider='google'` |
| **Shibboleth** | SAML 2.0 | Ready to configure | Common in US universities |
| **OneLogin** | SAML 2.0 | Ready to configure | |
| **ADFS** | SAML 2.0 | Ready to configure | On-prem Microsoft |

## Configuration Steps (Per University)

### Step 1: Enable in Supabase Dashboard
1. Go to Authentication → SSO Providers
2. Click "Add SSO Provider"
3. Upload IdP metadata XML or provide metadata URL
4. Note the Service Provider metadata URL (to give to university IT)

### Step 2: Configure Domain Routing
Insert into `sso_provider_configs` table:
```sql
INSERT INTO sso_provider_configs (provider_name, protocol, domain_hint, entity_id, enabled)
VALUES ('okta', 'saml2', 'university.edu', '<supabase-saml-provider-id>', true);
```

### Step 3: Test Login Flow
1. Go to `/login`
2. Enter email with university domain
3. System detects SSO requirement via `resolve_sso_provider(email)`
4. User redirected to university IdP
5. After authentication, redirected to `/auth/callback`
6. Session established, role assigned

## Role Mapping from SAML Attributes

SAML assertions can include custom attributes for role mapping:

| SAML Attribute | Platform Role |
|----------------|---------------|
| `role=alumni` | `alumni` |
| `role=student` | `student` |
| `role=staff` | `admin` |
| `role=faculty` | `alumni` (or custom) |

Role mapping is handled in `AuthContext.js` via profile `role` field.

## Security Considerations

- All SAML assertions are validated by Supabase (signature, timestamp, audience)
- SSO does NOT bypass approval workflow — users still require admin approval
- Session tokens are standard Supabase JWTs (1 hour TTL)
- IP binding is not enforced (would break mobile/VPN users)

## Activation Checklist

- [ ] Upgrade to Supabase Enterprise plan
- [ ] Configure IdP metadata in Supabase dashboard
- [ ] Set `domain_hint` in `sso_provider_configs` table
- [ ] Test with staging IdP (use Okta Developer account)
- [ ] Update Login page to show SSO option for enterprise domains
- [ ] Notify IT contacts at each university

---

*Implementation: `frontend/src/hooks/useSSOAuth.js`, `frontend/src/components/Auth/SSOLoginButton.jsx`*