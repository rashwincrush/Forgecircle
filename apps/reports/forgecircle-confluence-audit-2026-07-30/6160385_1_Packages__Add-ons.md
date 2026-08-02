---
id: "6160385"
title: "1. Packages & Add-ons"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6160385
---

# 1. Packages & Add-ons

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

## Packages (3)

| # | Package | Who It's For | What's Included |
| --- | --- | --- | --- |
| 1 | **Alumni Connect** | Institutes focused on alumni engagement only | Alumni directory, groups/chapters, events, news, messaging, mentorship (alumni-alumni), job portal (referral mode) |
| 2 | **Placements** | Institutes focused on campus placements only | Placement drives, company CRM, applicant tracking, batch eligibility, placement reports, job portal (ATS mode), groups (placement), events, news, messaging |
| 3 | **Complete Campus** (bundle) | Institutes that want both alumni + placements | Everything in Alumni Connect + everything in Placements + cross-module analytics, alumni→student mentorship, alumni job posting for students, all add-ons included |

**Career Services Suite package was discarded** — it was a niche use case that didn't justify a separate package.

## Add-ons (3)

| # | Add-on | Available On | What It Does |
| --- | --- | --- | --- |
| 1 | **Alumni Giving** | Alumni Connect, Complete Campus | Donation campaigns, fundraising tracking, giver recognition |
| 2 | **Accreditation** | Placements, Complete Campus | NAAC/NBA compliance reports, evidence collection, audit trails |
| 3 | **Languages** | Any package | Multi-language support for the platform UI |

**Complete Campus includes all 3 add-ons.** Standalone packages can add their respective add-ons separately.

**Add-on restrictions are natural segmentation** — Alumni Giving makes no sense on Placements (no alumni), Accreditation makes no sense on Alumni Connect (no placement data). These are not arbitrary restrictions.

## Upgrade Paths

| From | To | Path |
| --- | --- | --- |
| Alumni Connect | Complete Campus | Upgrade — add Placements features + cross-module |
| Placements | Complete Campus | Upgrade — add Alumni features + cross-module |
| Alumni Connect | Placements | **Not supported** — must upgrade to Complete Campus |

**No downgrade path.** Once a tenant is on Complete Campus, they cannot drop to a standalone package.

## Sales Motion

| Motion | Detail |
| --- | --- |
| Land-and-expand | Standalone packages can be approved within Principal's authority. Complete Campus may require committee approval due to broader scope and cost. |
| 3-tier model validation | Research confirmed HubSpot, Atlassian, Zendesk, Microsoft 365 all use the 2-standalone + 1-bundle pattern successfully. |

## Package-to-Role Mapping

| Role | Alumni Connect | Placements | Complete Campus |
| --- | --- | --- | --- |
| `institute_owner` | Yes | Yes | Yes |
| `tenant_admin` | Yes | Yes | Yes |
| `admin` | Yes | Yes | Yes |
| `placement_officer` | No | Yes | Yes |
| `alumni` | Yes | No | Yes |
| `student` | No | Yes | Yes |
| `employer` | No | Yes | Yes |

## Capability Availability by Package

| Capability | Alumni Connect | Placements | Complete Campus |
| --- | --- | --- | --- |
| `is_mentor` | Yes | No | Yes |
| `is_mentee` | No | Yes | Yes |
| `is_event_organizer` | Yes | Yes | Yes |
