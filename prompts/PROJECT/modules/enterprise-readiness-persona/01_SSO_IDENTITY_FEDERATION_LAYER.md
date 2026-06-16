# Layer 1: SSO / Identity Federation Layer

**Enterprise Readiness Score Weight:** 15/100 (non-negotiable)
**Primary Personas:** @SaaSArchitect, @SecurityAudit, @DatabaseRLS
**Date:** 2026-06-15
**Scope:** Tech-agnostic deep dive into enterprise identity integration

---

## 1. Why This Layer Is Non-Negotiable

Enterprise procurement teams have a hard rule: **no new passwords.**

If your SaaS requires an IT admin to create separate user accounts with separate passwords, you are disqualified from 80% of enterprise RFPs. Enterprise buyers need:

1. **Single Sign-On (SSO):** Users log in with their corporate credentials (Azure AD, Okta, Google Workspace, OneLogin, PingIdentity, Keycloak).
2. **Automatic User Provisioning (SCIM):** When HR offboards an employee in their IdP, that user automatically loses access to your SaaS within minutes — not days.
3. **Role Mapping:** The IdP sends group membership (e.g., "Engineering", "Finance", "Admin") and your SaaS maps those to permissions.
4. **Just-In-Time (JIT) Provisioning:** First login creates the account automatically — no manual invitation workflow.

---

## 2. Protocols: SAML vs. OIDC vs. SCIM

### 2.1 SAML 2.0 (Security Assertion Markup Language)

**Best for:** Legacy enterprises, large orgs with Microsoft-heavy stacks.

**How it works:**
- XML-based protocol. IdP sends a signed XML assertion to your Service Provider (SP).
- SP verifies signature against IdP's public certificate.
- Assertion contains: user email, name, groups/roles, session validity.

**Flow (SP-Initiated):**
```
1. User clicks "Login with SSO" on your app
2. Your app generates SAML AuthnRequest → redirects to IdP
3. IdP authenticates user (corporate login page)
4. IdP POSTs signed SAMLResponse to your ACS (Assertion Consumer Service) URL
5. Your app validates signature, extracts attributes, creates session
```

**Flow (IdP-Initiated):**
```
1. User clicks your app icon inside their corporate portal (Okta dashboard, Azure MyApps)
2. IdP POSTs SAMLResponse directly to your ACS URL
3. Your app validates and creates session
```

**Do's:**
- Validate the `InResponseTo` attribute to prevent replay attacks.
- Check `NotOnOrAfter` timestamp to reject expired assertions.
- Accept only signed assertions (reject unsigned).
- Support multiple certificates for rotation overlap.
- Store IdP metadata (endpoints, certificates) per tenant/organization.

**Don'ts:**
- Do NOT accept SAML responses over HTTP — HTTPS only.
- Do NOT trust the `NameID` alone; verify the `Issuer` matches the expected IdP.
- Do NOT hardcode one IdP metadata — enterprise customers each have their own.
- Do NOT ignore `SessionNotOnOrAfter` — respect the enterprise session timeout.

---

### 2.2 OpenID Connect (OIDC) / OAuth 2.0

**Best for:** Modern web apps, SPAs, mobile apps, startups.

**How it works:**
- Lightweight JWT-based protocol built on OAuth 2.0.
- IdP returns an ID Token (JWT) containing user claims.
- Access Token is for API authorization, ID Token is for identity.

**Flow (Authorization Code with PKCE):**
```
1. User clicks "Login with SSO"
2. Your app redirects to IdP's /authorize endpoint with:
   - client_id, redirect_uri, scope=openid email profile, state, code_challenge (PKCE)
3. IdP authenticates user → redirects back with authorization code
4. Your app POSTs code + code_verifier to IdP's /token endpoint
5. IdP returns ID Token (JWT) + Access Token + Refresh Token
6. Your app verifies JWT signature against IdP's JWKS endpoint
```

**Do's:**
- Always use PKCE (Proof Key for Code Exchange) — even for server-side apps.
- Validate `iss` (issuer), `aud` (audience = your client_id), `exp` (expiration).
- Fetch JWKS dynamically from IdP's well-known endpoint (caching allowed).
- Support `prompt=none` for silent re-authentication in iframes.
- Handle `id_token_hint` for logout flows.

**Don'ts:**
- Do NOT use Implicit flow (token in URL fragment) — deprecated, insecure.
- Do NOT accept tokens without signature verification.
- Do NOT store tokens in localStorage — use httpOnly cookies or secure storage.
- Do NOT ignore `nonce` validation — prevents replay attacks.

