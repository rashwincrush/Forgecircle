# Sales Tracking Template - FADOS V4
**Date:** 2026-06-16
**Purpose:** Track prospects, sales pipeline, and revenue
**Format:** Can be used as spreadsheet, CRM, or Notion/Airtable database

---

## PROSPECT DATABASE

### Column Structure

| Column | Type | Description |
|--------|------|-------------|
| College Name | Text | Name of institution |
| Contact Name | Text | Primary contact person |
| Title | Text | Contact's title (Principal, Registrar, etc.) |
| Email | Email | Contact email address |
| Phone | Phone | Contact phone number |
| Address | Text | College address |
| City | Text | City location |
| State | Text | State location |
| Type | Select | Private/Government/Aided/Deemed University |
| Students | Number | Total student count |
| Alumni | Number | Estimated alumni count |
| Source | Select | Referral/Cold Email/LinkedIn/Website/Conference |
| Date Added | Date | When prospect was added to database |
| Status | Select | New/Contacted/Demo Scheduled/Demo Attended/Trial Started/Negotiating/Closed Won/Closed Lost/Not Ready |
| Tier Interest | Select | Starter/Growth/Professional/Unknown |
| Budget | Select | <₹50K/₹50K-₹1L/₹1L-₹2L/₹2L+/Unknown |
| Timeline | Select | Immediate/This Quarter/This Year/Next Year/Unknown |
| Last Contact | Date | Date of last communication |
| Next Follow-Up | Date | Date for next follow-up |
| Notes | Text | General notes about the prospect |
| Objections | Text | Objections raised (budget, timing, committee, etc.) |
| Competitor | Text | If they're considering a competitor |
| Assigned To | Text | Sales person assigned (if team grows) |

---

## SALES PIPELINE STAGES

### Stage 1: New
**Definition:** Prospect added to database, no contact yet
**Actions Required:**
- Research college website
- Find decision maker contact
- Send initial cold email
- Make initial cold call

**Stage Duration Target:** 1-2 days

### Stage 2: Contacted
**Definition:** Sent initial email or made initial call, awaiting response
**Actions Required:**
- Send follow-up email after 3 days
- Send follow-up email after 7 days
- Make follow-up call after 14 days
- Final follow-up after 21 days

**Stage Duration Target:** 21 days max

### Stage 3: Demo Scheduled
**Definition:** Prospect agreed to see a demo
**Actions Required:**
- Send calendar invite
- Send prep materials
- Confirm demo 24 hours before
- Prepare demo environment

**Stage Duration Target:** 1-3 days

### Stage 4: Demo Attended
**Definition:** Demo completed, awaiting decision
**Actions Required:**
- Send follow-up email within 24 hours
- Send pricing proposal
- Address objections
- Schedule follow-up call

**Stage Duration Target:** 3-7 days

### Stage 5: Trial Started
**Definition:** Prospect started 30-day free trial
**Actions Required:**
- Handle setup and data import
- Provide onboarding support
- Check in weekly during trial
- Address technical issues
- Send trial reminder at day 25

**Stage Duration Target:** 30 days

### Stage 6: Negotiating
**Definition:** Trial completed, discussing pricing and terms
**Actions Required:**
- Send agreement
- Discuss discounts if needed
- Address final objections
- Get sign-off from committee if applicable

**Stage Duration Target:** 7-14 days

### Stage 7: Closed Won
**Definition:** Agreement signed, payment received
**Actions Required:**
- Update CRM with final details
- Schedule onboarding
- Create customer profile
- Send welcome email
- Start onboarding process

**Stage Duration Target:** N/A (final stage)

### Stage 8: Closed Lost
**Definition:** Prospect decided not to purchase
**Actions Required:**
- Document reason for loss
- Add to nurture list
- Send quarterly updates
- Re-engage after 6 months

**Stage Duration Target:** N/A (final stage)

### Stage 9: Not Ready
**Definition:** Prospect interested but timing/budget not right
**Actions Required:**
- Document reason
- Add to nurture list
- Send monthly updates
- Re-engage when timing is right

**Stage Duration Target:** N/A (holding stage)

---

## WEEKLY SALES ACTIVITY TRACKING

### Week of [Date]

**Outreach Activities:**
- Cold emails sent: [X]
- Cold calls made: [Y]
- Follow-up emails sent: [Z]
- Follow-up calls made: [A]

**Engagement Activities:**
- Demos scheduled: [X]
- Demos completed: [Y]
- Trials started: [Z]

**Pipeline Movement:**
- New prospects added: [X]
- Prospects moved to next stage: [Y]
- Deals closed won: [Z]
- Deals closed lost: [A]

**Time Spent:**
- Sales activities: [X] hours
- Admin/CRM: [Y] hours
- Total: [Z] hours

**Notes:**
- [Any observations, challenges, or wins from the week]

---

## MONTHLY SALES REPORT

### Month: [Month Year]

