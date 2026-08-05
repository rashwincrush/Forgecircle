#!/usr/bin/env python3
"""
Jira Sub-task Recovery — Creates the 182 sub-tasks that failed due to ADF format issue.
Links sub-tasks to the task keys that were already created.
"""

import requests
import json
import time
import sys
import os

JIRA_SITE = "https://forgeashsworkspace-43851024.atlassian.net"
PROJECT_KEY = "CIRCLE"
CREDS_FILE = os.path.expanduser("~/.atlassian_credentials")
DELAY = 0.3

with open(CREDS_FILE, "r") as f:
    lines = f.read().strip().split("\n")
    EMAIL = lines[0].strip()
    TOKEN = lines[1].strip()

AUTH = (EMAIL, TOKEN)
HEADERS = {"Accept": "application/json", "Content-Type": "application/json"}
call_count = 0
created_count = 0
failed_count = 0


def create_subtask(summary, parent_key, labels=None):
    global call_count, created_count, failed_count
    call_count += 1
    fields = {
        "project": {"key": PROJECT_KEY},
        "summary": summary,
        "issuetype": {"name": "Sub-task"},
        "parent": {"key": parent_key},
    }
    if labels:
        fields["labels"] = labels
    payload = {"fields": fields}
    url = f"{JIRA_SITE}/rest/api/3/issue"
    try:
        resp = requests.post(url, auth=AUTH, headers=HEADERS, json=payload, timeout=30)
        if call_count % 5 == 0:
            time.sleep(1.0)
        else:
            time.sleep(DELAY)
        if resp.status_code == 201:
            data = resp.json()
            created_count += 1
            print(f"  ✓ {data['key']}: {summary[:70]}")
            return data["key"]
        else:
            print(f"  ✗ {resp.status_code}: {summary[:70]}")
            failed_count += 1
            return None
    except Exception as e:
        print(f"  EXC: {e}")
        failed_count += 1
        return None


