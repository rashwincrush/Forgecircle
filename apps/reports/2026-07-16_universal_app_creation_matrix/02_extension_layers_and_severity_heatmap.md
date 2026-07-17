# Universal App Creation Matrix — Part 2: Extension Layers & Severity Heat-Map

> **Source:** Founder OS Supabase Database (ref: `iltiotswqntfjiflkhzf`)
> **Generated:** 2026-07-16

---

## All 148 Industry Extension Layers

Below is every extension layer across all 10 industries, grouped by tier type. Use this to identify which extension layers apply to your product — even if it spans multiple industries.

### MATRIX-01: Fintech / Banking (FE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| FE-E0 | Double-Entry Ledger / Chart of Accounts | Core (financial source of truth) |
| FE-E1 | Reconciliation Engine (Bank Statement Matching) | Core (financial integrity) |
| FE-E2 | KYC / Identity Verification | Compliance gate (onboarding) |
| FE-E3 | AML / Transaction Monitoring / Sanctions Screening | Compliance (ongoing) |
| FE-E4 | Payment Rails / Network Connectivity | Core (money movement) |
| FE-E5 | Settlement / Clearing | Core (money movement) |
| FE-E6 | Regulatory Reporting (BSA, SAR, CTR, Basel, MiFID II) | Compliance |
| FE-E7 | Fraud Detection / Risk Scoring Engine | Core (risk management) |
| FE-E8 | Wallet / Account Management | Core (customer accounts) |
| FE-E9 | Transaction Authorization / Dual Control | Core (authorization) |
| FE-E10 | Interest / Fee Calculation Engine | Core (financial calculations) |
| FE-E11 | Compliance Audit Trail / Immutable Log | Compliance / Security |
| FE-E12 | PCI-DSS Scope / Card Data Handling | Compliance / Security |
| FE-E13 | Open Banking / API Aggregation (PSD2, BBLS) | Integration |
| FE-E14 | FX / Multi-Currency | Core (financial) |

### MATRIX-02: Healthcare / HIPAA (HE) — 16 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| HE-E0 | HIPAA Audit Log / Access Logging | Compliance (mandatory, HIPAA Security Rule) |
| HE-E1 | Consent Management | Compliance + Privacy (HIPAA, GDPR Art. 9, 42 CFR Part 2) |
| HE-E2 | FHIR/HL7 Integration / Interoperability | Core (data exchange backbone) |
| HE-E3 | eMAR (Electronic Medication Administration Record) | Clinical Safety (patient harm risk) |
| HE-E4 | Clinical Workflows / Care Pathways / Order Sets | Clinical Operations (care delivery) |
| HE-E5 | Clinical Decision Support (CDS) / Alerts / Reminders | Clinical Operations (decision support) |
| HE-E6 | Patient Portal / Personal Health Record (PHR) | Application (patient-facing) |
| HE-E7 | Telehealth / Remote Patient Monitoring | Application (remote care) |
| HE-E8 | Medical Billing / Claims / Revenue Cycle | Financial (revenue cycle) |
| HE-E9 | Lab Integration / Results / LOINC | Integration (diagnostics) |
| HE-E10 | Imaging / DICOM / PACS Integration | Integration (diagnostics) |
| HE-E11 | Clinical Quality Measures / MIPS / Reporting | Compliance (quality reporting) |
| HE-E12 | Health Information Exchange (HIE) / Interoperability | Integration (exchange) |
| HE-E13 | Medical Device Integration / IoT Health | Integration (devices) |
| HE-E14 | Population Health / Care Management | Application (population health) |
| HE-E15 | Clinical Research / Trials / IRB | Application (research) |

### MATRIX-03: EdTech (EE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| EE-E0 | Roster Sync (Clever, OneRoster, ClassLink) | Integration |
| EE-E1 | LTI / LMS Integration | Integration |
| EE-E2 | Gradebook / Grading Engine | Core (academic) |
| EE-E3 | Curriculum Mapping / Standards Alignment | Application |
| EE-E4 | Assessment / Quiz Engine | Core (academic) |
| EE-E5 | Adaptive Learning / Personalized Path | Advanced |
| EE-E6 | Student Information System (SIS) Integration | Integration |
| EE-E7 | FERPA / COPPA / Student Data Privacy | Compliance / Security |
| EE-E8 | Attendance / Enrollment Management | Core (academic operations) |
| EE-E9 | Content Authoring / SCORM / xAPI | Application |
| EE-E10 | Parent/Guardian Portal | Application |
| EE-E11 | Teacher Dashboard / Analytics | Application |
| EE-E12 | Gamification / Badges / Progress | Engagement |
| EE-E13 | Plagiarism Detection / Academic Integrity | Application |
| EE-E14 | Notification / Announcement System | Application |

