# SOC 2 Type II Controls Mapping

**Platform:** Alumni Network  
**Date:** 2026-06-16  
**Framework:** AICPA SOC 2 (Trust Services Criteria)  
**Status:** Pre-Audit Gap Analysis — Not Yet Certified  

---

## Summary

| TSC Category | Controls Implemented | Controls Gaps | Readiness |
|-------------|---------------------|---------------|-----------|
| **CC1: Control Environment** | 3/5 | 2 | 60% |
| **CC2: Communication** | 2/4 | 2 | 50% |
| **CC3: Risk Assessment** | 1/4 | 3 | 25% |
| **CC4: Monitoring** | 2/5 | 3 | 40% |
| **CC5: Control Activities** | 4/6 | 2 | 67% |
| **CC6: Logical Access** | 6/8 | 2 | 75% |
| **CC7: System Operations** | 3/6 | 3 | 50% |
| **CC8: Change Management** | 2/5 | 3 | 40% |
| **CC9: Risk Mitigation** | 1/3 | 2 | 33% |
| **A1: Availability** | 2/5 | 3 | 40% |
| **C1: Confidentiality** | 4/6 | 2 | 67% |
| **P1-P8: Privacy** | 3/8 | 5 | 38% |
| **OVERALL** | **33/65** | **32** | **~51%** |

---

## CC6: Logical Access Controls (Highest Priority)

| Control | Requirement | Status | Evidence |
|---------|-------------|--------|----------|
| CC6.1 | Logical access security measures | ✅ IMPLEMENTED | RLS on all 69+ tables; role-based permissions |
| CC6.2 | New access provisioning process | ✅ IMPLEMENTED | Admin approval workflow for all new users |
| CC6.3 | Modify/remove access process | ✅ IMPLEMENTED | Admin block/deactivate functionality |
| CC6.4 | Access credentials restricted | ✅ IMPLEMENTED | Supabase Auth JWTs, no service_role in frontend |
| CC6.5 | Logical access controls over infrastructure | ✅ IMPLEMENTED | Supabase RLS + anon key revocation |
| CC6.6 | Logical access over protected info | ✅ IMPLEMENTED | Private storage buckets, signed URLs |
| CC6.7 | Transmission and storage encryption | ✅ IMPLEMENTED | HTTPS enforced, Supabase encrypts at rest |
| CC6.8 | Malicious software prevention | ⚠️ GAP | No WAF, no malware scanning on uploads |

## CC7: System Operations

| Control | Requirement | Status | Evidence |
|---------|-------------|--------|----------|
| CC7.1 | Vulnerability detection | ⚠️ GAP | No automated vulnerability scanning |
| CC7.2 | Monitor system components | ✅ IMPLEMENTED | Sentry error tracking, Vercel analytics |
| CC7.3 | Evaluate security events | ⚠️ GAP | No SIEM, manual review only |
| CC7.4 | Respond to identified vulnerabilities | ⚠️ GAP | No incident response runbook |
| CC7.5 | Identify and respond to threats | ✅ IMPLEMENTED | Rate limiting, IP blocking, audit logs |
| CC7.5 | Disclose breaches | ⚠️ GAP | No breach notification procedure documented |

## CC8: Change Management

| Control | Requirement | Status | Evidence |
|---------|-------------|--------|----------|
| CC8.1 | Authorize/design/develop/test/implement changes | ✅ IMPLEMENTED | Git branches, PR reviews, migration files |
| CC8.1b | Testing prior to deployment | ⚠️ GAP | E2E tests exist but not enforced in CI (now fixed) |
| CC8.1c | Separate test/production environments | ✅ IMPLEMENTED | Supabase has staging vs prod projects |
| CC8.1d | Rollback capability | ⚠️ GAP | No documented rollback procedure |
| CC8.1e | Documentation | ⚠️ GAP | Partial — handoff packets exist but no formal runbooks |

## P-Series: Privacy Criteria (FERPA Relevant)

| Control | Requirement | Status | Evidence |
|---------|-------------|--------|----------|
| P1.1 | Privacy notice | ✅ IMPLEMENTED | `/privacy-policy` page exists |
| P2.1 | Choice/consent | ⚠️ GAP | No explicit consent at registration |
| P3.1 | Collection limitation | ✅ IMPLEMENTED | Only collects necessary profile data |
| P4.1 | Use limitation | ✅ IMPLEMENTED | Data used only for platform features |
| P5.1 | Access to personal data | ⚠️ GAP | No self-service data export |
| P6.1 | Disclosure to third parties | ✅ IMPLEMENTED | No third-party data sharing |
| P7.1 | Data quality | ⚠️ GAP | No data quality/correction request process |
| P8.1 | Accountability | ⚠️ GAP | No DPO designated, no privacy program |

---

## Critical Gaps for SOC 2 Type I

To achieve SOC 2 Type I (snapshot audit), resolve these **before audit**:

1. **Incident Response Plan** — Document breach response procedure
2. **Vulnerability Management Policy** — Annual pen test, CVE monitoring
3. **Access Review Process** — Quarterly review of admin accounts
4. **Change Management Policy** — Document PR/review/deploy process formally
5. **Vendor Risk Assessment** — Document Supabase, Vercel, Sentry as vendors

---

*Full evidence package: see `docs/audits/` directory*  
*Next step: Engage SOC 2 auditor (e.g. Vanta, Drata, or direct audit firm)*
