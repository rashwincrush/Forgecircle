# REMEDIATION_P3_BACKLOG_AFTER_P2

**Backlog Date:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** 1c577bd

---

## P3 BACKLOG ITEMS

| # | Item | Priority | Risk | Effort | Launch Blocking? | Owner |
|---|------|----------|------|--------|------------------|-------|
| 1 | `auth_rls_initplan` optimization on ~20+ tables | P3 | LOW | Medium | No | Database/RLS Architect |
| 2 | `Avatar.test.jsx` React test environment fix | P3 | LOW | Small | No | Frontend Engineer |
| 3 | Monitoring and alerting setup | P3 | MEDIUM | Medium | No | DevOps Engineer |
| 4 | Error tracking integration | P3 | MEDIUM | Medium | No | DevOps Engineer |
| 5 | Production load/performance testing | P3 | MEDIUM | Large | No | QA/SDET Engineer |
| 6 | Historical data admin review (16 pending jobs, 5 single-admin groups) | P3 | LOW | Small | No | Product Manager |
| 7 | Additional public-form rate limiting / CAPTCHA review | P3 | LOW | Small | No | Security Auditor |
| 8 | Audit logging minor gaps (storage delete, notification read, message receipts, connection accept/decline) | P3 | LOW | Small | No | Backend Engineer |
| 9 | Launch checklist completion | P3 | MEDIUM | Medium | No | DevOps/Product |

---

## DETAILED BACKLOG

### 1. `auth_rls_initplan` Optimization
**Description:** Replace `auth.uid()` with `(select auth.uid())` in RLS policies for remaining ~20+ tables.
**Impact:** Performance improvement at scale only.
**Effort:** Medium (batch operation)
**Launch Blocking:** No

### 2. Avatar Test Fix
**Description:** Fix React version mismatch in `Avatar.test.jsx`.
**Impact:** Test environment only.
**Effort:** Small (dependency upgrade or test config fix)
**Launch Blocking:** No

### 3. Monitoring and Alerting
**Description:** Set up production monitoring (performance, errors, uptime).
**Impact:** Operational readiness.
**Effort:** Medium
**Launch Blocking:** No (recommended before full launch)

### 4. Error Tracking Integration
**Description:** Integrate error tracking service (e.g., Sentry).
**Impact:** Production debugging capability.
**Effort:** Medium
**Launch Blocking:** No (recommended before full launch)

### 5. Production Load Testing
**Description:** Load test all critical paths under expected traffic.
**Impact:** Performance validation.
**Effort:** Large
**Launch Blocking:** No (recommended before scaling)

### 6. Historical Data Review
**Description:** Admin review of 16 pending jobs and 5 single-admin groups.
**Impact:** Data cleanup decisions.
**Effort:** Small
**Launch Blocking:** No (documented as normal workflow)

### 7. Rate Limiting / CAPTCHA Review
**Description:** Review public-facing forms for additional protection.
**Impact:** Security hardening.
**Effort:** Small
**Launch Blocking:** No

### 8. Audit Logging Gaps
**Description:** Add audit logs for storage delete, notification read, message receipts, connection accept/decline.
**Impact:** Audit trail completeness.
**Effort:** Small
**Launch Blocking:** No

### 9. Launch Checklist
**Description:** Complete production launch checklist.
**Items:**
- Environment variables configured
- Domain configured
- Supabase backups enabled
- Vercel deployment configured
- Admin seed account created
- Demo data cleanup
- Rollback plan documented
**Impact:** Launch readiness.
**Effort:** Medium
**Launch Blocking:** No

---

## P3 TIMELINE ESTIMATE

| Phase | Estimated Duration | Owner |
|-------|-------------------|-------|
| auth_rls_initplan optimization | 1-2 days | Database Architect |
| Avatar test fix | 0.5 day | Frontend Engineer |
| Monitoring setup | 2-3 days | DevOps Engineer |
| Error tracking | 1 day | DevOps Engineer |
| Load testing | 3-5 days | QA Engineer |
| Historical data review | 0.5 day | Product Manager |
| Rate limiting review | 0.5 day | Security Auditor |
| Audit logging gaps | 1 day | Backend Engineer |
| Launch checklist | 1-2 days | DevOps/Product |
| **Total** | **~2 weeks** | — |

---

## P3 DECISION

**Status:** P3 BACKLOG CREATED — Do not start P3 until:
1. P2 certified tag is created
2. Launch prep decision is made by human
3. P3 priority is agreed upon

**Next Action:** Await human approval to start P3 or proceed to launch prep.
