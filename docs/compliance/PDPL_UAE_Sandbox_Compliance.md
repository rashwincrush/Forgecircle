# PDPL Compliance Documentation — ForgeCircle Sandbox (UAE)

## Overview

This document outlines ForgeCircle's awareness and roadmap for compliance with the UAE Personal Data Protection Law (PDPL), Federal Decree-Law No. 45 of 2021.

## Applicable Law

- **UAE:** Federal Decree-Law No. 45 of 2021 (PDPL)
- **Regulator:** UAE Data Office

## Current Status: Awareness Phase

ForgeCircle is currently in the awareness phase for UAE PDPL compliance. Full compliance is targeted for Q1 2027.

## Sandbox Data Handling for UAE Institutions

### Data Collected

1. **Lead Data:** Email, phone (optional), institution name, discipline
2. **Session Data:** Pages visited, features explored, languages, roles
3. **Technical Data:** IP address, user agent

### Consent (PDPL Article 6)

- **Explicit consent:** Required — obtained via checkbox on lead form
- **Clear notice:** Purpose, data types, retention period disclosed
- **Withdrawal:** Leads can withdraw consent at any time

### Data Residency Roadmap

- **Current:** UAE institution sandbox data hosted in AWS ap-south-1 (Mumbai, India)
- **Roadmap:** Migrate to AWS me-central-1 (UAE) by Q1 2027
- **Cross-border transfer:** Currently relies on consent-based transfer under PDPL Article 22
- **Future:** Local UAE data residency for full compliance

### Data Subject Rights (PDPL Articles 23-27)

1. **Right to be informed:** Privacy notice on lead form
2. **Right to access:** Via email request to privacy@forgecircle.in
3. **Right to rectify:** Correction requests processed within 7 days
4. **Right to erase:** Deletion requests processed within 30 days
5. **Right to restrict processing:** Leads can request processing halt
6. **Right to data portability:** JSON/CSV export available
7. **Right to object:** Leads can object to processing for marketing

## Security Measures

1. **Encryption:** TLS 1.3 in transit, AES-256 at rest
2. **Access Control:** RLS policies, role-based access
3. **Audit:** All admin access logged
4. **Rate Limiting:** Abuse prevention active
5. **Breach Notification:** Notify UAE Data Office within 72 hours

## Roadmap to Full Compliance

| Quarter | Milestone |
|---------|-----------|
| Q3 2026 | Awareness phase (current) |
| Q4 2026 | Data residency assessment |
| Q1 2027 | UAE data center migration |
| Q2 2027 | Full PDPL compliance audit |

## Contact

- **DPO:** privacy@forgecircle.in
- **UAE Office:** Forgeashtech Technologies FZ-LLC (planned)

---

*Last updated: 2026-08-03*
*Review cycle: Quarterly*
*Compliance target: Q1 2027*