### MATRIX-04: E-commerce (CE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| CE-E0 | Product Catalog / PIM | Core (catalog) |
| CE-E1 | Pricing Engine / Dynamic Pricing | Core (pricing) |
| CE-E2 | Promotions / Discounts / Coupon Engine | Core (promotions) |
| CE-E3 | Cart / Session Management | Core (cart) |
| CE-E4 | Checkout / Order Placement | Core (checkout) |
| CE-E5 | Payment Processing / Multi-Gateway | Core (payments) |
| CE-E6 | Inventory Management / Reservation / Allocation | Core (inventory) |
| CE-E7 | Order Management System (OMS) | Core (orders) |
| CE-E8 | Fulfillment / Shipping / Logistics | Core (fulfillment) |
| CE-E9 | Returns / RMA / Reverse Logistics | Core (returns) |
| CE-E10 | Tax Engine | Core (tax) |
| CE-E11 | Search / Faceted Navigation / Recommendations | Application (discovery) |
| CE-E12 | Customer Accounts / Loyalty / Rewards | Application (customer) |
| CE-E13 | Product Reviews / UGC | Application (social proof) |
| CE-E14 | Media / Image CDN / Digital Assets | Infrastructure (media) |

### MATRIX-05: Event-Driven / CQRS (VE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| VE-E0 | Event Store / Event Sourcing | Core (persistence) |
| VE-E1 | Aggregate Root / Domain Model | Core (domain) |
| VE-E2 | Command Handler / Command Bus | Core (write side) |
| VE-E3 | Event Bus / Message Broker | Core (messaging) |
| VE-E4 | Projection / Read Model Builder | Core (read side) |
| VE-E5 | Saga / Process Manager | Core (orchestration) |
| VE-E6 | Schema Registry / Event Versioning | Core (governance) |
| VE-E7 | Idempotency / Deduplication | Core (reliability) |
| VE-E8 | Event Replay / Time Travel | Core (recovery) |
| VE-E9 | CQRS Query Side / Read API | Core (read side) |
| VE-E10 | Event-Driven Microservices Communication | Core (integration) |
| VE-E11 | Dead Letter Queue / Poison Message Handling | Core (reliability) |
| VE-E12 | Event Store Backup / Disaster Recovery | Core (recovery) |
| VE-E13 | Event Sourcing Snapshot Store | Core (performance) |
| VE-E14 | Eventual Consistency Management / UI Indication | Application (UX) |

### MATRIX-06: Data / Analytics (DE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| DE-E0 | Data Ingestion / Extraction | Core (data pipeline) |
| DE-E1 | Data Lake / Raw Storage | Core (storage) |
| DE-E2 | ETL / ELT Pipeline / Transformation | Core (transformation) |
| DE-E3 | Data Catalog / Metadata Management | Core (governance) |
| DE-E4 | Data Warehouse / OLAP | Core (analytics) |
| DE-E5 | Data Quality / Validation | Core (quality) |
| DE-E6 | Data Lineage / Impact Analysis | Core (governance) |
| DE-E7 | Data Governance / Access Control | Compliance / Security |
| DE-E8 | BI / Dashboard / Visualization | Application (consumption) |
| DE-E9 | Semantic Layer / Metrics Store | Core (metrics) |
| DE-E10 | Pipeline Orchestration / Scheduling | Core (operations) |
| DE-E11 | Reverse ETL / Data Activation | Core (activation) |
| DE-E12 | Real-Time / Streaming Analytics | Advanced (real-time) |
| DE-E13 | Data Privacy / PII Handling / Anonymization | Compliance / Security |
| DE-E14 | Cost Management / FinOps | Operations (cost) |