**Pipeline Summary:**
| Stage | Count | Value |
|-------|-------|-------|
| New | [X] | ₹[Y] |
| Contacted | [X] | ₹[Y] |
| Demo Scheduled | [X] | ₹[Y] |
| Demo Attended | [X] | ₹[Y] |
| Trial Started | [X] | ₹[Y] |
| Negotiating | [X] | ₹[Y] |
| **Total Pipeline** | **[X]** | **₹[Y]** |

**Closed This Month:**
- **Won:** [X] deals worth ₹[Y]
- **Lost:** [Z] deals worth ₹[A]

**Revenue This Month:**
- New ARR: ₹[X]
- One-time revenue (migration, branding): ₹[Y]
- **Total Revenue:** ₹[Z]

**Conversion Rates:**
- Contacted → Demo: [X]%
- Demo → Trial: [Y]%
- Trial → Won: [Z]%
- **Overall Conversion:** [A]%

**Sales Cycle Length:**
- Average days from first contact to close: [X] days
- Fastest close: [Y] days
- Slowest close: [Z] days

**Top Performing Sources:**
- Referrals: [X] deals, [Y]% conversion
- Cold Email: [X] deals, [Y]% conversion
- LinkedIn: [X] deals, [Y]% conversion
- Website: [X] deals, [Y]% conversion

**Objections Analysis:**
- Budget: [X] prospects
- Timing: [Y] prospects
- Committee approval: [Z] prospects
- Competitor: [A] prospects
- Other: [B] prospects

**Key Wins:**
- [Describe 2-3 key wins from the month]

**Key Learnings:**
- [Describe 2-3 key learnings from the month]

**Next Month Focus:**
- [Focus area 1]
- [Focus area 2]
- [Focus area 3]

---

## CUSTOMER DATABASE

### Column Structure

| Column | Type | Description |
|--------|------|-------------|
| Customer ID | Text | Unique customer identifier |
| College Name | Text | Name of institution |
| Contact Name | Text | Primary contact person |
| Email | Email | Contact email address |
| Phone | Phone | Contact phone number |
| Start Date | Date | When they became a customer |
| Tier | Select | Starter/Growth/Professional |
| Annual Price | Currency | Annual subscription price |
| Discount | Percentage | Discount applied |
| Final Price | Currency | Final annual price |
| Alumni Limit | Number | Alumni record limit |
| Add-Ons | Text | List of add-ons purchased |
| Implementation Fee | Currency | One-time implementation fee |
| Total First Year | Currency | Total first-year revenue |
| Payment Terms | Select | Annual/Monthly/One-time |
| Next Renewal Date | Date | When subscription renews |
| Status | Select | Active/Trial/Churned/Paused |
| Health Score | Select | Green/Yellow/Red |
| Last Check-In | Date | Date of last customer check-in |
| Notes | Text | Customer notes and feedback |

---

## CUSTOMER SUCCESS TRACKING

### Monthly Customer Health Check

**Customer:** [College Name]
**Date:** [Date]
**Account Manager:** [Name]

**Metrics:**
- Total alumni: [X]
- Registered alumni: [Y] ([Z]%)
- Active users (30 days): [A] ([B]%)
- Profile completion: [C]%
- Events created (month): [D]
- Jobs posted (month): [E]
- Mentorship requests (month): [F]

**Engagement Score:** [X]/100
**Satisfaction Score:** [Y]/100
**Usage Score:** [Z]/100
**Health Score:** [Overall]/100

**Green (80-100):** Healthy, monthly check-in
**Yellow (60-79):** Monitor, bi-weekly check-in
**Red (0-59):** Critical, weekly check-in

