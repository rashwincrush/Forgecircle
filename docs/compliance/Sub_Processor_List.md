# Sub-Processor List — ForgeCircle Sandbox

## Overview

This document lists all sub-processors used by ForgeCircle for the Sandbox Explorer feature.

## Sub-Processors

| Sub-Processor | Service | Data Location | Purpose | Data Types |
|---------------|---------|---------------|---------|-----------|
| **Amazon Web Services (AWS)** | Supabase hosting | ap-south-1 (Mumbai, India) | Database, auth, storage | All sandbox data |
| **Supabase** | PostgreSQL + Auth + Edge Functions | ap-south-1 (Mumbai, India) | Database, authentication, serverless functions | Lead data, session data, OTP codes |
| **Google Cloud Platform** | Firebase Cloud Messaging | Global (closest region) | Push notifications (if enabled) | Device tokens |
| **OpenAI** | GPT-4 API | US (data processed in US) | AI-assisted features (if enabled) | Anonymized text only |
| **Groq** | Llama 3 API | US (data processed in US) | AI-assisted features (if enabled) | Anonymized text only |

## Data Transfer Mechanism

- **AWS/Supabase:** Data stored in India (ap-south-1) — no cross-border transfer for India institutions
- **AWS/Supabase:** Data stored in Singapore (ap-southeast-1) — for SEA institutions
- **GCP/FCM:** Device tokens only — no personal data transferred
- **OpenAI/Groq:** Only anonymized text — no PII transferred. Consent obtained for AI features.

## Sub-Processor Changes

- ForgeCircle will provide 30 days' notice before adding or changing a sub-processor
- Institutions can object to a new sub-processor by emailing privacy@forgecircle.in
- Notice will be sent via email to all active institution contacts

## Security Certifications

| Sub-Processor | Certifications |
|---------------|---------------|
| AWS | SOC 2 Type II, ISO 27001, ISO 27017, ISO 27018, CSA STAR |
| Supabase | SOC 2 Type II (via AWS) |
| Google Cloud | SOC 2 Type II, ISO 27001, ISO 27017, ISO 27018 |
| OpenAI | SOC 2 Type II |
| Groq | SOC 2 Type II (in progress) |

## Contact

- **DPO:** privacy@forgecircle.in
- **Sub-processor updates:** Subscribe at privacy@forgecircle.in

---

*Last updated: 2026-08-03*
*Review cycle: Quarterly or upon sub-processor change*