### MATRIX-07: AI / ML Product (AE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| AE-E0 | LLM Integration / Inference | Core (inference) |
| AE-E1 | Prompt Engineering / Prompt Management | Core (prompting) |
| AE-E2 | RAG / Retrieval-Augmented Generation | Core (retrieval) |
| AE-E3 | Embedding Pipeline / Vectorization | Core (embeddings) |
| AE-E4 | Model Fine-Tuning / Training Pipeline | Advanced (training) |
| AE-E5 | Vector Database / Knowledge Store | Core (storage) |
| AE-E6 | Model Registry / Version Management | Core (governance) |
| AE-E7 | MLOps / Model Deployment / Serving | Core (operations) |
| AE-E8 | Model Monitoring / Drift Detection | Core (observability) |
| AE-E9 | Content Moderation / Safety / Guardrails | Core (safety) |
| AE-E10 | Agent / Tool Use / Function Calling | Advanced (agents) |
| AE-E11 | Conversation Management / Memory | Core (conversation) |
| AE-E12 | Token / Cost Management | Operations (cost) |
| AE-E13 | AI Evaluation / Testing / Benchmarking | Core (quality) |
| AE-E14 | AI Governance / Ethics / Bias | Compliance / Ethics |

### MATRIX-08: IoT / Hardware (IE) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| IE-E0 | Device Provisioning / Identity / Certificate Management | Foundation / Security-Critical |
| IE-E1 | Device Twin / Shadow / State Synchronization | Core / State Management |
| IE-E2 | Telemetry Ingestion / MQTT Broker / Message Routing | Core / Data Pipeline |
| IE-E3 | OTA Firmware Update / Deployment | Critical / Device Lifecycle |
| IE-E4 | Edge Compute / Local Processing / Gateway | Core / Edge Infrastructure |
| IE-E5 | Time-Series Data Store / Historian | Core / Data Persistence |
| IE-E6 | Device Command & Control | Core / Bidirectional Communication |
| IE-E7 | Device Group / Fleet Management | Core / Operations |
| IE-E8 | Sensor Data Processing / Aggregation / Rules Engine | Core / Data Processing |
| IE-E9 | IoT Security / Device Authentication / Mutual TLS | Foundation / Security-Critical |
| IE-E10 | Digital Twin / Simulation | Advanced / Modeling |
| IE-E11 | Asset Tracking / Geolocation | Application / Business Logic |
| IE-E12 | Alarm / Alerting / Threshold Monitoring | Application / Monitoring |
| IE-E13 | Device Lifecycle Management | Application / Operations |
| IE-E14 | Protocol Bridge / Legacy Device Integration | Integration / Connectivity |

### MATRIX-09: Mobile Native (ME) — 15 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| ME-E0 | Offline Support / Local Database / Sync | Core (offline) |
| ME-E1 | Network Layer / API Client | Core (networking) |
| ME-E2 | Background Sync / Background Processing | Core (background) |
| ME-E3 | Authentication / Biometric / Session Management | Core (auth) |
| ME-E4 | Push Notifications | Core (engagement) |
| ME-E5 | Deep Linking / Universal Links / App Links | Core (navigation) |
| ME-E6 | App Lifecycle / State Restoration | Core (lifecycle) |
| ME-E7 | App Performance / Memory Management | Core (performance) |
| ME-E8 | Crash Reporting / Error Handling | Core (reliability) |
| ME-E9 | App Store / Play Store Deployment / CI/CD | Operations (deployment) |
| ME-E10 | Device Permissions / Privacy | Core (privacy) |
| ME-E11 | In-App Purchases / Subscriptions / StoreKit | Core (monetization) |
| ME-E12 | App Security / Code Protection / Anti-Tampering | Security |
| ME-E13 | Analytics / User Tracking / Attribution | Application (analytics) |
| ME-E14 | App Updates / OTA / Version Management | Operations (updates) |

### MATRIX-10: Legacy / Mainframe (GE) — 12 Extension Layers

