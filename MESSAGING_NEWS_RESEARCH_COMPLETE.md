# MESSAGING & NEWS MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Messaging & News modules ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | UI-only — zero backend enforcement. |
| **Feature Flags** | 2 flags: `messaging_enabled` (DMs), `news_enabled` (news feed). |
| **Messaging Roles** | All approved roles can message. Employer messaging is allowed but may be restricted by group rules. |
| **News Roles** | All approved roles can read. Only admin/super_admin can create/edit. |
| **Sub-modules** | 2 modules: Messaging (3 sub-modules) + News (2 sub-modules). |
| **Real-time** | Messaging uses Supabase realtime subscriptions. News is static content. |

---

## 1. MESSAGING MODULE

### 1.1 Feature Flags

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `messaging_enabled` | `true` | Entire `/messages` route + nav | `App.js:466`, `Navigation.js:56` |

### 1.2 Roles & Permissions

| Role | Send Messages? | Receive Messages? | Start Conversations? |
|------|---------------|-------------------|---------------------|
| `student` | Yes | Yes | Yes |
| `alumni` | Yes | Yes | Yes |
| `employer` | Yes | Yes | Yes |
| `admin` | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes |

**Permission:** `message:users` — all approved users have this.

**Note:** While employers CAN message, group-specific rules may block them from commenting in groups.

### 1.3 Module -> Feature Tree

```
MODULE: Messaging
|
|- SUB-MODULE 1: Conversations
|  |- FEATURE 1.1: Conversation List
|  |  |- SUB: Sidebar with all conversations
|  |  |- SUB: Unread count badges
|  |  |- SUB: Last message preview
|  |  |- SUB: Online status indicators
|  |- FEATURE 1.2: Start Conversation
|     |- SUB: Search users
|     |- SUB: Select recipient
|     |- SUB: Auto-created via mentorship trigger
|
|- SUB-MODULE 2: Chat Window
|  |- FEATURE 2.1: Message Display
|  |  |- SUB: Message bubbles (sent/received)
|  |  |- SUB: Timestamp
|  |  |- SUB: Read receipts
|  |  |- SUB: Typing indicators
|  |- FEATURE 2.2: Send Message
|  |  |- SUB: Text input
|  |  |- SUB: Send button
|  |- FEATURE 2.3: Real-time Updates
|     |- SUB: Supabase realtime subscription
|     |- SUB: Auto-scroll to latest
|     |- SUB: New message notifications
|
|- SUB-MODULE 3: Mentorship Chat Bridge
   |- FEATURE 3.1: Auto-Thread Creation
   |  |- SUB: Trigger on mentorship_relationships insert
   |  |- SUB: DM thread for mentor/mentee pair
   |- FEATURE 3.2: Mentorship Context
      |- SUB: Conversation linked to relationship_id
```

### 1.4 Database Tables

| Table | Purpose |
|-------|---------|
| `conversations` | Chat threads |
| `conversation_participants` | User -> conversation mapping |
| `messages` | Individual messages |
| `dm_threads` | Direct message threads (legacy overlap) |
| `dm_messages` | DM messages (legacy overlap) |
| `dm_participants` | DM thread participants |

**Note:** There is potential overlap between `conversations` + `messages` (newer) and `dm_threads` + `dm_messages` (older). The mentorship bridge uses `conversations`.

---

## 2. NEWS MODULE

### 2.1 Feature Flags

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `news_enabled` | `true` | Entire `/news/*` route + nav | `App.js:510`, `Navigation.js:55` |

### 2.2 Roles & Permissions

| Role | Read News? | Create News? | Edit News? | Delete News? |
|------|-----------|-------------|------------|-------------|
| `student` | Yes | **No** | **No** | **No** |
| `alumni` | Yes | **No** | **No** | **No** |
| `employer` | Yes | **No** | **No** | **No** |
| `admin` | Yes | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes | Yes |

**Permission:** `access:news` — all approved users have this for reading.

Admin news creation uses `access:all` permission.

### 2.3 Module -> Feature Tree

```
MODULE: News
|
|- SUB-MODULE 1: News Discovery
|  |- FEATURE 1.1: News Feed
|  |  |- SUB: Article cards (image, title, excerpt, date)
|  |  |- SUB: Pagination
|  |  |- SUB: Category filter
|  |- FEATURE 1.2: Article Detail
|     |- SUB: Full article content
|     |- SUB: Author info
|     |- SUB: View count
|     |- SUB: Related articles
|
|- SUB-MODULE 2: Admin News Management
   |- FEATURE 2.1: Create Article
   |  |- SUB: Title, excerpt, content (rich text)
   |  |- SUB: Featured image upload
   |  |- SUB: Category selection
   |  |- SUB: Publish now/schedule
   |- FEATURE 2.2: Edit Article
   |  |- SUB: Modify all fields
   |  |- SUB: Update image
   |- FEATURE 2.3: Manage Articles
      |- SUB: List all articles
      |- SUB: Publish/unpublish
      |- SUB: Delete article
      |- SUB: Featured/pinned toggle
```

### 2.4 Database Tables

| Table | Purpose |
|-------|---------|
| `news` | News articles |
| `news_categories` | Category definitions |

---

## 3. KNOWN GAPS

### 3.1 P2 — Dual Messaging Table Structure

Both `conversations` + `messages` AND `dm_threads` + `dm_messages` exist. The frontend appears to use `conversations` + `messages` for mentorship-linked chat, but there may be drift.

### 3.2 P3 — No Message Encryption

Messages are stored in plain text in the database. No end-to-end encryption is implemented.

### 3.3 P3 — News No Scheduling UI

The `news` table may support scheduled publishing, but the Admin News UI may not expose this feature.

---

## 4. CLAIMSAFETY CHECKPOINT

```
Status:         proven (messaging open to all approved roles)
                proven (news read open to all, write admin-only)
                proven (mentorship auto-creates DM threads)
                proven (dual messaging table structure)
                unknown (which messaging table pair is canonical)
                unknown (whether news scheduling UI exists)

Allowed claim:  Messaging is open to all approved users with real-time
                delivery. News is admin-authored, user-readable.

Forbidden claim: Messages are end-to-end encrypted.
                News can be created by non-admin users.

Next action:    1. Consolidate messaging tables
                2. Add E2EE if required for privacy compliance
                3. Verify news scheduling UI completeness
```

---

## 5. KEY SOURCE FILES

### Messaging
- `frontend/src/App.js:466-471` — Messages route
- `frontend/src/components/Messages/MessagingSystem.js` — Main messaging
- `frontend/src/components/Messages/ChatWindow.js` — Chat UI
- `schema.sql:25102` — `conversations` table
- `schema.sql:25118` — `messages` table

### News
- `frontend/src/App.js:510-518` — News routes
- `frontend/src/pages/NewsPage.js` — News feed
- `frontend/src/pages/NewsDetailPage.js` — Article detail
- `frontend/src/pages/AdminNewsPage.js` — Admin news manager
- `frontend/src/components/Dashboard/NewsWidget.js` — Dashboard widget