**Discussion Points:**
- [What's working well]
- [What needs improvement]
- [Feature requests]
- [Concerns or issues]

**Action Items:**
- [ ] [Action item 1]
- [ ] [Action item 2]
- [ ] [Action item 3]

**Next Check-In:** [Date]

---

## REVENUE TRACKING

### Monthly Revenue Summary

**Month:** [Month Year]

**Recurring Revenue (ARR):**
- Starter: [X] customers × ₹35,399 = ₹[Y]
- Growth: [X] customers × ₹94,399 = ₹[Y]
- Professional: [X] customers × ₹2,12,399 = ₹[Y]
- **Total ARR:** ₹[Z]

**One-Time Revenue:**
- Data migration: ₹[X]
- Custom branding: ₹[Y]
- Other services: ₹[Z]
- **Total One-Time:** ₹[A]

**Total Monthly Revenue:** ₹[B]

**Revenue by Tier:**
- Starter: [X]%
- Growth: [Y]%
- Professional: [Z]%

**Revenue by Source:**
- New customers: ₹[X]
- Renewals: ₹[Y]
- Upsells: ₹[Z]
- Add-ons: ₹[A]

---

## CHURN ANALYSIS

### Churn Log

| Customer | Tier | Churn Date | Reason | Action Taken |
|----------|------|------------|--------|--------------|
| [College 1] | [Tier] | [Date] | [Reason] | [Action] |
| [College 2] | [Tier] | [Date] | [Reason] | [Action] |

**Churn Reasons Analysis:**
- Price: [X]%
- Product fit: [Y]%
- Support: [Z]%
- Competitor: [A]%
- Institution closed: [B]%
- Other: [C]%

**Churn by Tier:**
- Starter: [X]%
- Growth: [Y]%
- Professional: [Z]%

**Churn Prevention Actions:**
- [Action 1 based on churn analysis]
- [Action 2 based on churn analysis]
- [Action 3 based on churn analysis]

---

## FORECASTING

### 3-Month Revenue Forecast

**Month 1: [Month Year]**
- Pipeline deals expected to close: [X]
- Expected revenue: ₹[Y]
- Confidence: [High/Medium/Low]

**Month 2: [Month Year]**
- Pipeline deals expected to close: [X]
- Expected revenue: ₹[Y]
- Confidence: [High/Medium/Low]

**Month 3: [Month Year]**
- Pipeline deals expected to close: [X]
- Expected revenue: ₹[Y]
- Confidence: [High/Medium/Low]

**Total 3-Month Forecast:** ₹[X]

### Quarterly Revenue Forecast

**Quarter: [Q Year]**
- Starting ARR: ₹[X]
- Expected new ARR: ₹[Y]
- Expected churn: -₹[Z]
- **Ending ARR:** ₹[A]

---

## ACTIVITY GOALS

### Weekly Activity Targets

**Outreach:**
- Cold emails: [X]/week
- Cold calls: [Y]/week
- Follow-ups: [Z]/week

**Engagement:**
- Demos scheduled: [X]/week
- Demos completed: [Y]/week
- Trials started: [Z]/week

**Pipeline:**
- New prospects added: [X]/week
- Deals moved to next stage: [Y]/week
- Deals closed: [Z]/week

### Monthly Activity Targets

**Outreach:**
- Cold emails: [X]/month
- Cold calls: [Y]/month
- Follow-ups: [Z]/month

**Engagement:**
- Demos scheduled: [X]/month
- Demos completed: [Y]/month
- Trials started: [Z]/month

**Pipeline:**
- New prospects added: [X]/month
- Deals closed won: [Y]/month
- Revenue target: ₹[Z]/month

---

## NOTION/AIRTABLE SETUP GUIDE

### Database 1: Prospects
**Fields:**
- College Name (Title)
- Contact Name (Text)
- Title (Select)
- Email (Email)
- Phone (Phone)
- Type (Select: Private/Government/Aided/Deemed)
- Students (Number)
- Alumni (Number)
- Source (Select)
- Status (Select)
- Tier Interest (Select)
- Budget (Select)
- Timeline (Select)
- Last Contact (Date)
- Next Follow-Up (Date)
- Notes (Text)
- Objections (Text)
- Competitor (Text)

### Database 2: Customers
**Fields:**
- College Name (Title)
- Contact Name (Text)
- Email (Email)
- Start Date (Date)
- Tier (Select)
- Annual Price (Currency)
- Discount (Number)
- Final Price (Formula)
- Alumni Limit (Number)
- Add-Ons (Text)
- Implementation Fee (Currency)
- Total First Year (Formula)
- Payment Terms (Select)
- Next Renewal Date (Date)
- Status (Select)
- Health Score (Select)
- Last Check-In (Date)
- Notes (Text)

### Database 3: Activities
**Fields:**
- Date (Date)
- Activity Type (Select: Email/Call/Demo/Trial)
- Prospect/Customer (Relation to Prospects/Customers)
- Outcome (Select)
- Notes (Text)
- Duration (Number)

### Database 4: Revenue
**Fields:**
- Date (Date)
- Customer (Relation to Customers)
- Type (Select: Recurring/One-Time)
- Amount (Currency)
- Tier (Select)
- Description (Text)

---

## SPREADSHEET SETUP GUIDE

### Sheet 1: Prospects
**Columns A-Z:**
- A: College Name
- B: Contact Name
- C: Title
- D: Email
- E: Phone
- F: Type
- G: Students
- H: Alumni
- I: Source
- J: Date Added
- K: Status
- L: Tier Interest
- M: Budget
- N: Timeline
- O: Last Contact
- P: Next Follow-Up
- Q: Notes
- R: Objections
- S: Competitor

### Sheet 2: Customers
**Columns A-Z:**
- A: College Name
- B: Contact Name
- C: Email
- D: Start Date
- E: Tier
- F: Annual Price
- G: Discount %
- H: Final Price
- I: Alumni Limit
- J: Add-Ons
- K: Implementation Fee
- L: Total First Year
- M: Payment Terms
- N: Next Renewal Date
- O: Status
- P: Health Score
- Q: Last Check-In
- R: Notes

### Sheet 3: Pipeline
**Columns A-Z:**
- A: Week
- B: New Prospects
- C: Contacted
- D: Demo Scheduled
- E: Demo Attended
- F: Trial Started
- G: Negotiating
- H: Closed Won
- I: Closed Lost
- J: Pipeline Value

### Sheet 4: Revenue
**Columns A-Z:**
- A: Month
- B: New ARR
- C: Recurring Revenue
- D: One-Time Revenue
- E: Total Revenue
- F: Customers
- G: Avg Revenue/Customer

---

*Generated: 2026-06-16 | Sales Tracking Template*