| Code | Layer Name | Tier |
|------|------------|------|
| GE-E0 | CICS Transaction Processing / Online Transactions | Application / Transaction Processing |
| GE-E1 | Batch Job Scheduler / JCL / Job Streams | Batch Processing / Job Execution |
| GE-E2 | COBOL Program / Business Logic Layer | Application / Business Logic |
| GE-E3 | DB2 / VSAM / Data Storage Layer | Data (storage) |
| GE-E4 | CICS / Transaction Processing | Application (transaction server) |
| GE-E5 | RACF / Security / Access Control | Security |
| GE-E6 | Batch Processing / JCL / Job Scheduling | Operations (batch) |
| GE-E7 | z/OS Network / SNA / TCP/IP | Infrastructure (network) |
| GE-E8 | MQ / Integration / Modernization Bridge | Integration |
| GE-E9 | Disaster Recovery / High Availability | Infrastructure (resilience) |
| GE-E10 | Modernization Layer / API Enablement / Cloud Bridge | Application (modernization) |
| GE-E11 | Compliance / SOX / Change Management | Compliance |

---

## Cross-Industry Extension Layer Mapping

Many extension layers serve the **same architectural purpose** across different industries. If your product spans industries (e.g., a healthcare fintech, or an EdTech mobile app), use this mapping to identify shared concerns.

### Compliance & Audit Layers

| Industry | Layer | Shared Concern |
|----------|-------|----------------|
| Fintech | FE-E11 | Compliance Audit Trail / Immutable Log |
| Fintech | FE-E12 | PCI-DSS Scope / Card Data Handling |
| Healthcare | HE-E0 | HIPAA Audit Log / Access Logging |
| Healthcare | HE-E1 | Consent Management |
| EdTech | EE-E7 | FERPA / COPPA / Student Data Privacy |
| Data Analytics | DE-E7 | Data Governance / Access Control |
| Data Analytics | DE-E13 | Data Privacy / PII Handling / Anonymization |
| AI/ML | AE-E14 | AI Governance / Ethics / Bias |
| Legacy | GE-E11 | Compliance / SOX / Change Management |

**Universal pattern:** Every regulated industry needs an immutable audit log layer, a consent/privacy management layer, and a compliance reporting layer. Map these to spine layers S14 (Logging), S19 (Security Tooling), and S3 (Identity).

### Integration & Interoperability Layers

| Industry | Layer | Shared Concern |
|----------|-------|----------------|
| Fintech | FE-E13 | Open Banking / API Aggregation (PSD2) |
| Healthcare | HE-E2 | FHIR/HL7 Integration / Interoperability |
| Healthcare | HE-E12 | Health Information Exchange (HIE) |
| EdTech | EE-E0 | Roster Sync (Clever, OneRoster, ClassLink) |
| EdTech | EE-E1 | LTI / LMS Integration |
| EdTech | EE-E6 | Student Information System (SIS) Integration |
| Healthcare | HE-E9 | Lab Integration / Results / LOINC |
| Healthcare | HE-E10 | Imaging / DICOM / PACS Integration |
| Legacy | GE-E8 | MQ / Integration / Modernization Bridge |
| IoT | IE-E14 | Protocol Bridge / Legacy Device Integration |

**Universal pattern:** Every industry has external systems it must integrate with via standardized protocols. Map these to spine layer S18 (Third-Party Integrations).

### Payment & Billing Layers

| Industry | Layer | Shared Concern |
|----------|-------|----------------|
| Fintech | FE-E4 | Payment Rails / Network Connectivity |
| Fintech | FE-E5 | Settlement / Clearing |
| Fintech | FE-E10 | Interest / Fee Calculation Engine |
| E-commerce | CE-E5 | Payment Processing / Multi-Gateway |
| E-commerce | CE-E10 | Tax Engine |
| Healthcare | HE-E8 | Medical Billing / Claims / Revenue Cycle |
| Mobile | ME-E11 | In-App Purchases / Subscriptions / StoreKit |

**Universal pattern:** Any app that handles money needs a payment processing layer, a tax/billing calculation layer, and a settlement/reconciliation layer. Map to Founder OS layer L_BILLING.

### Data Pipeline & Storage Layers

