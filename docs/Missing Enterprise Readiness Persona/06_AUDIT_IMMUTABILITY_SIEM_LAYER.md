# Layer 6: Audit Immutability & SIEM Integration Layer

**Enterprise Readiness Score Weight:** 11/100 (non-negotiable for regulated industries)
**Primary Personas:** @SecurityAudit, @DatabaseRLS, @ComplianceRiskReviewer
**Date:** 2026-06-15
**Scope:** Immutable audit trails, cryptographic integrity, SIEM export, chain of custody

---

## 1. Why Immutable Audit Logs Are Non-Negotiable

When an enterprise customer experiences:
- A security breach
- A compliance audit (SOC 2, ISO 27001)
- An internal investigation
- A legal discovery request

They must answer: **"Who did what, when, and can you prove it wasn't altered?"**

If your audit logs are just a database table that any admin can UPDATE or DELETE, you cannot answer that question. The auditor will issue a **qualified opinion** or your customer will lose their certification — and they will blame you.

---

## 2. What Makes an Audit Log "Enterprise-Grade"

### 2.1 The Four Critical Questions

Every audit log entry must answer:
1. **WHO** — Actor (user ID, service account, API key)
2. **WHAT** — Action (created, updated, deleted, viewed, exported, approved)
3. **WHEN** — Timestamp (UTC, with timezone context, from an authoritative source)
4. **WHERE** — Context (IP address, device fingerprint, geolocation, session ID)

**Plus two enterprise requirements:**
5. **BEFORE / AFTER** — For mutations, the old state and new state (or a diff)
6. **WHY** — Business justification if available (e.g., "approved per ticket #12345")

### 2.2 Required Fields Per Entry

```json
{
  "audit_id": "aud_8f3a9b2c1d4e5f6a7b8c9d0e1f2a3b4c",
  "timestamp": "2025-06-15T09:23:17.342Z",
  "actor": {
    "type": "user",
    "id": "usr_12345",
    "email": "alice@company.com",
    "role": "admin",
    "impersonated_by": null
  },
  "action": {
    "type": "UPDATE",
    "resource": "user",
    "resource_id": "usr_67890",
    "description": "Changed user role from member to admin"
  },
  "context": {
    "ip_address": "203.0.113.42",
    "user_agent": "Mozilla/5.0 ...",
    "session_id": "sess_a1b2c3d4",
    "request_id": "req_9f8e7d6c5b4a",
    "tenant_id": "ten_abc123",
    "geolocation": {
      "country": "IN",
      "city": "Mumbai",
      "coordinates": "19.0760,72.8777"
    }
  },
  "before_state": {
    "role": "member",
    "permissions": ["read:projects", "write:tasks"]
  },
  "after_state": {
    "role": "admin",
    "permissions": ["read:*", "write:*", "delete:*", "manage:users"]
  },
  "integrity": {
    "previous_hash": "a3f9b2c1d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0",
    "current_hash": "b4c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9",
    "hash_algorithm": "SHA-256",
    "chain_verified": true
  }
}
```

---

## 3. Immutability Strategies

### Strategy 1: Cryptographic Hash Chaining (DIY Blockchain)

Every new log entry contains a hash of the previous entry's hash.

```sql
CREATE TABLE audit_log (
    id BIGSERIAL PRIMARY KEY,
    event_time TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    actor_id TEXT NOT NULL,
    action TEXT NOT NULL,
    resource_type TEXT NOT NULL,
    resource_id TEXT NOT NULL,
    payload JSONB NOT NULL,
    prev_hash TEXT,
    curr_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Insert logic (pseudocode)
function insertAuditEvent(actor, action, resource, payload) {
    const lastRow = db.query('SELECT curr_hash FROM audit_log ORDER BY id DESC LIMIT 1');
    const prevHash = lastRow ? lastRow.curr_hash : '0000000000000000000000000000000000000000000000000000000000000000';
    
    const dataString = JSON.stringify({
        actor, action, resource, payload, prevHash,
        timestamp: new Date().toISOString()
    });
    const currHash = sha256(dataString);
    
    db.query('INSERT INTO audit_log (...) VALUES (...)');
}

-- Verification script (nightly cron)
function verifyChain() {
    const rows = db.query('SELECT id, prev_hash, curr_hash FROM audit_log ORDER BY id');
    for (let i = 1; i < rows.length; i++) {
        if (rows[i].prev_hash !== rows[i-1].curr_hash) {
            alert('AUDIT CHAIN BROKEN at row ' + rows[i].id);
            return false;
        }
    }
    return true;
}
```

