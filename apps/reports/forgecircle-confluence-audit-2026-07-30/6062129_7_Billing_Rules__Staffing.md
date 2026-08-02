---
id: "6062129"
title: "7. Billing Rules & Staffing"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6062129
---

# 7. Billing Rules & Staffing

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**Pricing numbers are deferred.** This page covers billing structure (who is billable, who is free) and staffing counts only. Actual pricing per seat will be defined in a separate phase.

## Billable vs Free

### Billable Roles (per seat, only when approved)

| Role | Billable? | Condition |
| --- | --- | --- |
| `alumni` | **Yes** | Only when `profile_approval_status = 'approved'` |
| `student` | **Yes** | Only when `profile_approval_status = 'approved'` |

### Free Roles (not counted in billing)

| Role | Free? | Notes |
| --- | --- | --- |
| `institute_owner` | Yes | 1 per tenant, always free |
| `tenant_admin` | Yes | 1-2 per tenant, always free |
| `admin` | Yes | 1-3 per tenant, always free |
| `placement_officer` | Yes | 3-5 per tenant, always free |
| `employer` | Yes | Free, unlimited — no per-seat charge |
| All 5 platform roles | Yes | ForgeCircle staff, never billable to tenants |
| Pending users | Yes | Only approved users are counted for billing |

**Billing-for-ghosts fix:** Only users with `profile_approval_status = 'approved'` are counted as billable seats. Pending users are free. This prevents tenants from being billed for users who registered but were never approved.

## Bundle Discount

| Item | Detail |
| --- | --- |
| Bundle | Complete Campus = Alumni Connect + Placements + cross-module features + all add-ons |
| Discount approach | 15-25% discount vs buying both standalone packages separately |
| Actual numbers | **Deferred** — to be defined in pricing phase |

## Staffing Counts by Package

### Alumni Connect

| Role | Count | Billable |
| --- | --- | --- |
| institute_owner | 1 | No |
| tenant_admin | 1-2 | No |
| admin | 1-2 | No |
| alumni | ~10,000 | **Yes** |
| **Total non-billable staff** | **3-4** |  |
| **Total billable seats** | **~10,000** |  |

### Placements

| Role | Count | Billable |
| --- | --- | --- |
| institute_owner | 1 | No |
| tenant_admin | 1-2 | No |
| admin | 1-2 | No |
| placement_officer | 3-5 | No |
| student | 2,000-3,000 | **Yes** |
| employer | unlimited | No |
| **Total non-billable staff** | **6-8** |  |
| **Total billable seats** | **2,000-3,000** |  |

### Complete Campus

| Role | Count (single campus) | Count (multi-campus) | Billable |
| --- | --- | --- | --- |
| institute_owner | 1 | 1 | No |
| tenant_admin | 1-2 | 2-3 | No |
| admin | 2-3 | 3-5 | No |
| placement_officer | 3-5 | 5-10 | No |
| alumni | ~10,000 | ~30,000 | **Yes** |
| student | 2,000-3,000 | 5,000-10,000 | **Yes** |
| employer | unlimited | unlimited | No |
| **Total non-billable staff** | **7-10** | **12-20** |  |
| **Total billable seats** | **~12,000-13,000** | **~35,000-40,000** |  |

**Scaling rule:** When a tenant grows, increase the count of `admin` and `placement_officer` roles — NOT the number of role types. The 7 roles stay constant; only the headcount per role scales.