| Industry | Layer | Shared Concern |
|----------|-------|----------------|
| Data Analytics | DE-E0 | Data Ingestion / Extraction |
| Data Analytics | DE-E1 | Data Lake / Raw Storage |
| Data Analytics | DE-E2 | ETL / ELT Pipeline / Transformation |
| Data Analytics | DE-E5 | Data Quality / Validation |
| IoT | IE-E2 | Telemetry Ingestion / MQTT Broker |
| IoT | IE-E5 | Time-Series Data Store / Historian |
| Event-CQRS | VE-E0 | Event Store / Event Sourcing |
| Event-CQRS | VE-E4 | Projection / Read Model Builder |

**Universal pattern:** High-throughput data ingestion, transformation, and storage is shared across data platforms, IoT, and event-driven systems. Map to Founder OS layer L_DATAENG.

### Security & Identity Layers

| Industry | Layer | Shared Concern |
|----------|-------|----------------|
| Fintech | FE-E2 | KYC / Identity Verification |
| Fintech | FE-E3 | AML / Transaction Monitoring / Sanctions |
| Fintech | FE-E9 | Transaction Authorization / Dual Control |
| IoT | IE-E0 | Device Provisioning / Identity / Certificate Mgmt |
| IoT | IE-E9 | IoT Security / Device Authentication / Mutual TLS |
| Mobile | ME-E12 | App Security / Code Protection / Anti-Tampering |
| Legacy | GE-E5 | RACF / Security / Access Control |

**Universal pattern:** Identity verification and access control exist at both the human level (KYC, RBAC) and the machine level (device certs, mutual TLS). Map to spine layer S3 and Founder OS layer L_SECURITY.

---

## Severity Heat-Map: Findings per Industry × Extension Layer

The heat-map below shows the total finding count per industry × extension layer. Higher numbers = more risk surface to address during build.

**Legend:** 🔴 = 8+ findings (high risk surface) · 🟠 = 6-7 findings · 🟡 = 4-5 findings · 🟢 = ≤3 findings

### Fintech / Banking

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| FE-E0 (Ledger) | 3 | 3 | 1 | 0 | 7 | 🟠 |
| FE-E1 (Reconciliation) | 1 | 3 | 2 | 0 | 6 | 🟠 |
| FE-E2 (KYC) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| FE-E3 (AML) | 3 | 2 | 2 | 0 | 7 | 🟠 |
| FE-E4 (Payment Rails) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| FE-E5 (Settlement) | 4 | 3 | 0 | 0 | 7 | 🟠 |
| FE-E6 (Reg Reporting) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| FE-E7 (Fraud Detection) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| FE-E8 (Wallet) | 3 | 3 | 1 | 0 | 7 | 🟠 |
| FE-E9 (Tx Auth) | 5 | 2 | 0 | 0 | 7 | 🟠 |
| FE-E10 (Interest/Fee) | 3 | 4 | 0 | 0 | 7 | 🟠 |
| FE-E11 (Audit Trail) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| FE-E12 (PCI-DSS) | 5 | 3 | 0 | 0 | 8 | 🔴 |
| FE-E13 (Open Banking) | 4 | 3 | 0 | 0 | 7 | 🟠 |
| FE-E14 (FX) | 1 | 4 | 2 | 0 | 7 | 🟠 |

### Healthcare / HIPAA

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| HE-E0 (Audit Log) | 2 | 3 | 1 | 0 | 6 | 🟠 |
| HE-E1 (Consent) | 3 | 3 | 1 | 0 | 7 | 🟠 |
| HE-E2 (FHIR/HL7) | 1 | 3 | 2 | 0 | 6 | 🟠 |
| HE-E3 (eMAR) | 3 | 3 | 1 | 0 | 7 | 🟠 |
| HE-E4 (Clinical Workflows) | 0 | 6 | 2 | 0 | 8 | 🔴 |
| HE-E5 (CDS/Alerts) | 3 | 3 | 2 | 0 | 8 | 🔴 |
| HE-E6 (Patient Portal) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| HE-E7 (Telehealth) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| HE-E8 (Medical Billing) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| HE-E9 (Lab Integration) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| HE-E10 (Imaging/DICOM) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| HE-E11 (Quality Measures) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| HE-E12 (HIE) | 2 | 3 | 3 | 0 | 8 | 🔴 |
| HE-E13 (Medical Device) | 2 | 4 | 1 | 0 | 7 | 🟠 |
| HE-E14 (Population Health) | 0 | 4 | 3 | 0 | 7 | 🟠 |
| HE-E15 (Clinical Research) | 4 | 3 | 0 | 0 | 7 | 🟠 |

