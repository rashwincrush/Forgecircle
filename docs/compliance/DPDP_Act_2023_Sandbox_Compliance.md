# DPDP Act 2023 Compliance Documentation — ForgeCircle Sandbox

## Overview

This document outlines ForgeCircle's compliance with the Digital Personal Data Protection Act, 2023 (DPDP Act) for the Sandbox Explorer feature.

## Data Controller and Processor

- **Data Controller:** The educational institution (tenant) using ForgeCircle
- **Data Processor:** ForgeCircle (Forgeashtech Technologies)
- **Relationship:** ForgeCircle acts as a data processor on behalf of the institution

## Sandbox-Specific Data Handling

### Data Collected During Sandbox Session

1. **Personal Data:**
   - Email address (required for lead capture)
   - Phone number (optional, for follow-up)
   - Institution name (for sales intelligence)
   - Discipline (for demo customization)

2. **Session Data:**
   - Pages visited (for UX analytics)
   - Features explored (for sales insights)
   - Languages tried (for product improvement)
   - Roles tested (for RBAC understanding)
   - IP address (for abuse prevention)
   - User agent (for technical diagnostics)

3. **Data Retention:**
   - Sandbox sessions: Auto-deleted after 15 minutes via `sandbox-cleanup` edge function
   - Sandbox tenants: Auto-deleted with cascade cleanup
   - Sandbox leads: Retained for 90 days for sales follow-up, then anonymized
   - OTP codes: Deleted immediately after verification or 10-minute expiry

### Data Subject Rights (DPDP Act Sections 11-14)

1. **Right to Access:** Leads can request their data via email to privacy@forgecircle.in
2. **Right to Correction:** Leads can request correction of their data
3. **Right to Erasure:** Leads can request deletion of their data ("right to be forgotten")
4. **Right to Grievance Redressal:** Grievance officer contact: privacy@forgecircle.in

### Consent Management

- Sandbox lead form includes explicit consent checkbox
- Consent is recorded with timestamp and IP address
- Consent can be withdrawn at any time via email request

## Security Measures

1. **Encryption at Rest:** All data stored in Supabase (AWS ap-south-1, Mumbai)
2. **Encryption in Transit:** TLS 1.3 for all connections
3. **Access Control:** RLS policies on all sandbox tables
4. **Audit Logging:** All admin access to sandbox data is logged
5. **Rate Limiting:** 3 sandbox sessions per email per day
6. **Abuse Prevention:** Honeypot fields, IP tracking, dual unique constraints

## Data Residency

- **Primary:** AWS ap-south-1 (Mumbai, India) — DPDP Act compliant
- **Backups:** Encrypted backups in same region
- **No cross-border transfer:** Sandbox data does not leave India

## Breach Notification

- In case of a data breach affecting sandbox leads:
  - Notify the Data Protection Board within 72 hours
  - Notify affected leads within 7 days
  - Document the breach in the breach log at `/admin/breach`

## Contact

- **Data Protection Officer:** privacy@forgecircle.in
- **Grievance Officer:** privacy@forgecircle.in
- **Address:** Forgeashtech Technologies, Bangalore, Karnataka, India

---

*Last updated: 2026-08-03*
*Review cycle: Quarterly*