---

### 2.3 SCIM 2.0 (System for Cross-domain Identity Management)

**Best for:** Automated user lifecycle management.

**What it solves:**
- When an employee is hired: IdP sends SCIM POST /Users → your app creates account.
- When an employee changes departments: IdP sends SCIM PUT /Users/{id} → your app updates role.
- When an employee is terminated: IdP sends SCIM DELETE /Users/{id} → your app deactivates account.

**SCIM Endpoints You Must Implement:**
| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/Users` | POST | Create user |
| `/Users/{id}` | GET | Read user |
| `/Users/{id}` | PUT | Update user (full replacement) |
| `/Users/{id}` | PATCH | Update user (partial — preferred) |
| `/Users/{id}` | DELETE | Deactivate/delete user |
| `/Users` | GET | List users (with pagination filters) |
| `/Groups` | GET | List groups/roles |

**Do's:**
- Return proper HTTP status codes: 201 Created, 200 OK, 204 No Content, 404 Not Found.
- Support `filter` query parameter for efficient lookups.
- Use `externalId` to map your internal user ID to IdP's user ID.
- Implement PATCH for partial updates — PUT is wasteful.
- Log every SCIM operation for audit purposes.

**Don'ts:**
- Do NOT immediately hard-delete users on DELETE — deactivate first (soft delete).
- Do NOT ignore `startIndex` and `count` in list queries — pagination is required.
- Do NOT expose internal database IDs in SCIM responses — use UUIDs or `externalId`.
- Do NOT skip authentication on SCIM endpoints — they must be protected (Bearer token or mutual TLS).

---

## 3. Architecture Patterns

### Pattern A: Metadata-Driven SP (Recommended)

Each enterprise customer gets:
- A unique SSO configuration record in your database
- Fields: `saml_entity_id`, `saml_acs_url`, `saml_certificate`, `oidc_client_id`, `oidc_issuer`, `scim_bearer_token`
- Your login page detects email domain → routes to correct IdP

```sql
-- Example schema (any SQL dialect)
CREATE TABLE sso_configurations (
    id UUID PRIMARY KEY,
    organization_id UUID NOT NULL REFERENCES organizations(id),
    protocol VARCHAR(20) CHECK (protocol IN ('saml', 'oidc')),
    -- SAML fields
    idp_entity_id TEXT,
    idp_sso_url TEXT,
    idp_certificate TEXT,
    sp_entity_id TEXT,
    sp_acs_url TEXT,
    -- OIDC fields
    oidc_issuer TEXT,
    oidc_client_id TEXT,
    oidc_client_secret TEXT,
    oidc_authorization_endpoint TEXT,
    oidc_token_endpoint TEXT,
    oidc_jwks_uri TEXT,
    -- SCIM fields
    scim_enabled BOOLEAN DEFAULT false,
    scim_bearer_token_hash TEXT, -- store hashed, not plain
    scim_base_url TEXT,
    -- Metadata
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
```

### Pattern B: Third-Party Identity Broker

Instead of building SAML/OIDC yourself, use:
- **Auth0 / Okta** — full IdP-as-a-service, but expensive at scale
- **WorkOS** — purpose-built for B2B SaaS SSO/SCIM (SAML + OIDC + Directory Sync)
- **SSOJet / Frontegg / Stytch** — B2B-focused, cheaper than Auth0
- **Keycloak** — open source, self-hosted, high maintenance

**Decision Matrix:**
| Factor | Build In-House | WorkOS | Auth0 | Keycloak |
|--------|---------------|--------|-------|----------|
| Time to launch | 3-6 months | 2-4 weeks | 2-4 weeks | 1-2 months |
| Cost at 1K users | Engineering time only | ~$500/mo | ~$1,500/mo | Infrastructure only |
| SAML support | Full control | Full | Full | Full |
| SCIM support | You build it | Included | Add-on | Community plugins |
| Maintenance burden | High | Low | Low | High |
| Enterprise IdP coverage | What you test | 20+ IdPs | 20+ IdPs | Manual config |

---

## 4. Role Mapping & Attribute Parsing

Enterprises send role information differently:

| IdP | Attribute Name | Format |
|-----|---------------|--------|
| Azure AD | `http://schemas.microsoft.com/ws/2008/06/identity/claims/groups` | Group Object GUIDs |
| Okta | `groups` | String array of group names |
| Google Workspace | `groups` | Email-like group addresses |
| OneLogin | `memberOf` | DN strings |

**Your app must:**
1. Read the attribute from the SAML assertion or OIDC ID Token.
2. Map IdP group values to your internal roles.
3. Store the mapping per organization (admins configure it).

```javascript
// Example mapping configuration per organization
const groupMappings = {
  'org_abc123': {
    'a1b2c3d4-e5f6...': 'admin',      // Azure AD Group GUID
    'b2c3d4e5-f6g7...': 'manager',
    'All Employees': 'member'
  }
};
```

**Do's:**
- Allow admins to configure group-to-role mappings in your admin console.
- Support fallback: if no group matches, assign default "member" role.
- Re-evaluate roles on every login (JIT re-provisioning) — handle role demotions.

**Don'ts:**
- Do NOT hardcode group names from one customer into your codebase.
- Do NOT ignore group changes on subsequent logins — a user demoted in IdP must be demoted in your app.

---

## 5. Security Hardening

### Assertion Validation Checklist
- [ ] Signature verified against IdP certificate
- [ ] Certificate not expired
- [ ] Assertion `NotBefore` <= now < `NotOnOrAfter`
- [ ] `Recipient` matches your ACS URL exactly
- [ ] `InResponseTo` matches original AuthnRequest ID (SP-initiated only)
- [ ] `AudienceRestriction` includes your SP entity ID
- [ ] `Issuer` matches expected IdP entity ID

### Session Security
- [ ] SSO sessions shorter than or equal to IdP session lifetime
- [ ] Support SAML Single Logout (SLO) — when user logs out of IdP, they log out of your app
- [ ] Clear all local session state on logout
- [ ] Rotate session tokens on privilege change (role elevation/demotion)

### Rate Limiting & DDoS Protection
- [ ] Rate limit SSO endpoints: 10 requests/minute per IP
- [ ] Rate limit SCIM endpoints: 100 requests/minute per bearer token
- [ ] Implement CAPTCHA on repeated failed SSO attempts
- [ ] Log all SSO failures with correlation IDs

---

## 6. Implementation Roadmap

**Phase 1: Foundation (Weeks 1-2)**
- Add `organizations` table with `sso_enabled` flag
- Build domain-detection login flow
- Implement OIDC (easier than SAML — ship this first)

**Phase 2: SAML (Weeks 3-4)**
- Implement metadata endpoint
- Build SAML response parser + signature validator
- Test with at least 2 IdPs (Okta + Azure AD minimum)

**Phase 3: SCIM (Weeks 5-6)**
- Build SCIM /Users CRUD endpoints
- Implement bearer token auth for SCIM
- Test with Okta / Azure AD provisioning

**Phase 4: Hardening (Weeks 7-8)**
- Penetration test SSO flow
- Implement SLO
- Add monitoring dashboards for SSO success rates

---

## 7. Common Pitfalls

1. **Certificate Expiry:** IdP certificates expire annually. If you don't auto-refresh metadata, SSO breaks for all users at 3 AM on a Sunday.
2. **Clock Skew:** SAML assertions have 5-minute validity windows. If your server clock is 6 minutes behind the IdP, all logins fail mysteriously. Use NTP.
3. **Case Sensitivity:** `NameID` from IdP might be `John.Doe@company.com` but your DB has `john.doe@company.com`. Normalize to lowercase before lookup.
4. **Session Mismatch:** User logs out of IdP but your app session cookie lives for 7 days. Implement session polling or SLO.
5. **SCIM Deletion vs. Suspension:** When SCIM sends DELETE, don't destroy data. Deactivate the user and preserve audit history.

---

## 8. Maturity Checklist

| Capability | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|
| OAuth (Google/GitHub) | ✅ | ✅ | ✅ |
| OIDC for custom IdPs | ❌ | ✅ | ✅ |
| SAML 2.0 | ❌ | ⚠️ Partial | ✅ |
| SCIM 2.0 provisioning | ❌ | ❌ | ✅ |
| Group/role mapping | ❌ | ✅ | ✅ |
| SLO (Single Logout) | ❌ | ❌ | ✅ |
| Multiple IdPs per org | ❌ | ❌ | ✅ |
| Domain auto-detection | ❌ | ✅ | ✅ |
| SSO success monitoring | ❌ | ❌ | ✅ |

---

*Sources: SSOJet (2025), Auth0 Architecture Guides, Microsoft Entra ID Docs, Okta Developer, SCIM RFC 7643/7644, FADOS V4 SecurityAudit persona.*