### EdTech

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| EE-E0 (Roster Sync) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| EE-E1 (LTI/LMS) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| EE-E2 (Gradebook) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| EE-E3 (Curriculum) | 0 | 3 | 3 | 1 | 7 | 🟠 |
| EE-E4 (Assessment) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| EE-E5 (Adaptive Learning) | 1 | 3 | 3 | 0 | 7 | 🟠 |
| EE-E6 (SIS) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| EE-E7 (FERPA/COPPA) | 5 | 2 | 1 | 0 | 8 | 🔴 |
| EE-E8 (Attendance) | 0 | 4 | 3 | 0 | 7 | 🟠 |
| EE-E9 (Content/SCORM) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| EE-E10 (Parent Portal) | 2 | 1 | 2 | 2 | 7 | 🟠 |
| EE-E11 (Teacher Dashboard) | 0 | 3 | 3 | 1 | 7 | 🟠 |
| EE-E12 (Gamification) | 0 | 2 | 3 | 2 | 7 | 🟠 |
| EE-E13 (Plagiarism) | 1 | 3 | 3 | 0 | 7 | 🟠 |
| EE-E14 (Notifications) | 1 | 2 | 3 | 1 | 7 | 🟠 |

### E-commerce

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| CE-E0 (Catalog/PIM) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| CE-E1 (Pricing) | 3 | 5 | 0 | 0 | 8 | 🔴 |
| CE-E2 (Promotions) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| CE-E3 (Cart) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| CE-E4 (Checkout) | 4 | 2 | 2 | 0 | 8 | 🔴 |
| CE-E5 (Payments) | 5 | 2 | 1 | 0 | 8 | 🔴 |
| CE-E6 (Inventory) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| CE-E7 (OMS) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| CE-E8 (Fulfillment) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| CE-E9 (Returns) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| CE-E10 (Tax) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| CE-E11 (Search) | 1 | 3 | 4 | 0 | 8 | 🔴 |
| CE-E12 (Loyalty) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| CE-E13 (Reviews) | 1 | 4 | 1 | 2 | 8 | 🔴 |
| CE-E14 (Media CDN) | 1 | 4 | 3 | 0 | 8 | 🔴 |

### AI / ML Product

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| AE-E0 (LLM Inference) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| AE-E1 (Prompt Mgmt) | 3 | 3 | 2 | 0 | 8 | 🔴 |
| AE-E2 (RAG) | 0 | 6 | 2 | 0 | 8 | 🔴 |
| AE-E3 (Embeddings) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| AE-E4 (Fine-Tuning) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| AE-E5 (Vector DB) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| AE-E6 (Model Registry) | 3 | 4 | 0 | 0 | 7 | 🟠 |
| AE-E7 (MLOps) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| AE-E8 (Model Monitoring) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| AE-E9 (Content Moderation) | 5 | 2 | 1 | 0 | 8 | 🔴 |
| AE-E10 (Agents) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| AE-E11 (Conversation) | 1 | 3 | 3 | 1 | 8 | 🔴 |
| AE-E12 (Token Cost) | 1 | 3 | 3 | 0 | 7 | 🟠 |
| AE-E13 (AI Eval) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| AE-E14 (AI Governance) | 1 | 4 | 2 | 0 | 7 | 🟠 |

### Mobile Native

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| ME-E0 (Offline/Sync) | 3 | 3 | 2 | 0 | 8 | 🔴 |
| ME-E1 (Network/API) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| ME-E2 (Background Sync) | 0 | 4 | 3 | 0 | 7 | 🟠 |
| ME-E3 (Auth/Biometric) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| ME-E4 (Push Notif) | 0 | 4 | 3 | 1 | 8 | 🔴 |
| ME-E5 (Deep Linking) | 1 | 2 | 3 | 1 | 7 | 🟠 |
| ME-E6 (App Lifecycle) | 0 | 4 | 3 | 0 | 7 | 🟠 |
| ME-E7 (Performance) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| ME-E8 (Crash Reporting) | 1 | 6 | 1 | 0 | 8 | 🔴 |
| ME-E9 (App Store CI/CD) | 1 | 3 | 4 | 0 | 8 | 🔴 |
| ME-E10 (Permissions) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| ME-E11 (IAP) | 3 | 3 | 2 | 0 | 8 | 🔴 |
| ME-E12 (App Security) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| ME-E13 (Analytics) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| ME-E14 (App Updates) | 1 | 2 | 3 | 1 | 7 | 🟠 |

