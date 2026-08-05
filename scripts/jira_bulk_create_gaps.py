#!/usr/bin/env python3
"""
Jira Bulk Issue Creator — ForgeCircle Customer-Facing Gaps
Creates 8 Epics → Tasks (by severity) → Sub-tasks (individual gaps)
Total: ~134 issues across 8 layers.

Usage: python3 scripts/jira_bulk_create_gaps.py
Credentials: ~/.atlassian_credentials (line 1: email, line 2: API token)
"""

import requests
import json
import time
import sys
import os

# ─── Config ───────────────────────────────────────────────────────────────────
JIRA_SITE = "https://forgeashsworkspace-43851024.atlassian.net"
PROJECT_KEY = "CIRCLE"
CREDS_FILE = os.path.expanduser("~/.atlassian_credentials")
DELAY_BETWEEN = 0.3  # seconds between API calls
DELAY_EVERY_5 = 1.0  # extra delay every 5 calls

# ─── Auth ─────────────────────────────────────────────────────────────────────
with open(CREDS_FILE, "r") as f:
    lines = f.read().strip().split("\n")
    EMAIL = lines[0].strip()
    TOKEN = lines[1].strip()

AUTH = (EMAIL, TOKEN)
HEADERS = {"Accept": "application/json", "Content-Type": "application/json"}

# ─── Issue counter ────────────────────────────────────────────────────────────
call_count = 0
created_count = 0
failed_count = 0


def api_call(method, endpoint, payload=None):
    global call_count, created_count, failed_count
    call_count += 1
    url = f"{JIRA_SITE}/rest/api/3{endpoint}"
    try:
        if method == "POST":
            resp = requests.post(url, auth=AUTH, headers=HEADERS, json=payload, timeout=30)
        elif method == "GET":
            resp = requests.get(url, auth=AUTH, headers=HEADERS, timeout=30)
        else:
            resp = requests.request(method, url, auth=AUTH, headers=HEADERS, json=payload, timeout=30)

        if call_count % 5 == 0:
            time.sleep(DELAY_EVERY_5)
        else:
            time.sleep(DELAY_BETWEEN)

        if resp.status_code in (200, 201):
            return resp.json()
        else:
            print(f"  ERROR {resp.status_code}: {resp.text[:200]}")
            failed_count += 1
            return None
    except Exception as e:
        print(f"  EXCEPTION: {e}")
        failed_count += 1
        return None


def create_issue(summary, issue_type, parent_key=None, description="", labels=None, priority=None):
    """Create a Jira issue and return its key."""
    global created_count
    fields = {
        "project": {"key": PROJECT_KEY},
        "summary": summary,
        "issuetype": {"name": issue_type},
    }
    if description:
        fields["description"] = {
            "type": "doc",
            "version": 1,
            "content": [
                {
                    "type": "paragraph",
                    "content": [{"type": "text", "text": description}]
                }
            ],
        }
    if labels:
        fields["labels"] = labels
    if priority:
        fields["priority"] = {"name": priority}
    if parent_key and issue_type in ("Task", "Sub-task", "Story"):
        fields["parent"] = {"key": parent_key}

    payload = {"fields": fields}
    result = api_call("POST", "/issue", payload)
    if result and "key" in result:
        created_count += 1
        print(f"  ✓ {result['key']}: {summary[:80]}")
        return result["key"]
    else:
        print(f"  ✗ FAILED: {summary[:80]}")
        return None


# ─── Data: All 134 gaps structured as Epics → Tasks → Sub-tasks ───────────────

