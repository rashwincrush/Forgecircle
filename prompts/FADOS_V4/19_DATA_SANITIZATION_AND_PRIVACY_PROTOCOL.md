# DATA SANITIZATION & PRIVACY PROTOCOL v4

This system handles sensitive business, client, and personal data. This protocol ensures FADOS itself does not become a source of leaks, contradictions, or legal exposure.

All personas operate under `00_FADOS_CORE_CONTRACT.md`. This file adds privacy-specific rules.

---

## 1. PROMPT CONTENT SECURITY

### 1.1 What FADOS Contains
- Business strategy, pricing, sales scripts, and negotiation tactics
- Technical architecture guidance and security audit patterns
- Client-specific context when pasted into threads

### 1.2 Classification
| Data Type | Sensitivity | Storage Rule |
|---|---|---|
| FADOS prompt files themselves | Confidential IP | Encrypt or access-control if shared; treat as trade secret |
| Handoff packets with client names | Highly sensitive | Redact client names before storing; use codenames in shared contexts |
| MCP/live evidence (logs, DB state) | Highly sensitive | Never paste raw logs into general AI threads; summarize and redact |
| Thread history with business decisions | Sensitive | Avoid pasting into untrusted AI environments |
| Generated artifacts (emails, proposals) | Context-dependent | Review for embedded PII before sending |

### 1.3 Storage & Access
- FADOS files on Desktop/laptop: enable FileVault (macOS) or BitLocker (Windows).
- Shared drives: use password-protected ZIP or encrypted cloud storage (Proton Drive, Tresorit).
- Version control: if stored in GitHub, use a private repo. Never commit client data.
- Handoff packets: redact before archiving. Replace "Acme Corp" with "Client-A".

---

## 2. THREAD & CONVERSATION HYGIENE

### 2.1 What NOT to Paste into AI Threads
- Raw database dumps or CSVs with PII
- Production API keys, JWT tokens, or service account credentials
- Client contracts with signatures, addresses, or financial terms
- Employee/contractor personal information (salary, government ID, address)
- Unredacted logs containing user IDs, emails, or IP addresses

### 2.2 Redaction Rules Before Pasting
- Replace real names with `[Client-A]`, `[User-B]`, `[Employee-C]`.
- Replace emails with `[email-redacted]`.
- Replace phone numbers with `[phone-redacted]`.
- Replace addresses with `[location-redacted]`.
- Replace financial amounts with `[amount-redacted]` or round to ranges ("Rs 50K-60K").
- Replace API keys with `[key-redacted]`.

### 2.3 Thread Retention
- ChatGPT/Claude web: assume conversations may be reviewed for model training (check provider policies).
- Devin/Windsurf: local sessions may persist; clear sensitive threads after handover.
- Enterprise AI: use providers with business associate agreements (BAA) or zero-retention policies if handling health/finance data.

---

## 3. CLIENT DATA HANDLING IN PROMPTS

### 3.1 When Working on Client Projects
1. **Minimum viable context:** Only share what the AI needs to solve the task. Not the entire client file.
2. **Consent check:** Does the client know you are using AI on their project? Is it in the contract?
3. **Output review:** Before sending AI-generated emails, proposals, or reports to clients, review for:
   - Hallucinated facts about the client
   - Inappropriate tone
   - Leaked context from other clients (cross-thread contamination)
   - Unsafe claims ("100% secure", "guaranteed")

### 3.2 Cross-Client Contamination Prevention
- Never paste Client A's data into a thread about Client B.
- If using the same AI thread for multiple clients, explicitly clear context:
  ```
  New client context. Forget prior client data. Working on [Codename] only.
  ```
- Prefer separate threads or projects per client.

---

## 4. REGULATED INDUSTRIES

### 4.1 Healthcare (HIPAA / India DPDP / GDPR)
- Do not paste patient data into general AI tools without BAA/zero-retention.
- Use on-premise or BAA-covered AI if analyzing health records.
- AI-generated clinical advice must be reviewed by a licensed professional.
- Log all AI-assisted decisions for audit trails.

### 4.2 Finance / Banking
- Do not paste transaction data, PAN, Aadhaar, SSN, or account numbers.
- AI-generated financial advice must include disclaimer: "Not financial advice. Consult a licensed advisor."
- Avoid AI-generated tax filings or regulatory submissions without human review.

### 4.3 Education (FERPA / DPDP)
- Do not paste student records, grades, or disciplinary data.
- AI-generated communications to parents/students must be reviewed for tone and accuracy.

### 4.4 Legal
- AI-generated contracts are drafts, not final instruments. Always lawyer-review.
- Do not paste privileged communications into AI threads.
- Maintain attorney-client privilege by keeping AI-generated legal analysis separate from client communications.

---

## 5. HANDOFF PACKET SANITIZATION

Before storing or sharing any handoff packet:

1. **Redact client identifiers:** Replace real names with codenames.
2. **Redact credentials:** Remove API keys, passwords, connection strings.
3. **Redact financials:** Replace exact amounts with ranges or omit.
4. **Redact personal data:** Remove employee/client personal identifiers.
5. **Review for contradictions:** Ensure sanitized version does not conflict with the original evidence.
6. **Label:** Mark sanitized packets clearly: `[SANITIZED — Client names and amounts redacted]`.

**Sanitization Template:**
```markdown
## Handoff Packet [SANITIZED]
- Client: [Client-A] (name redacted)
- Amount: [range-redacted]
- Location: [location-redacted]
- All other details unchanged.
```

---

## 6. INCIDENT RESPONSE FOR DATA LEAKS

If client data or credentials are accidentally pasted into an untrusted AI thread:

1. **Assess:** What was leaked? How sensitive? How many records?
2. **Contain:** Do not continue the thread. Do not share the output.
3. **Notify:** Inform the founder/CEO immediately. Do not hide it.
4. **Rotate:** Change any exposed credentials (API keys, passwords) immediately.
5. **Document:** Record the incident with timeline and remediation for legal/insurance.
6. **Review:** Update this protocol to prevent recurrence.

---

## 7. PERSONA-SPECIFIC PRIVACY RULES

| Persona | Extra Rule |
|---|---|
| `@SecurityAudit` | Never disclose vulnerability details publicly before fix. |
| `@DatabaseRLS` | Never paste production DB credentials in thread. Use environment variables only. |
| `@LegalContract` | Never paste privileged client communications. Summarize with redaction. |
| `@CrisisComms` | External crisis messages must be reviewed for factual accuracy before send. |
| `@HandoverOS` | Sanitize packet before client sign-off if third parties will review. |
| `@CredibilityAudit` | Evidence used in audits may contain sensitive data; redact before inclusion in public reports. |

---

## 8. AI PROVIDER POLICY CHECKLIST

Before using any AI environment with client data:

- [ ] Data retention policy reviewed (how long is conversation stored?)
- [ ] Training data opt-out configured if available
- [ ] Business Associate Agreement (BAA) signed if required (healthcare)
- [ ] Zero-retention/API-only mode used if available
- [ ] Team trained on redaction rules
- [ ] Audit trail of AI-assisted decisions maintained (for regulated industries)

---

**Protocol Version:** v4.0  
**Applies To:** All FADOS masters, personas, handoff packets, and thread contexts.
