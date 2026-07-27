# Phase 6 — 4-Step Validation Report

**Date:** 2026-07-28  
**Framework:** Discover → Design → Deliver → Verify

---

## Step 1: Discover (Reverse-Engineer Current Monitoring/Rollback State)

### 1.1 Monitoring Views

| View | Purpose | Status |
|------|---------|--------|
| `v_ssot_invariant_status` | Real-time 8 SSOT invariants | ✅ Exists |
| `v_auth_anomaly_summary` | Auth denials by reason (24h) | ✅ Exists |
| `v_public_legacy_probe` | Detect public functions referencing `public_legacy` | ✅ Exists |
| `v_rls_denial_summary` | RLS denials from audit/security events | ✅ Exists |

### 1.2 `public_legacy` Accessibility

| Role | USAGE on `public_legacy` | Table Privileges |
|------|--------------------------|------------------|
| `anon` | false | none |
| `authenticated` | false | none |
| `service_role` | true | rollback preserved |

### 1.3 Auth Anomalies

| Anomaly Type | Count (24h) |
|--------------|-------------|
| All auth anomalies | 0 |

---

## Step 2: Design (Target Retirement State)

Target state:
- `public_legacy` remains read-only and inaccessible to application roles.
- No query, RPC, policy, Edge Function, job, or app request accesses `public_legacy`.
- Monitoring views remain live for the burn-in period.
- `public_legacy` is dropped only after:
  - Burn-in period completes without critical auth/data defects
  - No `public_legacy` access attempts
  - Rollback restores proven from backup
  - Ashwin explicitly approves permanent retirement

---

## Step 3: Deliver (Monitoring and Lockdown Verification)

| Deliverable | Status |
|-------------|--------|
| `public_legacy` lockdown applied | ✅ (from previous session) |
| 4 monitoring views created | ✅ |
| `v_ssot_invariant_status` all PASS | ✅ |
| `v_auth_anomaly_summary` empty | ✅ |
| `v_public_legacy_probe` all functions clean | ✅ |
| `public_legacy` inaccessible to app roles | ✅ |

---

## Step 4: Verify (Evidence)

### 4.1 SSOT Invariants (via `v_ssot_invariant_status`)

| Invariant | Status |
|-----------|--------|
| `profiles_role_column_exists` | PASS |
| `profiles_is_admin_column_exists` | PASS |
| `functions_with_legacy_role` | PASS |
| `rls_with_legacy_role` | PASS |
| `storage_policies_with_legacy_role` | PASS |
| `protect_profile_admin_columns_trigger` | PASS |
| `get_app_context_uses_entitlements` | PASS |
| `can_access_feature_uses_canonical` | PASS |

### 4.2 `public_legacy` Access Probe

```sql
SELECT has_schema_privilege('anon','public_legacy','USAGE')      -- false
SELECT has_schema_privilege('authenticated','public_legacy','USAGE') -- false
SELECT has_schema_privilege('service_role','public_legacy','USAGE')  -- true
```

```sql
SELECT grantee, string_agg(privilege_type, ', ') 
FROM information_schema.table_privileges 
WHERE table_schema = 'public_legacy' AND grantee IN ('anon','authenticated') 
GROUP BY grantee;
-- Result: 0 rows
```

### 4.3 Auth Anomaly Monitoring

```sql
SELECT * FROM v_auth_anomaly_summary;
-- Result: 0 rows
```

### 4.4 public_legacy Probe

```sql
SELECT * FROM v_public_legacy_probe WHERE status <> 'clean';
-- Result: 0 rows
```

All public functions are `clean` (no `public_legacy` references in function bodies).

---

## Conclusion

Phase 6 burn-in monitoring is live and all invariants pass. `public_legacy` is locked down and inaccessible to application roles. The only remaining Phase 6 action is the irreversible `DROP SCHEMA public_legacy CASCADE`, which requires Ashwin's explicit approval after the burn-in period completes.