EPICS = [
    {
        "key_ref": "epic_notif",
        "summary": "[Epic] Notification System — Push, Channels, Missing Triggers",
        "description": "10 customer-facing gaps in the notification system. Push notifications are completely non-functional (mock-only). WhatsApp/Telegram/SMS channels are stubs. 17 notification types have no firing path. Mobile preferences not synced.",
        "labels": ["notification-system", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] Push notifications completely non-functional (end-to-end stub)",
                "priority": "Highest",
                "labels": ["P0", "push-notifications"],
                "description": "The entire push notification channel is stubbed from end to end.\n\nBackend: send-external-notification/index.ts push channel is mock-only — logs to push_mock_outbox, never calls FCM API.\nMobile: Both Flutter (push_notification_service.dart:263) and Android (ForgeCircleMessagingService.kt:26) retrieve FCM tokens but never save them to push_tokens table (TODO comments).\n\nNo push notification has ever been delivered to any user.",
                "subtasks": [
                    "Implement FCM API integration in send-external-notification edge function (replace push_mock_outbox with real FCM v1 HTTP API call)",
                    "Wire Flutter push token registration — send FCM token to push_tokens table via Supabase upsert on app launch",
                    "Wire Android push token registration — send FCM token to push_tokens table in ForgeCircleMessagingService.kt",
                    "Add push_tokens table RLS policy for INSERT (authenticated users can register their own token)",
                    "Test end-to-end: trigger a notification → verify push delivered to device",
                ],
            },
            {
                "summary": "[P1] WhatsApp channel is a stub — never calls Meta API",
                "priority": "High",
                "labels": ["P1", "whatsapp"],
                "description": "send-whatsapp-notification/index.ts logs to whatsapp_mock_outbox table only. Never calls Meta WhatsApp Business API. Users who set WhatsApp number get nothing.",
                "subtasks": [
                    "Implement Meta WhatsApp Business API integration in send-whatsapp-notification edge function",
                    "Add WhatsApp template approval flow via Meta Business Manager",
                    "Replace whatsapp_mock_outbox logging with real API calls",
                    "Add error handling and retry logic for WhatsApp API failures",
                ],
            },
            {
                "summary": "[P1] Telegram channel has no implementation",
                "priority": "High",
                "labels": ["P1", "telegram"],
                "description": "No send-telegram-notification edge function exists. telegram_enabled column exists in notification_preferences but no sender implementation.",
                "subtasks": [
                    "Create send-telegram-notification edge function using Telegram Bot API",
                    "Implement Telegram bot token registration and chat_id storage",
                    "Wire dispatch_notification telegram channel to call the new edge function",
                ],
            },
            {
                "summary": "[P1] SMS channel has no implementation",
                "priority": "High",
                "labels": ["P1", "sms"],
                "description": "No SMS edge function or provider integration exists. send-external-notification routes to 'sms' channel but has no SMS sending implementation.",
                "subtasks": [
                    "Select SMS provider (Twilio, MSG91, or AWS SNS)",
                    "Create send-sms-notification edge function",
                    "Wire dispatch_notification sms channel to call the new edge function",
                    "Add SMS opt-in/opt-out compliance flow",
                ],
            },
            {
                "summary": "[P1] Mobile notification preferences not synced to backend",
                "priority": "High",
                "labels": ["P1", "mobile", "preferences"],
                "description": "Flutter app stores notification preferences in flutter_secure_storage locally. Never syncs to backend notification_preferences table. Web and mobile preferences are siloed — if a user changes preferences on web, it won't affect mobile push.",
                "subtasks": [
                    "Add API call in Flutter notification_preferences_service.dart to sync local preferences to backend",
                    "Add pull-on-app-launch to fetch backend preferences and merge with local",
                    "Add conflict resolution (last-write-wins or server-wins)",
                ],
            },
            {
                "summary": "[P1] 17 notification types have no firing path (no trigger, no edge function, no frontend call)",
                "priority": "High",
                "labels": ["P1", "missing-triggers"],
                "description": "These registry types have email templates + channels configured but NOTHING fires them:\nevent_created, event_published, event_updated, event_reminder, group_invite_received, interview_scheduled, job_deadline_alert, job_offer_response, mentor_approved, mentor_rejected, moderation_warning, offer_letter_received, offer_withdrawn, profile_approved, profile_rejected, reunion_reminder, support_ticket_reply",
                "subtasks": [
                    "Create trigger for event_created/event_published/event_updated on public.events table (INSERT/UPDATE → notify admins)",
                    "Create trigger for group_invite_received on public.group_invitations table (INSERT → notify invitee)",
                    "Create trigger for interview_scheduled — wire to set_application_status RPC when status=interview",
                    "Create trigger for job_deadline_alert — add cron job to check approaching deadlines",
                    "Create trigger for job_offer_response/offer_letter_received/offer_withdrawn — wire to send_offer_letter RPC",
                    "Create trigger for mentor_approved/mentor_rejected on public.profiles table (UPDATE of mentor_status)",
                    "Create trigger for moderation_warning — wire to admin warning function",
                    "Create trigger for profile_approved/profile_rejected on public.profiles table (UPDATE of approval_status)",
                    "Create trigger for reunion_reminder — wire to reunion-reminder-check cron",
                    "Create trigger for support_ticket_reply on public.support_tickets table (UPDATE/INSERT of reply)",
                    "Verify all 17 types now fire by testing each action",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_web",
        "summary": "[Epic] Web App — Billing, Silent Failures, Missing UI",
        "description": "30 customer-facing gaps in the React web app. Billing/payments entirely missing. Silent failure pattern across notification/news/DM/placement/mentorship. Profile capabilities UI missing. Smart digest not implemented. Messaging empty state missing.",
        "labels": ["web-app", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] Billing/payments not implemented — /billing renders FeatureUnavailable",
                "priority": "Highest",
                "labels": ["P0", "billing"],
                "description": "/billing route intentionally renders FeatureUnavailable component. Plan upgrade is manual only (creates support ticket). No Stripe/Razorpay integration despite payment tables existing in DB.",
                "subtasks": [
                    "Implement /billing page with current plan, usage, and invoice history",
                    "Integrate Stripe Checkout for plan upgrades and one-time payments",
                    "Implement Stripe webhook handler for payment success/failure",
                    "Replace PlanUpgradePage support-ticket flow with Stripe Checkout redirect",
                    "Add billing history and invoice download UI",
                ],
            },
            {
                "summary": "[P0] Onboarding role selection broken — role-setting function unavailable",
                "priority": "Highest",
                "labels": ["P0", "onboarding"],
                "description": "Users can be stuck in the wrong role because the role-setting function is unavailable in the active schema.",
                "subtasks": [
                    "Identify which role-setting RPC is missing from live DB",
                    "Create or restore the missing role-setting function in public schema",
                    "Test onboarding flow for all role types (student, alumni, employer, mentor, placement officer)",
                ],
            },
            {
                "summary": "[P1] Silent failures pattern — errors are console.warn only, not shown to users",
                "priority": "High",
                "labels": ["P1", "ux", "error-handling"],
                "description": "Notification, news, DM, placement, and mentorship errors are console.warn/console.error only. Users get no feedback when something fails silently.",
                "subtasks": [
                    "Add user-visible error toasts for notification fetch failures",
                    "Add user-visible error toasts for news feed failures",
                    "Add user-visible error toasts for DM send/receive failures",
                    "Add user-visible error toasts for placement module failures",
                    "Add user-visible error toasts for mentorship module failures",
                    "Add error boundary component to catch and display render errors",
                ],
            },
            {
                "summary": "[P1] Smart digest backend not implemented",
                "priority": "High",
                "labels": ["P1", "digest"],
                "description": "Weekly digest only covers job alerts. No messages, events, groups, or mentorship activity included.",
                "subtasks": [
                    "Extend send-weekly-digest edge function to include message summaries",
                    "Add event reminders and upcoming events to digest",
                    "Add group activity and mentorship updates to digest",
                    "Add user preference for digest content selection",
                ],
            },
            {
                "summary": "[P1] Profile capabilities status machine unused — RPCs exist but no frontend calls",
                "priority": "High",
                "labels": ["P1", "profile", "capabilities"],
                "description": "request_profile_capability, approve_profile_capability, reject_profile_capability RPCs exist in DB but no frontend code calls them. Users cannot request or manage capabilities.",
                "subtasks": [
                    "Add profile capabilities UI in Settings page",
                    "Wire request_profile_capability RPC to frontend button",
                    "Add admin approval/rejection UI for capability requests",
                    "Add capability status display on user profile",
                ],
            },
            {
                "summary": "[P2] Messaging lacks clear zero-conversation empty state",
                "priority": "Medium",
                "labels": ["P2", "messaging", "empty-state"],
                "description": "When a user has no conversations, the messaging page doesn't show a clear empty state with guidance.",
                "subtasks": [
                    "Design and implement zero-conversation empty state for messaging page",
                    "Add CTA to start a new conversation or browse directory",
                ],
            },
            {
                "summary": "[P3] Unused imports cause lint warnings after notification refactor",
                "priority": "Low",
                "labels": ["P3", "lint", "tech-debt"],
                "description": "RequestMentorshipButton.jsx (lines 7-8) and RequestsPanel.jsx (line 9) still import sendMentorshipNotification, notifyMentorshipRequestCreated, notifyMentorshipRequestResponded but calls are commented out.",
                "subtasks": [
                    "Remove unused imports from RequestMentorshipButton.jsx",
                    "Remove unused import from RequestsPanel.jsx",
                    "Remove dead code from groups.js (3 notification helper functions)",
                    "Remove dead code from dm.js (notifyDmRecipient function)",
                    "Remove dead code from ConnectionCTA.jsx (notifyConnectionAccepted function)",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_landing",
        "summary": "[Epic] Landing Page — Conversion Funnel, Auth, Legal",
        "description": "9 customer-facing gaps in the Next.js landing page. Login is simulated. Social login buttons have no action. Hero demo submission only shows alert(). Newsletter submission is a no-op. Footer legal links point to unbuilt routes. Schedule Demo button has no handler.",
        "labels": ["landing", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P1] /login is simulated — not connected to auth, sends to unbuilt route",
                "priority": "High",
                "labels": ["P1", "auth", "landing"],
                "description": "Landing /login page simulates success and redirects to a route the landing app does not build. Users cannot actually log in from the landing page.",
                "subtasks": [
                    "Connect landing /login to Supabase auth or redirect to web app login",
                    "Add proper error handling for failed login attempts",
                    "Add redirect back to landing after successful login",
                ],
            },
            {
                "summary": "[P1] Social login buttons have no action",
                "priority": "High",
                "labels": ["P1", "auth", "landing"],
                "description": "Google/LinkedIn social login buttons on landing page are non-functional — no onClick handler.",
                "subtasks": [
                    "Wire Google OAuth login button to Supabase auth.signInWithOAuth",
                    "Wire LinkedIn OAuth login button to Supabase auth.signInWithOAuth",
                    "Add loading states and error handling",
                ],
            },
            {
                "summary": "[P1] Hero demo submission only shows alert() — inconsistent with CTA form",
                "priority": "High",
                "labels": ["P1", "conversion", "landing"],
                "description": "Hero form merely closes and displays alert(). CTA form uses an edge function. Inconsistent demo capture — hero form leads are lost.",
                "subtasks": [
                    "Wire hero demo form to same edge function as CTA form",
                    "Add success/error toast instead of alert()",
                    "Add form validation matching CTA form",
                ],
            },
            {
                "summary": "[P1] Newsletter submission is a no-op",
                "priority": "High",
                "labels": ["P1", "conversion", "landing"],
                "description": "Newsletter signup form in footer does nothing — no API call, no confirmation.",
                "subtasks": [
                    "Wire newsletter form to lead-capture edge function or Supabase insert",
                    "Add success confirmation message",
                    "Add email validation",
                ],
            },
            {
                "summary": "[P1] Footer legal links point to unbuilt routes + Schedule Demo has no handler",
                "priority": "High",
                "labels": ["P1", "landing", "legal"],
                "description": "Footer legal links (Privacy, Terms, etc.) point to routes not built by the landing app. Footer Schedule Demo button has no onClick handler.",
                "subtasks": [
                    "Create privacy policy page on landing app",
                    "Create terms of service page on landing app",
                    "Wire Schedule Demo button to open demo booking modal or redirect to CTA section",
                    "Add Cookie Policy and GDPR compliance links",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_android",
        "summary": "[Epic] Android App — ComingSoon Placeholders, Mock Data, Offline",
        "description": "23 customer-facing gaps in the Android app. 23 core routes are ComingSoon placeholders. Dashboard uses hardcoded mock data. Password reset not wired. Onboarding profile completion not wired. No offline detection. Deep linking incomplete.",
        "labels": ["android", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] 23 core routes are ComingSoon placeholders",
                "priority": "Highest",
                "labels": ["P0", "android"],
                "description": "Job detail, posting, applications, alerts; directory/group/event detail; profile security/resume/privacy; pricing, upgrade, help, and contact routes all show ComingSoonScreen.",
                "subtasks": [
                    "Implement Job Detail screen with full job info and apply button",
                    "Implement Job Posting screen for employers",
                    "Implement Job Applications list screen for students",
                    "Implement Job Alerts screen",
                    "Implement Directory detail screen with profile view",
                    "Implement Group detail screen with posts and members",
                    "Implement Event detail screen with RSVP",
                    "Implement Profile Security settings screen",
                    "Implement Resume upload/manage screen",
                    "Implement Privacy settings screen",
                    "Implement Pricing/Plans screen",
                    "Implement Plan Upgrade flow",
                    "Implement Help/Support screen",
                    "Implement Contact screen",
                ],
            },
            {
                "summary": "[P0] Dashboard uses hardcoded mock data instead of repository data",
                "priority": "Highest",
                "labels": ["P0", "android", "dashboard"],
                "description": "DashboardViewModel.kt:47-75 returns hardcoded mock values. Users see fake stats, not their real data.",
                "subtasks": [
                    "Wire DashboardViewModel to fetch real data from Supabase",
                    "Add loading and error states for dashboard data",
                    "Add pull-to-refresh on dashboard",
                ],
            },
            {
                "summary": "[P0] Password reset and onboarding profile completion not wired",
                "priority": "Highest",
                "labels": ["P0", "android", "auth"],
                "description": "Password reset screen is an explicit placeholder. Onboarding profile completion is not wired to backend.",
                "subtasks": [
                    "Wire password reset to Supabase auth.resetPasswordForEmail",
                    "Wire onboarding profile completion to profiles table upsert",
                    "Add role selection in onboarding flow",
                ],
            },
            {
                "summary": "[P2] Android app has no offline detection",
                "priority": "Medium",
                "labels": ["P2", "android", "offline"],
                "description": "No connectivity detection, no offline banner, no sync queue. Flutter app has full offline support but Android app does not.",
                "subtasks": [
                    "Add network connectivity detection using ConnectivityManager",
                    "Add offline banner component",
                    "Add request queue for offline actions",
                    "Add sync-on-reconnect logic",
                ],
            },
            {
                "summary": "[P2] Android deep linking incomplete — opens MainActivity only",
                "priority": "Medium",
                "labels": ["P2", "android", "deep-link"],
                "description": "ForgeCircleMessagingService.kt:64-67 passes notification_type as intent extra but doesn't route to specific screens. Opens MainActivity only.",
                "subtasks": [
                    "Parse deep link routes from notification data",
                    "Implement navigation to job/event/message/detail screens from push notification tap",
                    "Add deep link handling for web URLs",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_flutter",
        "summary": "[Epic] Flutter App — Missing Modules, Stubs, Deep Links",
        "description": "17 customer-facing gaps in the Flutter app. 8 core modules are .gitkeep placeholders (mentorship, messaging, notifications, placement, news, company, admin). Cannot create jobs/events/groups. Event RSVP is a stub. No account recovery flow.",
        "labels": ["flutter", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] 8 core modules are .gitkeep placeholders with zero screens",
                "priority": "Highest",
                "labels": ["P0", "flutter"],
                "description": "Mentorship, Messaging, Notifications, Placement, Alumni Giving, News, Company, Admin modules have no screens at all — only .gitkeep files.",
                "subtasks": [
                    "Implement Mentorship module (request, accept, sessions, feedback)",
                    "Implement Messaging module (thread list, conversation, send)",
                    "Implement Notifications module (list, read/unread, preferences)",
                    "Implement Placement module (drives, eligibility, outcomes)",
                    "Implement Alumni Giving module (campaigns, contributions)",
                    "Implement News module (feed, article detail, publish)",
                    "Implement Company module (company profiles, employer dashboard)",
                    "Implement Admin module (user management, approvals, analytics)",
                ],
            },
            {
                "summary": "[P0] Cannot create jobs, events, or groups — only read-only list/detail",
                "priority": "Highest",
                "labels": ["P0", "flutter", "create"],
                "description": "Flutter app has read-only list/detail screens for jobs, events, groups but no create/post/apply capability.",
                "subtasks": [
                    "Add job posting form for employers",
                    "Add job application flow for students",
                    "Add event creation form for organizers",
                    "Add group creation form",
                    "Add group post creation",
                ],
            },
            {
                "summary": "[P0] Event RSVP is a stub — setState only, no backend call",
                "priority": "Highest",
                "labels": ["P0", "flutter", "events"],
                "description": "event_detail_screen.dart:62-72 only does setState(() => _hasRsvped = !…). No backend call to event_attendees table.",
                "subtasks": [
                    "Wire RSVP to Supabase event_attendees INSERT",
                    "Add RSVP cancellation",
                    "Add loading state during RSVP",
                    "Add error handling for RSVP failures",
                ],
            },
            {
                "summary": "[P1] Deep link navigation drift — references routes that don't exist",
                "priority": "High",
                "labels": ["P1", "flutter", "deep-link"],
                "description": "deep_link_service.dart references /messages and /notifications routes that do not exist in the Flutter app.",
                "subtasks": [
                    "Create /messages route in Flutter navigation",
                    "Create /notifications route in Flutter navigation",
                    "Update deep_link_service.dart to handle missing routes gracefully",
                ],
            },
            {
                "summary": "[P1] No account recovery, privacy, billing, or help screens",
                "priority": "High",
                "labels": ["P1", "flutter", "onboarding"],
                "description": "Password reset, onboarding profile completion, privacy settings, billing, and help screens are all absent from the Flutter app.",
                "subtasks": [
                    "Add password reset flow (Supabase auth.resetPasswordForEmail)",
                    "Add onboarding profile completion screen",
                    "Add privacy settings screen",
                    "Add billing/plan management screen",
                    "Add help/support contact screen",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_backend",
        "summary": "[Epic] Backend/Supabase — Missing RPCs, DB-Exists-UI-Missing, Email Templates",
        "description": "24 customer-facing gaps in the backend. 3 RPCs missing from live DB. Package/SaaS pricing not wired. Profile capabilities unused. Mentorship programs not wired. Google Calendar not wired. 23+ 'DB exists, UI missing' gaps. Email templates lack responsive CSS.",
        "labels": ["backend", "supabase", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] 3 RPCs missing from live DB — will error on specific admin/viewer actions",
                "priority": "Highest",
                "labels": ["P0", "rpc"],
                "description": "request_connection (has fallback to direct insert), get_outcome_leadership_summary_filtered (admin date-range filter will error), get_job_application_resume_path_for_viewer (resume viewer will error).",
                "subtasks": [
                    "Create get_outcome_leadership_summary_filtered RPC in public schema (date-range filtered version of existing summary)",
                    "Create get_job_application_resume_path_for_viewer RPC in public schema (secure resume path access)",
                    "Create request_connection RPC in public schema (or confirm fallback is sufficient)",
                    "Add contract tests for all 3 RPCs",
                ],
            },
            {
                "summary": "[P0] Package/SaaS pricing not wired — packages table lacks price columns, RPCs missing",
                "priority": "Highest",
                "labels": ["P0", "billing", "saas"],
                "description": "packages table lacks price_monthly_cents, price_annual_cents, currency. create_package/update_package/get_tenants_list RPCs do not exist.",
                "subtasks": [
                    "Add price_monthly_cents, price_annual_cents, currency columns to packages table",
                    "Create create_package RPC with authorization check (platform admin only)",
                    "Create update_package RPC with authorization check",
                    "Create get_tenants_list RPC for platform admin dashboard",
                    "Seed default package tiers with pricing",
                ],
            },
            {
                "summary": "[P0] Mentorship programs/plans not wired — tables exist with no frontend integration",
                "priority": "Highest",
                "labels": ["P0", "mentorship"],
                "description": "mentorship_programs and mentorship_plans tables exist in DB but mentorship.js API has no program RPCs. Users cannot create or manage structured mentorship programs.",
                "subtasks": [
                    "Create CRUD RPCs for mentorship_programs",
                    "Create CRUD RPCs for mentorship_plans",
                    "Add frontend API functions for programs/plans",
                    "Add UI for program creation and plan management",
                ],
            },
            {
                "summary": "[P0] Google Calendar integration not wired — table and RPC exist, no frontend usage",
                "priority": "Highest",
                "labels": ["P0", "calendar"],
                "description": "calendar_consent_audit table and update_calendar_consent RPC exist but no frontend code uses them. Users cannot sync events to Google Calendar.",
                "subtasks": [
                    "Add Google Calendar OAuth flow in frontend",
                    "Wire calendar consent to update_calendar_consent RPC",
                    "Add 'Add to Google Calendar' button on event detail",
                    "Implement calendar sync for mentorship sessions",
                ],
            },
            {
                "summary": "[P1] 23+ 'DB exists, UI missing' gaps — tables/RPCs built but never exposed to users",
                "priority": "High",
                "labels": ["P1", "gap-hunter"],
                "description": "Group resources, campaigns, placement eligibility rules, group post reactions, data export, cookie consent history, and 17+ other backend capabilities exist but have no frontend UI.",
                "subtasks": [
                    "Audit all tables/RPCs with no frontend calls — produce complete list",
                    "Prioritize by user impact (which missing capabilities matter most)",
                    "Create UI for group resources (file sharing within groups)",
                    "Create UI for placement eligibility rules",
                    "Create UI for group post reactions (like/comment)",
                    "Create UI for data export (GDPR compliance)",
                    "Create UI for cookie consent management",
                ],
            },
            {
                "summary": "[P2] Email templates lack responsive CSS — no media queries",
                "priority": "Medium",
                "labels": ["P2", "email", "responsive"],
                "description": "Email templates have viewport meta tags but no media queries. Fixed-width layout, not adaptive for small screens.",
                "subtasks": [
                    "Add responsive media queries to all 68 email templates",
                    "Add mobile-friendly button styles (min 44px touch target)",
                    "Test email rendering on iOS Mail, Gmail, Outlook mobile",
                ],
            },
            {
                "summary": "[P2] Expired/reused email action tokens show generic error with no recovery guidance",
                "priority": "Medium",
                "labels": ["P2", "email", "error-handling"],
                "description": "process-email-action/index.ts shows 'Token expired' or 'Token already used' with no guidance on what to do next.",
                "subtasks": [
                    "Add recovery instructions to expired token error page ('Use the dashboard to approve/reject instead')",
                    "Add 'already processed' confirmation for reused tokens ('This action was already completed successfully')",
                    "Add contact support link on error pages",
                ],
            },
            {
                "summary": "[P3] Hardcoded from address in weekly digest",
                "priority": "Low",
                "labels": ["P3", "email"],
                "description": "send-weekly-digest/index.ts:316 uses 'Alumni Portal <noreply@alumniportal.com>' instead of tenant-specific from address.",
                "subtasks": [
                    "Replace hardcoded from address with tenant-specific configured address",
                    "Add fallback to default from address if tenant has none configured",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_cross",
        "summary": "[Epic] Cross-Layer — Roles, Billing Authorization, Access Control",
        "description": "9 customer-facing gaps in cross-layer functionality. Package assignment lacks authorization check. Onboarding only handles 4 of 10+ roles. Sidebar tenantScoped logic blocks platform roles. Tenant-owner permissions misaligned.",
        "labels": ["cross-layer", "roles", "billing", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P0] Package assignment lacks authorization check — billing/entitlement risk",
                "priority": "Highest",
                "labels": ["P0", "billing", "security"],
                "description": "Unauthorized package-tier changes are possible. No authorization check on package assignment in current evidence.",
                "subtasks": [
                    "Add platform admin authorization check to all package assignment RPCs",
                    "Add audit log entry for all package tier changes",
                    "Add rate limiting on package change operations",
                    "Add test to verify non-admins cannot change package tiers",
                ],
            },
            {
                "summary": "[P0] Onboarding only handles 4 of 10+ roles — platform roles have no dashboard route",
                "priority": "Highest",
                "labels": ["P0", "onboarding", "roles"],
                "description": "Onboarding wizard only handles student, alumni, employer, mentor. Platform roles (platform admin, platform owner, tenant admin, tenant owner, etc.) have no dashboard route.",
                "subtasks": [
                    "Add all 10+ role types to onboarding wizard",
                    "Create dashboard routes for each platform role",
                    "Add role-specific onboarding flows",
                    "Test onboarding for each role type",
                ],
            },
            {
                "summary": "[P1] Sidebar tenantScoped logic blocks platform roles from tenant modules",
                "priority": "High",
                "labels": ["P1", "roles", "navigation"],
                "description": "Hybrid platform/tenant roles can be hidden from tenant features. Sidebar tenantScoped logic prevents platform roles from seeing tenant modules they should have access to.",
                "subtasks": [
                    "Audit sidebar tenantScoped logic for all role combinations",
                    "Fix hybrid role visibility (platform admin should see tenant modules)",
                    "Add role-based sidebar item visibility tests",
                ],
            },
            {
                "summary": "[P1] Tenant-owner experiences/permissions misaligned",
                "priority": "High",
                "labels": ["P1", "roles", "tenant"],
                "description": "Some tenant-owner experiences and permissions are misaligned — they can't do things they should be able to, or can do things they shouldn't.",
                "subtasks": [
                    "Audit all tenant-owner permissions against expected capabilities",
                    "Fix misaligned tenant-owner permissions",
                    "Add permission tests for tenant-owner role",
                ],
            },
        ],
    },
    {
        "key_ref": "epic_docs",
        "summary": "[Epic] Docs/Onboarding Baseline — Role Coverage, Dashboard Routes, Permission Alignment",
        "description": "12 customer-facing gaps in docs and onboarding baseline. Role coverage incomplete. Dashboard routes missing for platform roles. Permission alignment issues. Onboarding documentation gaps.",
        "labels": ["docs", "onboarding", "eagle-audit"],
        "tasks": [
            {
                "summary": "[P1] Role coverage incomplete — 4 of 10+ roles documented",
                "priority": "High",
                "labels": ["P1", "docs", "roles"],
                "description": "Only 4 roles have complete documentation and onboarding flows. The remaining 6+ roles have no docs.",
                "subtasks": [
                    "Document platform admin role and capabilities",
                    "Document platform owner role and capabilities",
                    "Document tenant admin role and capabilities",
                    "Document tenant owner role and capabilities",
                    "Document placement officer role and capabilities",
                    "Document all remaining roles",
                ],
            },
            {
                "summary": "[P2] Onboarding documentation gaps",
                "priority": "Medium",
                "labels": ["P2", "docs"],
                "description": "Onboarding documentation is incomplete — missing steps, unclear flows, no troubleshooting guide.",
                "subtasks": [
                    "Create complete onboarding guide for each role",
                    "Add troubleshooting section for common onboarding issues",
                    "Add screenshots and video walkthroughs",
                ],
            },
        ],
    },
]


# ─── Main execution ───────────────────────────────────────────────────────────

def main():
    print("=" * 80)
    print("ForgeCircle — Jira Bulk Issue Creator")
    print(f"Site: {JIRA_SITE}")
    print(f"Project: {PROJECT_KEY}")
    print(f"Epics: {len(EPICS)}")
    total_tasks = sum(len(e["tasks"]) for e in EPICS)
    total_subtasks = sum(len(t.get("subtasks", [])) for e in EPICS for t in e["tasks"])
    print(f"Tasks: {total_tasks}")
    print(f"Sub-tasks: {total_subtasks}")
    print(f"Total issues: {len(EPICS) + total_tasks + total_subtasks}")
    print("=" * 80)

    # Verify auth first
    print("\n[0] Verifying authentication...")
    myself = api_call("GET", "/myself")
    if not myself:
        print("FATAL: Authentication failed. Check ~/.atlassian_credentials")
        sys.exit(1)
    print(f"  Authenticated as: {myself.get('displayName', '?')}")

    # Verify project exists
    print(f"\n[1] Verifying project {PROJECT_KEY}...")
    project = api_call("GET", f"/project/{PROJECT_KEY}")
    if not project:
        print(f"FATAL: Project {PROJECT_KEY} not found")
        sys.exit(1)
    print(f"  Project: {project.get('name', '?')} ({project.get('key', '?')})")

    # Create epics
    print("\n[2] Creating Epics...")
    epic_keys = {}
    for epic in EPICS:
        key = create_issue(
            summary=epic["summary"],
            issue_type="Epic",
            description=epic["description"],
            labels=epic.get("labels", []),
        )
        epic_keys[epic["key_ref"]] = key

    # Create tasks and sub-tasks
    print("\n[3] Creating Tasks and Sub-tasks...")
    for epic in EPICS:
        epic_key = epic_keys.get(epic["key_ref"])
        if not epic_key:
            print(f"  SKIP: Epic {epic['key_ref']} was not created")
            continue

        print(f"\n  Epic: {epic_key} — {epic['summary'][:60]}")

        for task in epic["tasks"]:
            task_key = create_issue(
                summary=task["summary"],
                issue_type="Task",
                parent_key=epic_key,
                description=task.get("description", ""),
                labels=task.get("labels", []),
                priority=task.get("priority"),
            )
            if not task_key:
                continue

            for subtask_summary in task.get("subtasks", []):
                create_issue(
                    summary=subtask_summary,
                    issue_type="Sub-task",
                    parent_key=task_key,
                    labels=task.get("labels", []),
                )

    # Summary
    print("\n" + "=" * 80)
    print(f"COMPLETE — Created: {created_count}, Failed: {failed_count}, Total API calls: {call_count}")
    print("=" * 80)


if __name__ == "__main__":
    main()