**Pros:** No new infrastructure, works with existing PostgreSQL.
**Cons:** Insert serialization bottleneck, hash collision risk (mitigated by using SHA-256).

**Do's:**
- Use deterministic JSON serialization (sorted keys) before hashing.
- Include the previous hash in the current hash computation.
- Run chain verification nightly and on-demand before audits.
- Store verification results in a separate tamper-evident table.

**Don'ts:**
- Do NOT allow UPDATE or DELETE on the audit_log table — revoke these permissions.
- Do NOT skip the `prev_hash` field — it's what makes the chain work.
- Do NOT use MD5 or SHA-1 — they are cryptographically broken.

---

### Strategy 2: Append-Only Storage (WAL / Write-Ahead Log)

PostgreSQL's Write-Ahead Log (WAL) is naturally append-only. Tools like:
- **pg_audit** — captures all DDL/DML to PostgreSQL logs.
- **pgaudit** — detailed session/object auditing extension.
- **Debezium** — streams WAL changes to Kafka for downstream analysis.

**Pros:** Database-native, no application changes needed.
**Cons:** WAL is for database operations, not business events (who clicked "approve"?).

---

### Strategy 3: External Immutable Storage

**Amazon S3 with Object Lock (WORM):**
```bash
# Enable compliance mode object lock on audit bucket
aws s3api put-object-lock-configuration \
  --bucket yourapp-audit-logs \
  --object-lock-configuration '{"ObjectLockEnabled":"Enabled","Rule":{"DefaultRetention":{"Mode":"COMPLIANCE","Days":2555}}}'

# Write audit log
aws s3 cp audit-event.json s3://yourapp-audit-logs/2025/06/15/event-8f3a9b2c.json
# Cannot be deleted or modified for 7 years
```

**Pros:** True immutability enforced by cloud provider.
**Cons:** Latency (network round-trip), cost at scale.

**Do's:**
- Use "Compliance Mode" (not "Governance Mode") — even root account cannot delete.
- Set retention period matching your longest regulatory requirement (7 years for HIPAA, 6 for tax).
- Enable versioning for accidental overwrites.
- Enable CloudTrail on the audit bucket itself (meta-audit).

**Don'ts:**
- Do NOT use Governance Mode if you need legal hold capability.
- Do NOT store audit logs in the same account/region as application data.
- Do NOT forget lifecycle policies — glacier after 1 year, deep archive after 3.

---

### Strategy 4: Distributed Ledger / Blockchain (Overkill for Most)

For extreme compliance (healthcare, government), some use:
- **Hyperledger Fabric** — permissioned blockchain.
- **Ethereum** — public blockchain (expensive, slow, usually overkill).

**Verdict:** Cryptographic hash chaining (Strategy 1) is sufficient for 95% of SaaS products. Only use blockchain if a regulator explicitly requires it.

---

## 4. SIEM Integration

### What Is SIEM?

Security Information and Event Management (SIEM) systems aggregate logs from all systems for:
- Real-time threat detection
- Compliance reporting
- Forensic investigation

**Enterprise SIEM Platforms:** Splunk, Datadog, Elastic Security, Microsoft Sentinel, IBM QRadar, Chronicle.

### SIEM Export Requirements

| Requirement | Implementation |
|-------------|---------------|
| Real-time streaming | Kafka, Kinesis, or HTTPS webhook to SIEM |
| Standard format | CEF (Common Event Format), LEEF, or JSON with schema mapping |
| Filtering | Export only security-relevant events (auth, permission changes, data access) |
| Encryption | TLS 1.3 in transit, AES-256 at rest |
| Retention | Match customer's retention policy (1-7 years) |
| Access control | API keys scoped to audit export only |

### CEF Format Example

