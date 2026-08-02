# Post-Launch Product Roadmap

**Date:** 2026-06-17  
**Status:** P4 — Future Enhancements  
**Owner:** Founder / Product

---

## Overview

This document tracks major features and compliance initiatives that are **not required** for the current market readiness phase but should be prioritized after achieving initial customer traction.

---

## Phase 1: Engagement Boosters (After 3 Customers)

### P4-1: FCM Push Notifications
**Impact:** Re-engage users who don't open email  
**Effort:** 2 weeks  
**Owner:** Mobile / Full-stack  

- Add Firebase Cloud Messaging SDK to frontend
- Create `push_tokens` table (user_id, token, platform)
- Wire push sending into `send-external-notification` edge function
- Request browser notification permission on dashboard load
- Send push for: new messages, job alerts, event reminders

### P4-2: WhatsApp Integration
**Impact:** Critical for Indian market (WhatsApp > Email usage)  
**Effort:** 2 weeks  
**Owner:** Backend  

- Use WhatsApp Business API (Meta) or Twilio WhatsApp
- Add `whatsapp_enabled` to `notification_preferences`
- Create `send-whatsapp-notification` edge function
- Priority messages: OTP, approval alerts, event reminders

---

## Phase 2: Enterprise Readiness (After 10 Customers)

### P4-3: SSO (Google Workspace / SAML 2.0)
**Impact:** Required for university procurement  
**Effort:** 1 week  
**Owner:** Backend  

- Use Supabase Auth SAML provider or Keycloak bridge
- Add `sso_provider_config` table (already exists from `20260616_sso_provider_config.sql`)
- UI: "Sign in with Google" button
- Admin: configure SAML metadata XML per institution

### P4-4: API Access for Customers
**Impact:** Universities want to integrate with LMS/CRM  
**Effort:** 2 weeks  
**Owner:** Backend  

- Create `api_keys` table (user_id, key_hash, scopes, expires_at)
- Build REST API middleware in edge functions
- Scopes: `read:directory`, `read:events`, `write:events`, `read:jobs`
- Rate limit: 100 req/min per key
- Documentation: Swagger / OpenAPI spec

### P4-5: Advanced Analytics & Custom Reports
**Impact:** Prove ROI to university buyers  
**Effort:** 3 weeks  
**Owner:** Full-stack  

- Add `reports` table (saved queries, scheduled delivery)
- Build report builder UI in admin console
- Pre-built reports:
  - Alumni engagement funnel
  - Job placement outcomes by graduation year
  - Event attendance trends
  - Mentorship completion rates
- Export: PDF, CSV, Excel

---

## Phase 3: Compliance & Scale (After $50K ARR)

### P4-6: SOC 2 Type II Certification
**Impact:** Required for US enterprise sales  
**Effort:** 12 months  
**Owner:** Founder / Security consultant  

- Prerequisites: all P0-P3 items closed
- Steps:
  1. Gap assessment (month 1)
  2. Policy documentation (months 1-2)
  3. Control implementation (months 2-6)
  4. Audit window (months 7-12)
  5. Report issuance (month 12)
- Cost: ~$15-30K for audit + consultant time

### P4-7: ISO 27001 (Optional)
**Impact:** International credibility  
**Effort:** 12-18 months  
**Owner:** Founder  

- Can run parallel to SOC 2
- Heavier documentation burden
- Recommended only after SOC 2 is complete

---

## Phase 4: Platform Expansion (After $100K ARR)

### Multi-Campus / Multi-Tenancy
**Impact:** Sell to university systems with multiple colleges  
**Effort:** 4-6 weeks  
**Owner:** Architect  

- Activate existing `tenant_scoped` foundation from `20260616_multitenancy_foundation.sql`
- Add `institutions` table with subdomain routing
- White-label per institution
- Billing per campus

### Mobile Native Apps
**Impact:** Young alumni engagement  
**Effort:** 8-12 weeks  
**Owner:** Mobile dev (contractor)  

- React Native or Flutter wrapper around existing web app
- Push notifications (FCM already planned)
- Offline directory caching

### AI Career Assistant v2
**Impact:** Premium feature for Growth/Professional tier  
**Effort:** 4 weeks  
**Owner:** Full-stack  

- Resume review with AI
- Mock interview practice
- Career path recommendations based on alumni trajectories
- Integration with job portal for auto-matching

---

## Decision Log

| Date | Decision | Rationale |
|------|----------|-----------|
| 2026-06-17 | Defer tenant system | Not required for first 10 customers |
| 2026-06-17 | Defer SSO to Phase 2 | Only 1 of 3 pilot universities requested it |
| 2026-06-17 | Prioritize WhatsApp over FCM | Indian market preference |

---

*Generated with ForgeRouter V4 | Evidence-based roadmap*