# Map of task key → list of (summary, labels) for each sub-task
SUBTASKS = {
    # CIRCLE-1282: Push notifications P0
    "CIRCLE-1282": [
        ("Implement FCM API integration in send-external-notification edge function (replace push_mock_outbox with real FCM v1 HTTP API call)", ["P0", "push-notifications"]),
        ("Wire Flutter push token registration — send FCM token to push_tokens table via Supabase upsert on app launch", ["P0", "flutter"]),
        ("Wire Android push token registration — send FCM token to push_tokens table in ForgeCircleMessagingService.kt", ["P0", "android"]),
        ("Add push_tokens table RLS policy for INSERT (authenticated users can register their own token)", ["P0", "rls"]),
        ("Test end-to-end: trigger a notification → verify push delivered to device", ["P0", "testing"]),
    ],
    # CIRCLE-1283: WhatsApp P1
    "CIRCLE-1283": [
        ("Implement Meta WhatsApp Business API integration in send-whatsapp-notification edge function", ["P1", "whatsapp"]),
        ("Add WhatsApp template approval flow via Meta Business Manager", ["P1", "whatsapp"]),
        ("Replace whatsapp_mock_outbox logging with real API calls", ["P1", "whatsapp"]),
        ("Add error handling and retry logic for WhatsApp API failures", ["P1", "whatsapp"]),
    ],
    # CIRCLE-1284: Telegram P1
    "CIRCLE-1284": [
        ("Create send-telegram-notification edge function using Telegram Bot API", ["P1", "telegram"]),
        ("Implement Telegram bot token registration and chat_id storage", ["P1", "telegram"]),
        ("Wire dispatch_notification telegram channel to call the new edge function", ["P1", "telegram"]),
    ],
    # CIRCLE-1285: SMS P1
    "CIRCLE-1285": [
        ("Select SMS provider (Twilio, MSG91, or AWS SNS)", ["P1", "sms"]),
        ("Create send-sms-notification edge function", ["P1", "sms"]),
        ("Wire dispatch_notification sms channel to call the new edge function", ["P1", "sms"]),
        ("Add SMS opt-in/opt-out compliance flow", ["P1", "sms"]),
    ],
    # CIRCLE-1286: Mobile prefs sync P1
    "CIRCLE-1286": [
        ("Add API call in Flutter notification_preferences_service.dart to sync local preferences to backend", ["P1", "flutter", "preferences"]),
        ("Add pull-on-app-launch to fetch backend preferences and merge with local", ["P1", "flutter", "preferences"]),
        ("Add conflict resolution (last-write-wins or server-wins)", ["P1", "flutter", "preferences"]),
    ],
    # CIRCLE-1287: 17 missing notification types P1
    "CIRCLE-1287": [
        ("Create trigger for event_created/event_published/event_updated on public.events table (INSERT/UPDATE → notify admins)", ["P1", "missing-triggers"]),
        ("Create trigger for group_invite_received on public.group_invitations table (INSERT → notify invitee)", ["P1", "missing-triggers"]),
        ("Create trigger for interview_scheduled — wire to set_application_status RPC when status=interview", ["P1", "missing-triggers"]),
        ("Create trigger for job_deadline_alert — add cron job to check approaching deadlines", ["P1", "missing-triggers"]),
        ("Create trigger for job_offer_response/offer_letter_received/offer_withdrawn — wire to send_offer_letter RPC", ["P1", "missing-triggers"]),
        ("Create trigger for mentor_approved/mentor_rejected on public.profiles table (UPDATE of mentor_status)", ["P1", "missing-triggers"]),
        ("Create trigger for moderation_warning — wire to admin warning function", ["P1", "missing-triggers"]),
        ("Create trigger for profile_approved/profile_rejected on public.profiles table (UPDATE of approval_status)", ["P1", "missing-triggers"]),
        ("Create trigger for reunion_reminder — wire to reunion-reminder-check cron", ["P1", "missing-triggers"]),
        ("Create trigger for support_ticket_reply on public.support_tickets table (UPDATE/INSERT of reply)", ["P1", "missing-triggers"]),
        ("Verify all 17 types now fire by testing each action", ["P1", "missing-triggers", "testing"]),
    ],
    # CIRCLE-1288: Billing P0
    "CIRCLE-1288": [
        ("Implement /billing page with current plan, usage, and invoice history", ["P0", "billing"]),
        ("Integrate Stripe Checkout for plan upgrades and one-time payments", ["P0", "billing", "stripe"]),
        ("Implement Stripe webhook handler for payment success/failure", ["P0", "billing", "stripe"]),
        ("Replace PlanUpgradePage support-ticket flow with Stripe Checkout redirect", ["P0", "billing"]),
        ("Add billing history and invoice download UI", ["P0", "billing"]),
    ],
    # CIRCLE-1289: Onboarding role P0
    "CIRCLE-1289": [
        ("Identify which role-setting RPC is missing from live DB", ["P0", "onboarding"]),
        ("Create or restore the missing role-setting function in public schema", ["P0", "onboarding"]),
        ("Test onboarding flow for all role types (student, alumni, employer, mentor, placement officer)", ["P0", "onboarding", "testing"]),
    ],
    # CIRCLE-1290: Silent failures P1
    "CIRCLE-1290": [
        ("Add user-visible error toasts for notification fetch failures", ["P1", "error-handling"]),
        ("Add user-visible error toasts for news feed failures", ["P1", "error-handling"]),
        ("Add user-visible error toasts for DM send/receive failures", ["P1", "error-handling"]),
        ("Add user-visible error toasts for placement module failures", ["P1", "error-handling"]),
        ("Add user-visible error toasts for mentorship module failures", ["P1", "error-handling"]),
        ("Add error boundary component to catch and display render errors", ["P1", "error-handling"]),
    ],
    # CIRCLE-1291: Smart digest P1
    "CIRCLE-1291": [
        ("Extend send-weekly-digest edge function to include message summaries", ["P1", "digest"]),
        ("Add event reminders and upcoming events to digest", ["P1", "digest"]),
        ("Add group activity and mentorship updates to digest", ["P1", "digest"]),
        ("Add user preference for digest content selection", ["P1", "digest"]),
    ],
    # CIRCLE-1292: Profile capabilities P1
    "CIRCLE-1292": [
        ("Add profile capabilities UI in Settings page", ["P1", "profile", "capabilities"]),
        ("Wire request_profile_capability RPC to frontend button", ["P1", "profile"]),
        ("Add admin approval/rejection UI for capability requests", ["P1", "profile", "admin"]),
        ("Add capability status display on user profile", ["P1", "profile"]),
    ],
    # CIRCLE-1293: Messaging empty state P2
    "CIRCLE-1293": [
        ("Design and implement zero-conversation empty state for messaging page", ["P2", "messaging", "empty-state"]),
        ("Add CTA to start a new conversation or browse directory", ["P2", "messaging"]),
    ],
    # CIRCLE-1294: Unused imports P3
    "CIRCLE-1294": [
        ("Remove unused imports from RequestMentorshipButton.jsx", ["P3", "lint"]),
        ("Remove unused import from RequestsPanel.jsx", ["P3", "lint"]),
        ("Remove dead code from groups.js (3 notification helper functions)", ["P3", "tech-debt"]),
        ("Remove dead code from dm.js (notifyDmRecipient function)", ["P3", "tech-debt"]),
        ("Remove dead code from ConnectionCTA.jsx (notifyConnectionAccepted function)", ["P3", "tech-debt"]),
    ],
    # CIRCLE-1295: Landing /login P1
    "CIRCLE-1295": [
        ("Connect landing /login to Supabase auth or redirect to web app login", ["P1", "auth", "landing"]),
        ("Add proper error handling for failed login attempts", ["P1", "auth"]),
        ("Add redirect back to landing after successful login", ["P1", "auth"]),
    ],
    # CIRCLE-1296: Social login P1
    "CIRCLE-1296": [
        ("Wire Google OAuth login button to Supabase auth.signInWithOAuth", ["P1", "auth"]),
        ("Wire LinkedIn OAuth login button to Supabase auth.signInWithOAuth", ["P1", "auth"]),
        ("Add loading states and error handling", ["P1", "auth"]),
    ],
    # CIRCLE-1297: Hero demo P1
    "CIRCLE-1297": [
        ("Wire hero demo form to same edge function as CTA form", ["P1", "conversion"]),
        ("Add success/error toast instead of alert()", ["P1", "conversion"]),
        ("Add form validation matching CTA form", ["P1", "conversion"]),
    ],
    # CIRCLE-1298: Newsletter P1
    "CIRCLE-1298": [
        ("Wire newsletter form to lead-capture edge function or Supabase insert", ["P1", "conversion"]),
        ("Add success confirmation message", ["P1", "conversion"]),
        ("Add email validation", ["P1", "conversion"]),
    ],
    # CIRCLE-1299: Footer legal P1
    "CIRCLE-1299": [
        ("Create privacy policy page on landing app", ["P1", "legal"]),
        ("Create terms of service page on landing app", ["P1", "legal"]),
        ("Wire Schedule Demo button to open demo booking modal or redirect to CTA section", ["P1", "landing"]),
        ("Add Cookie Policy and GDPR compliance links", ["P1", "legal"]),
    ],
    # CIRCLE-1300: Android ComingSoon P0
    "CIRCLE-1300": [
        ("Implement Job Detail screen with full job info and apply button", ["P0", "android"]),
        ("Implement Job Posting screen for employers", ["P0", "android"]),
        ("Implement Job Applications list screen for students", ["P0", "android"]),
        ("Implement Job Alerts screen", ["P0", "android"]),
        ("Implement Directory detail screen with profile view", ["P0", "android"]),
        ("Implement Group detail screen with posts and members", ["P0", "android"]),
        ("Implement Event detail screen with RSVP", ["P0", "android"]),
        ("Implement Profile Security settings screen", ["P0", "android"]),
        ("Implement Resume upload/manage screen", ["P0", "android"]),
        ("Implement Privacy settings screen", ["P0", "android"]),
        ("Implement Pricing/Plans screen", ["P0", "android"]),
        ("Implement Plan Upgrade flow", ["P0", "android"]),
        ("Implement Help/Support screen", ["P0", "android"]),
        ("Implement Contact screen", ["P0", "android"]),
    ],
    # CIRCLE-1301: Android mock dashboard P0
    "CIRCLE-1301": [
        ("Wire DashboardViewModel to fetch real data from Supabase", ["P0", "android"]),
        ("Add loading and error states for dashboard data", ["P0", "android"]),
        ("Add pull-to-refresh on dashboard", ["P0", "android"]),
    ],
    # CIRCLE-1302: Android auth P0
    "CIRCLE-1302": [
        ("Wire password reset to Supabase auth.resetPasswordForEmail", ["P0", "android", "auth"]),
        ("Wire onboarding profile completion to profiles table upsert", ["P0", "android", "auth"]),
        ("Add role selection in onboarding flow", ["P0", "android", "auth"]),
    ],
    # CIRCLE-1303: Android offline P2
    "CIRCLE-1303": [
        ("Add network connectivity detection using ConnectivityManager", ["P2", "android", "offline"]),
        ("Add offline banner component", ["P2", "android"]),
        ("Add request queue for offline actions", ["P2", "android"]),
        ("Add sync-on-reconnect logic", ["P2", "android"]),
    ],
    # CIRCLE-1304: Android deep link P2
    "CIRCLE-1304": [
        ("Parse deep link routes from notification data", ["P2", "android", "deep-link"]),
        ("Implement navigation to job/event/message/detail screens from push notification tap", ["P2", "android"]),
        ("Add deep link handling for web URLs", ["P2", "android"]),
    ],
    # CIRCLE-1305: Flutter missing modules P0
    "CIRCLE-1305": [
        ("Implement Mentorship module (request, accept, sessions, feedback)", ["P0", "flutter"]),
        ("Implement Messaging module (thread list, conversation, send)", ["P0", "flutter"]),
        ("Implement Notifications module (list, read/unread, preferences)", ["P0", "flutter"]),
        ("Implement Placement module (drives, eligibility, outcomes)", ["P0", "flutter"]),
        ("Implement Alumni Giving module (campaigns, contributions)", ["P0", "flutter"]),
        ("Implement News module (feed, article detail, publish)", ["P0", "flutter"]),
        ("Implement Company module (company profiles, employer dashboard)", ["P0", "flutter"]),
        ("Implement Admin module (user management, approvals, analytics)", ["P0", "flutter"]),
    ],
    # CIRCLE-1306: Flutter create P0
    "CIRCLE-1306": [
        ("Add job posting form for employers", ["P0", "flutter"]),
        ("Add job application flow for students", ["P0", "flutter"]),
        ("Add event creation form for organizers", ["P0", "flutter"]),
        ("Add group creation form", ["P0", "flutter"]),
        ("Add group post creation", ["P0", "flutter"]),
    ],
    # CIRCLE-1307: Flutter RSVP P0
    "CIRCLE-1307": [
        ("Wire RSVP to Supabase event_attendees INSERT", ["P0", "flutter", "events"]),
        ("Add RSVP cancellation", ["P0", "flutter"]),
        ("Add loading state during RSVP", ["P0", "flutter"]),
        ("Add error handling for RSVP failures", ["P0", "flutter"]),
    ],
    # CIRCLE-1308: Flutter deep link P1
    "CIRCLE-1308": [
        ("Create /messages route in Flutter navigation", ["P1", "flutter", "deep-link"]),
        ("Create /notifications route in Flutter navigation", ["P1", "flutter"]),
        ("Update deep_link_service.dart to handle missing routes gracefully", ["P1", "flutter"]),
    ],
    # CIRCLE-1309: Flutter onboarding P1
    "CIRCLE-1309": [
        ("Add password reset flow (Supabase auth.resetPasswordForEmail)", ["P1", "flutter", "onboarding"]),
        ("Add onboarding profile completion screen", ["P1", "flutter"]),
        ("Add privacy settings screen", ["P1", "flutter"]),
        ("Add billing/plan management screen", ["P1", "flutter"]),
        ("Add help/support contact screen", ["P1", "flutter"]),
    ],
    # CIRCLE-1310: Backend missing RPCs P0
    "CIRCLE-1310": [
        ("Create get_outcome_leadership_summary_filtered RPC in public schema (date-range filtered version)", ["P0", "rpc"]),
        ("Create get_job_application_resume_path_for_viewer RPC in public schema (secure resume path access)", ["P0", "rpc"]),
        ("Create request_connection RPC in public schema (or confirm fallback is sufficient)", ["P0", "rpc"]),
        ("Add contract tests for all 3 RPCs", ["P0", "rpc", "testing"]),
    ],
    # CIRCLE-1311: Package pricing P0
    "CIRCLE-1311": [
        ("Add price_monthly_cents, price_annual_cents, currency columns to packages table", ["P0", "billing"]),
        ("Create create_package RPC with authorization check (platform admin only)", ["P0", "billing"]),
        ("Create update_package RPC with authorization check", ["P0", "billing"]),
        ("Create get_tenants_list RPC for platform admin dashboard", ["P0", "billing"]),
        ("Seed default package tiers with pricing", ["P0", "billing"]),
    ],
    # CIRCLE-1312: Mentorship programs P0
    "CIRCLE-1312": [
        ("Create CRUD RPCs for mentorship_programs", ["P0", "mentorship"]),
        ("Create CRUD RPCs for mentorship_plans", ["P0", "mentorship"]),
        ("Add frontend API functions for programs/plans", ["P0", "mentorship"]),
        ("Add UI for program creation and plan management", ["P0", "mentorship"]),
    ],
    # CIRCLE-1313: Google Calendar P0
    "CIRCLE-1313": [
        ("Add Google Calendar OAuth flow in frontend", ["P0", "calendar"]),
        ("Wire calendar consent to update_calendar_consent RPC", ["P0", "calendar"]),
        ("Add 'Add to Google Calendar' button on event detail", ["P0", "calendar"]),
        ("Implement calendar sync for mentorship sessions", ["P0", "calendar"]),
    ],
    # CIRCLE-1314: DB exists UI missing P1
    "CIRCLE-1314": [
        ("Audit all tables/RPCs with no frontend calls — produce complete list", ["P1", "gap-hunter"]),
        ("Prioritize by user impact (which missing capabilities matter most)", ["P1", "gap-hunter"]),
        ("Create UI for group resources (file sharing within groups)", ["P1", "gap-hunter"]),
        ("Create UI for placement eligibility rules", ["P1", "gap-hunter"]),
        ("Create UI for group post reactions (like/comment)", ["P1", "gap-hunter"]),
        ("Create UI for data export (GDPR compliance)", ["P1", "gap-hunter"]),
        ("Create UI for cookie consent management", ["P1", "gap-hunter"]),
    ],
    # CIRCLE-1315: Email responsive P2
    "CIRCLE-1315": [
        ("Add responsive media queries to all 68 email templates", ["P2", "email", "responsive"]),
        ("Add mobile-friendly button styles (min 44px touch target)", ["P2", "email"]),
        ("Test email rendering on iOS Mail, Gmail, Outlook mobile", ["P2", "email", "testing"]),
    ],
    # CIRCLE-1316: Email token errors P2
    "CIRCLE-1316": [
        ("Add recovery instructions to expired token error page", ["P2", "email", "error-handling"]),
        ("Add 'already processed' confirmation for reused tokens", ["P2", "email"]),
        ("Add contact support link on error pages", ["P2", "email"]),
    ],
    # CIRCLE-1317: Hardcoded from address P3
    "CIRCLE-1317": [
        ("Replace hardcoded from address with tenant-specific configured address", ["P3", "email"]),
        ("Add fallback to default from address if tenant has none configured", ["P3", "email"]),
    ],
    # CIRCLE-1318: Package auth P0
    "CIRCLE-1318": [
        ("Add platform admin authorization check to all package assignment RPCs", ["P0", "billing", "security"]),
        ("Add audit log entry for all package tier changes", ["P0", "billing", "security"]),
        ("Add rate limiting on package change operations", ["P0", "billing"]),
        ("Add test to verify non-admins cannot change package tiers", ["P0", "billing", "testing"]),
    ],
    # CIRCLE-1319: Onboarding roles P0
    "CIRCLE-1319": [
        ("Add all 10+ role types to onboarding wizard", ["P0", "onboarding", "roles"]),
        ("Create dashboard routes for each platform role", ["P0", "onboarding"]),
        ("Add role-specific onboarding flows", ["P0", "onboarding"]),
        ("Test onboarding for each role type", ["P0", "onboarding", "testing"]),
    ],
    # CIRCLE-1320: Sidebar tenantScoped P1
    "CIRCLE-1320": [
        ("Audit sidebar tenantScoped logic for all role combinations", ["P1", "roles", "navigation"]),
        ("Fix hybrid role visibility (platform admin should see tenant modules)", ["P1", "roles"]),
        ("Add role-based sidebar item visibility tests", ["P1", "roles", "testing"]),
    ],
    # CIRCLE-1321: Tenant-owner P1
    "CIRCLE-1321": [
        ("Audit all tenant-owner permissions against expected capabilities", ["P1", "roles", "tenant"]),
        ("Fix misaligned tenant-owner permissions", ["P1", "roles"]),
        ("Add permission tests for tenant-owner role", ["P1", "roles", "testing"]),
    ],
    # CIRCLE-1322: Role docs P1
    "CIRCLE-1322": [
        ("Document platform admin role and capabilities", ["P1", "docs", "roles"]),
        ("Document platform owner role and capabilities", ["P1", "docs"]),
        ("Document tenant admin role and capabilities", ["P1", "docs"]),
        ("Document tenant owner role and capabilities", ["P1", "docs"]),
        ("Document placement officer role and capabilities", ["P1", "docs"]),
        ("Document all remaining roles", ["P1", "docs"]),
    ],
    # CIRCLE-1323: Onboarding docs P2
    "CIRCLE-1323": [
        ("Create complete onboarding guide for each role", ["P2", "docs"]),
        ("Add troubleshooting section for common onboarding issues", ["P2", "docs"]),
        ("Add screenshots and video walkthroughs", ["P2", "docs"]),
    ],
}


def main():
    total = sum(len(v) for v in SUBTASKS.values())
    print("=" * 80)
    print(f"Sub-task Recovery — {total} sub-tasks across {len(SUBTASKS)} parent tasks")
    print("=" * 80)

    for parent_key, subtasks in SUBTASKS.items():
        print(f"\n  Parent: {parent_key} ({len(subtasks)} sub-tasks)")
        for summary, labels in subtasks:
            create_subtask(summary, parent_key, labels)

    print("\n" + "=" * 80)
    print(f"COMPLETE — Created: {created_count}, Failed: {failed_count}, API calls: {call_count}")
    print("=" * 80)


if __name__ == "__main__":
    main()