```
CEF:0|YourApp|Audit|2.1.3|USER_ROLE_CHANGED|User role changed|5|
  act=UPDATE suser=alice@company.com src=203.0.113.42
  outcome=success duser=bob@company.com
  oldRole=member newRole=admin
  cs1=ten_abc123 cs1Label=tenantId
  cs2=usr_12345 cs2Label=actorId
  cs3=usr_67890 cs3Label=targetUserId
  fileHash=a3f9b2c1d4e5f6a7b8c9d0e1f2a3b4c5
```

**Do's:**
- Offer SIEM export as an enterprise add-on.
- Provide pre-built connectors for Splunk and Datadog.
- Include a mapping document showing your event types → SIEM event categories.
- Support filtering by tenant_id so enterprise customers only get their own data.

**Don'ts:**
- Do NOT stream PII to SIEM without customer explicit consent and DPA.
- Do NOT send audit logs over unencrypted channels.
- Do NOT forget to include tenant isolation in SIEM exports.

---

## 5. What Events Must Be Audited

### Tier 1: Always Audit (Compliance-Critical)

| Category | Events |
|----------|--------|
| **Authentication** | Login success/failure, logout, password change, MFA enrollment/disable, session refresh, token revocation |
| **Authorization** | Role assignment, permission grant/revoke, group membership change, API key create/revoke |
| **User Lifecycle** | User creation, activation, suspension, deletion, impersonation start/end |
| **Data Access** | Bulk export, admin view of another user's data, cross-tenant data access |
| **Configuration** | Feature flag change, billing plan change, SSO config change, security setting change |

### Tier 2: Should Audit (Operational)

| Category | Events |
|----------|--------|
| **CRUD Operations** | Create, update, delete of business objects (orders, projects, documents) |
| **Sharing / Collaboration** | Invite sent, access granted, link shared, permission changed |
| **Integration** | Webhook configured, API key used, third-party connected/disconnected |
| **Billing** | Subscription change, payment method add/remove, invoice generated |

### Tier 3: May Audit (Optional)

| Category | Events |
|----------|--------|
| **Read Operations** | View page, download file, search query |
| **Navigation** | Page views, menu clicks, filter usage |
| **Performance** | Query duration, cache hit/miss |

**Do's:**
- Tier 1 events are non-negotiable — log them in a separate, higher-durability store.
- Tier 2 events go to standard audit log.
- Tier 3 events go to analytics (not audit) — different retention, different access controls.

**Don'ts:**
- Do NOT log passwords, tokens, or encryption keys in any tier.
- Do NOT log sensitive PII (SSN, health records) in Tier 3 analytics logs.
- Do NOT let application developers decide what to audit — have a security policy.

---

## 6. Chain of Custody for Legal Holds

When litigation or regulatory investigation occurs, you may need to prove:
1. The audit log has not been tampered with since creation.
2. Access to the audit log is strictly controlled.
3. Copies made for investigation are identical to the original.

**Legal Hold Procedures:**
```
1. Receive legal hold notice
2. Identify all systems storing relevant audit data
3. Create forensic copies with cryptographic checksums (SHA-256)
4. Store copies in write-once media or S3 Object Lock
5. Document who accessed the copies, when, and why
6. Provide chain-of-custody documentation to legal counsel
7. Maintain original logs unchanged
```

---

## 7. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Application audit logging | ❌ | ✅ | ✅ | ✅ |
| Structured audit events | ❌ | ❌ | ✅ | ✅ |
| Before/after state capture | ❌ | ❌ | ✅ | ✅ |
| Immutable storage (hash chain or WORM) | ❌ | ❌ | ❌ | ✅ |
| Nightly integrity verification | ❌ | ❌ | ❌ | ✅ |
| SIEM export capability | ❌ | ❌ | ❌ | ✅ |
| Pre-built Splunk/Datadog connectors | ❌ | ❌ | ❌ | ✅ |
| Legal hold procedures documented | ❌ | ❌ | ❌ | ✅ |
| Chain-of-custody tracking | ❌ | ❌ | ❌ | ✅ |
| Audit log access restricted to security team | ❌ | ❌ | ✅ | ✅ |

---

*Sources: HubiFi Immutable Audit Log Guide, Mattermost Compliance by Design Blog, Confluent Kafka Audit Logging, DEV Community Hash Chain Article, Kiteworks SIEM Integration, AWS S3 Object Lock Docs, FADOS V4 SecurityAudit + DatabaseRLS personas.*