### IoT / Hardware

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| IE-E0 (Device Provisioning) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| IE-E1 (Device Twin) | 1 | 3 | 1 | 0 | 5 | 🟡 |
| IE-E2 (Telemetry/MQTT) | 1 | 3 | 2 | 0 | 6 | 🟠 |
| IE-E3 (OTA Firmware) | 2 | 2 | 2 | 0 | 6 | 🟠 |
| IE-E4 (Edge Compute) | 1 | 2 | 2 | 0 | 5 | 🟡 |
| IE-E5 (Time-Series Store) | 1 | 2 | 2 | 0 | 5 | 🟡 |
| IE-E6 (Command & Control) | 1 | 2 | 2 | 0 | 5 | 🟡 |
| IE-E7 (Fleet Management) | 0 | 2 | 2 | 1 | 5 | 🟡 |
| IE-E8 (Sensor Processing) | 1 | 2 | 1 | 0 | 4 | 🟡 |
| IE-E9 (IoT Security) | 2 | 3 | 0 | 0 | 5 | 🟡 |
| IE-E10 (Digital Twin) | 0 | 2 | 2 | 1 | 5 | 🟡 |
| IE-E11 (Asset Tracking) | 1 | 3 | 3 | 0 | 7 | 🟠 |
| IE-E12 (Alarm/Alerting) | 1 | 3 | 3 | 0 | 7 | 🟠 |
| IE-E13 (Device Lifecycle) | 2 | 4 | 1 | 0 | 7 | 🟠 |
| IE-E14 (Protocol Bridge) | 1 | 3 | 3 | 0 | 7 | 🟠 |

### Event-Driven / CQRS

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| VE-E0 (Event Store) | 6 | 1 | 1 | 0 | 8 | 🔴 |
| VE-E1 (Aggregate Root) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| VE-E2 (Command Handler) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| VE-E3 (Event Bus) | 4 | 4 | 0 | 0 | 8 | 🔴 |
| VE-E4 (Projection) | 3 | 5 | 0 | 0 | 8 | 🔴 |
| VE-E5 (Saga) | 3 | 4 | 1 | 0 | 8 | 🔴 |
| VE-E6 (Schema Registry) | 3 | 3 | 1 | 0 | 7 | 🟠 |
| VE-E7 (Idempotency) | 4 | 2 | 1 | 0 | 7 | 🟠 |
| VE-E8 (Event Replay) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| VE-E9 (Query Side) | 1 | 4 | 3 | 0 | 8 | 🔴 |
| VE-E10 (Microservices) | 2 | 5 | 1 | 0 | 8 | 🔴 |
| VE-E11 (DLQ) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| VE-E12 (Event Backup) | 2 | 4 | 1 | 0 | 7 | 🟠 |
| VE-E13 (Snapshot Store) | 0 | 5 | 2 | 0 | 7 | 🟠 |
| VE-E14 (Eventual Consistency UX) | 0 | 2 | 4 | 1 | 7 | 🟠 |

### Data / Analytics

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| DE-E0 (Ingestion) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| DE-E1 (Data Lake) | 2 | 3 | 3 | 0 | 8 | 🔴 |
| DE-E2 (ETL/ELT) | 4 | 4 | 0 | 0 | 8 | 🔴 |
| DE-E3 (Data Catalog) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| DE-E4 (Data Warehouse) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| DE-E5 (Data Quality) | 3 | 3 | 2 | 0 | 8 | 🔴 |
| DE-E6 (Data Lineage) | 1 | 4 | 1 | 1 | 7 | 🟠 |
| DE-E7 (Data Governance) | 4 | 4 | 0 | 0 | 8 | 🔴 |
| DE-E8 (BI/Dashboard) | 1 | 3 | 3 | 1 | 8 | 🔴 |
| DE-E9 (Semantic Layer) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| DE-E10 (Orchestration) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| DE-E11 (Reverse ETL) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| DE-E12 (Streaming) | 2 | 4 | 1 | 0 | 7 | 🟠 |
| DE-E13 (Data Privacy) | 4 | 3 | 0 | 0 | 7 | 🟠 |
| DE-E14 (FinOps) | 0 | 3 | 4 | 0 | 7 | 🟠 |

