# GDPR & FERPA Compliance Checklist

**Platform:** Alumni Network  
**Date:** 2026-06-16  
**Applicability:** FERPA (US universities), GDPR (EU-connected institutions)  

---

## FERPA (Family Educational Rights and Privacy Act)

FERPA applies when the platform is used by a US university receiving federal funding.

| Requirement | Status | Notes |
|-------------|--------|-------|
| **Directory information definition** | ✅ | Profile data = directory information |
| **Non-directory info protection** | ✅ | RLS restricts access to participant-only data |
| **Legitimate educational interest** | ✅ | Admin access justified by educational purpose |
| **Parental/student consent for disclosure** | ⚠️ GAP | No explicit consent capture at registration |
| **Annual notification of rights** | ⚠️ GAP | Not implemented — university IT must handle |
| **Right to inspect records** | ⚠️ GAP | No self-service data export for users |
| **Right to correct inaccurate records** | ⚠️ GAP | Users can edit profile but no formal correction request |
| **No disclosure without consent** | ✅ | No third-party data sharing; RLS enforces isolation |
| **Security of education records** | ✅ | Encryption at rest + in transit, RLS, audit logs |
| **Breach notification** | ⚠️ GAP | No documented 72-hour notification procedure |

### FERPA Gap Resolution Priority

| Gap | Fix | Effort |
|----|-----|--------|
| Consent capture at registration | Add consent checkbox at signup | Low |
| Data export (right to inspect) | Build `/settings/data-export` page | Medium |
| Breach notification procedure | Write runbook (non-technical) | Low |

---

## GDPR (General Data Protection Regulation)

Applies if any users are EU residents or if the institution has EU connections.

### Lawful Basis for Processing

| Data Type | Lawful Basis | Notes |
|-----------|-------------|-------|
| Profile data | Legitimate interest + consent | Users register voluntarily |
| Messages | Contract performance | Necessary for platform service |
| Audit logs | Legal obligation | Required for security/compliance |
| Analytics | Legitimate interest | Anonymized/aggregated |

### Article-by-Article Status

| Article | Requirement | Status | Evidence |
|---------|-------------|--------|----------|
| Art. 5 | Data minimization | ✅ | Only collects necessary fields |
| Art. 6 | Lawful basis | ✅ | Documented above |
| Art. 7 | Consent | ⚠️ GAP | No granular consent UI |
| Art. 12-14 | Transparency / Privacy notice | ✅ | `/privacy-policy` exists |
| Art. 15 | Right of access | ⚠️ GAP | No data export feature |
| Art. 16 | Right to rectification | ⚠️ GAP | Profile edit exists; no formal process |
| Art. 17 | Right to erasure ("right to be forgotten") | ⚠️ GAP | No account deletion flow |
| Art. 20 | Right to data portability | ⚠️ GAP | No JSON/CSV export |
| Art. 25 | Privacy by design | ✅ | RLS, private buckets, no unnecessary collection |
| Art. 30 | Records of processing activities | ⚠️ GAP | Not formally documented |
| Art. 32 | Security of processing | ✅ | Encryption, RLS, rate limiting, audit logs |
| Art. 33 | Breach notification (72hr to DPA) | ⚠️ GAP | No procedure documented |
| Art. 37 | DPO designation | ⚠️ GAP | No DPO appointed |

### GDPR Priority Fixes

| Priority | Fix | Files Affected |
|----------|-----|---------------|
| P1 | Account deletion flow | `frontend/src/pages/Settings/`, Supabase RPC |
| P1 | Data export (JSON/CSV) | New settings page + RPC |
| P2 | Granular consent at signup | `frontend/src/components/Auth/EnhancedRegister.jsx` |
| P2 | Records of processing (document) | This docs folder |
| P3 | DPO designation (org decision) | Policy decision |

---

## Data Processing Register (Art. 30 GDPR)

| Processing Activity | Purpose | Data Categories | Retention | Legal Basis |
|--------------------|---------|----------------|-----------|-------------|
| User Registration | Account creation | Name, email, role | Until account deletion | Contract |
| Profile Data | Networking | Name, bio, photo, university | Until deletion | Contract |
| Direct Messages | Communication | Message content, timestamps | Until deleted + 30 days | Contract |
| Audit Logs | Security/Compliance | User ID, action, timestamp | 7 years | Legal obligation |
| Job Applications | Employment | CV data, application status | 2 years | Legitimate interest |
| Event RSVPs | Event management | Name, attendance status | 1 year post-event | Legitimate interest |

---

*Review cycle: Annual + on any major feature change*  
*Legal review required before EU customer contracts*
