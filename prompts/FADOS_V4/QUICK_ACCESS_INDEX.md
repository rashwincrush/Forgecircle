# QUICK ACCESS INDEX

## Fast Commands

- **Audit repo:** use `08_CODE_VALIDATION_MASTER.md`
- **Sell product:** use `04_SALES_POSITIONING_MASTER.md`
- **Price offer:** use `05_FINANCIAL_OPS_MASTER.md`
- **Write email:** use `11_EMAIL_COMMUNICATION_MASTER.md`
- **Make UI premium:** use `02_PRODUCT_DESIGN_UIUX_MASTER.md`
- **Plan SaaS architecture:** use `03_PRODUCT_DEV_ARCHITECTURE_MASTER.md`
- **Close handover:** use `10_PROJECT_HANDOVER_MASTER.md`
- **Check truth:** use `12_CREDIBILITY_AUDIT_MASTER.md`
- **Founder decision:** use `01_FOUNDER_LEADERSHIP_OS_MASTER.md` or `09_OPERATIONAL_STRATEGY_MASTER.md`

## Suggested Prompt Stack for Devin

### Deep audit + fix
1. `08_CODE_VALIDATION_MASTER.md`
2. Add your repo-specific ask
3. Start with Discovery Mode
4. Move to Fix Mode only after reading the gap matrix

### Sales from repo
1. `04_SALES_POSITIONING_MASTER.md`
2. Ask it to scan docs/repo for buyer-visible modules
3. Generate deck/email/WhatsApp/demo/objections

### Handover
1. `10_PROJECT_HANDOVER_MASTER.md`
2. Ask for documentation/access/KT/sign-off pack
3. Run `12_CREDIBILITY_AUDIT_MASTER.md` on the final claims

---

## V2 Quick Access Additions

- `14_MCP_LIVE_DATA_WIRING_GUIDE.md` — active MCP routing for Datadog, PostHog, Supabase, release evidence.
- `15_FADOS_50_OS_PERSONA_EXPANSION.md` — 50 specialized OS layer under the 13 masters.
- `16_VALIDATION_GATE_HANDOFF_PROTOCOL.md` — cross-persona validation gates and handoff packets.
- `17_DEEP_SECURITY_DEBUG_PLAYBOOK.md` — incident, security, and deep debug playbook.

Fast commands:

- `@DebugDeep:` for live error/root-cause/debug work.
- `@DatabaseAudit:` for Supabase/RLS/schema/storage truth.
- `@UIUXAudit:` for PostHog/Datadog/browser-based UX truth.
- `@SecurityAudit:` for threat model and release-blocking security review.
- `@Council:` for multi-persona review.


## V3 Thread-Aware Commands

- `@DebugDeep: use thread + MCP logs to debug [issue]`
- `@Council: use prior handoff packets and decide [decision]`
- `@SalesGTM: use customer/product context from thread and create [asset]`
- `@PricingArchitect: use prior pricing and scope history to quote [offer]`
- `@HandoverOS: use all prior delivery evidence to prepare [handover]`