### Legacy / Mainframe

| Layer | C | H | M | L | Total | Heat |
|-------|---|---|---|---|-------|------|
| GE-E0 (CICS) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| GE-E1 (Batch Scheduler) | 1 | 3 | 2 | 0 | 6 | 🟠 |
| GE-E2 (COBOL) | 2 | 2 | 2 | 1 | 7 | 🟠 |
| GE-E3 (DB2/VSAM) | 1 | 4 | 2 | 0 | 7 | 🟠 |
| GE-E4 (CICS Tx) | 1 | 5 | 2 | 0 | 8 | 🔴 |
| GE-E5 (RACF) | 4 | 3 | 1 | 0 | 8 | 🔴 |
| GE-E6 (Batch/JCL) | 2 | 4 | 2 | 0 | 8 | 🔴 |
| GE-E7 (z/OS Network) | 2 | 3 | 2 | 0 | 7 | 🟠 |
| GE-E8 (MQ/Integration) | 1 | 6 | 1 | 0 | 8 | 🔴 |
| GE-E9 (DR/HA) | 1 | 6 | 1 | 0 | 8 | 🔴 |
| GE-E10 (Modernization) | 1 | 3 | 4 | 0 | 8 | 🔴 |
| GE-E11 (Compliance/SOX) | 4 | 4 | 0 | 0 | 8 | 🔴 |

---

## Critical Finding Hotspots (Top 20)

These are the industry × layer combinations with the **most Critical-severity findings**. Address these first during build.

| Rank | Industry | Layer | Critical Count | What's at Stake |
|------|----------|-------|----------------|-----------------|
| 1 | Fintech | FE-E12 (PCI-DSS) | 5 | Card data breach, PCI fines |
| 2 | Fintech | FE-E9 (Tx Auth) | 5 | Unauthorized transactions |
| 3 | EdTech | EE-E7 (FERPA/COPPA) | 5 | Student data violation, federal fines |
| 4 | E-commerce | CE-E5 (Payments) | 5 | Payment fraud, chargebacks |
| 5 | AI/ML | AE-E9 (Content Moderation) | 5 | Harmful AI output, brand damage |
| 6 | Fintech | FE-E5 (Settlement) | 4 | Money lost in clearing |
| 7 | Fintech | FE-E6 (Reg Reporting) | 4 | Regulatory fines, compliance failure |
| 8 | Fintech | FE-E11 (Audit Trail) | 4 | Audit failure, legal exposure |
| 9 | Fintech | FE-E13 (Open Banking) | 4 | API security breach |
| 10 | Healthcare | HE-E15 (Clinical Research) | 4 | Patient safety in trials, IRB violation |
| 11 | Legacy | GE-E5 (RACF) | 4 | Mainframe access breach |
| 12 | Legacy | GE-E11 (SOX) | 4 | SOX compliance failure |
| 13 | E-commerce | CE-E2 (Promotions) | 4 | Coupon abuse, revenue loss |
| 14 | E-commerce | CE-E4 (Checkout) | 4 | Cart abandonment, lost revenue |
| 15 | Event-CQRS | VE-E0 (Event Store) | 6 | Data loss, state corruption |
| 16 | Event-CQRS | VE-E3 (Event Bus) | 4 | Message loss, system failure |
| 17 | Data Analytics | DE-E2 (ETL/ELT) | 4 | Data corruption in pipeline |
| 18 | Data Analytics | DE-E7 (Data Governance) | 4 | Unauthorized data access |
| 19 | Data Analytics | DE-E13 (Data Privacy) | 4 | PII exposure, GDPR/DPDP fines |
| 20 | Mobile | ME-E12 (App Security) | 4 | Code tampering, IP theft |

---

*Next: Part 3 — How to Use This Matrix for Any Industry*
