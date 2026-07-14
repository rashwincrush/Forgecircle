# Setup Checklist — ForgeCircle Loop

Complete step-by-step guide to wire up the zero-API persona review loop.

---

## Phase 1: Hammerspoon (DONE)

| # | Step | Status |
|---|---|---|
| 1 | Install Hammerspoon 1.1.1 | ✅ Done (via Homebrew) |
| 2 | Grant Accessibility permission | ✅ Done |
| 3 | Load `~/.hammerspoon/init.lua` | ✅ Done |
| 4 | Load `automation/forgecircle-loop/hammerspoon-loop.lua` | ✅ Done |
| 5 | Verify HTTP server on `localhost:8787` | ✅ Done |
| 6 | Verify ⌘⌥P, ⌘⌥G, ⌘⌥C, ⌘⌥R keybinds | ✅ Done |
| 7 | Update `n8nSecret` in hammerspoon-loop.lua | ⬜ TODO — change `CHANGE_ME_TO_A_RANDOM_STRING` to a real secret |
| 8 | Update `githubSecret` in hammerspoon-loop.lua | ⬜ TODO — change `CHANGE_ME_GITHUB_WEBHOOK_SECRET` to a real secret |
| 9 | Update `n8nReviewWebhook` URL | ⬜ TODO — set to your n8n webhook URL |

**To reload after editing config:** Press ⌘⌥R or run `hs -c 'hs.reload()'`

---

## Phase 2: Supabase Migration

| # | Step | How |
|---|---|---|
| 1 | Open ForgeCircle Supabase dashboard | https://supabase.com/dashboard/project/forgecircle |
| 2 | Go to SQL Editor | New query |
| 3 | Paste the migration SQL | Contents of `automation/forgecircle-loop/supabase-migration.sql` |
| 4 | Run the migration | Click Run |
| 5 | Verify tables created | Check Tables tab — should see `review_queue`, `review_results`, `persona_test_runs` |
| 6 | Verify RPC functions | Check Functions tab — should see `get_pending_review`, `get_review_results`, `is_review_complete`, `get_overall_verdict` |
| 7 | Verify RLS policies | Check Auth → Policies — each table should have anon SELECT + INSERT policies |

**Note:** This migration uses `SECURITY DEFINER` on the helper functions so ChatGPT/Claude Desktop can call them via MCP with the anon key.

---

## Phase 3: ChatGPT Desktop — Supabase MCP

| # | Step | How |
|---|---|---|
| 1 | Open ChatGPT Desktop settings | Settings → Connectors / MCP |
| 2 | Add Supabase MCP server | URL: `https://forgecircle.supabase.co` (or use the Supabase MCP connector if available) |
| 3 | Set API key | Use the ForgeCircle Supabase anon key (safe for client-side, RLS is the perimeter) |
| 4 | Test connection | Ask ChatGPT: "Can you list tables in my Supabase database?" |
| 5 | Verify read access | Ask: "Query the review_queue table and show me any pending entries" |
| 6 | Verify write access | Ask: "Insert a test row into review_results with persona_name='test', verdict='APPROVED'" then delete it |

**If ChatGPT Desktop doesn't have native Supabase MCP:** Use the Supabase MCP server URL format:
```json
{
  "mcpServers": {
    "supabase": {
      "url": "https://forgecircle.supabase.co",
      "apiKey": "YOUR_ANON_KEY"
    }
  }
}
```

---

## Phase 4: Claude Desktop — Supabase MCP

| # | Step | How |
|---|---|---|
| 1 | Open Claude Desktop config | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| 2 | Add Supabase MCP entry | See config below |
| 3 | Restart Claude Desktop | Quit and reopen |
| 4 | Test connection | Ask Claude: "Can you read from the review_queue table in Supabase?" |
| 5 | Verify write access | Ask: "Insert a test row into review_results" then verify |

**Claude Desktop config (`claude_desktop_config.json`):**
```json
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": ["-y", "@supabase/mcp-server-supabase", "--project-ref", "forgecircle"],
      "env": {
        "SUPABASE_ACCESS_TOKEN": "YOUR_SUPABASE_ACCESS_TOKEN"
      }
    }
  }
}
```

**Note:** Claude Desktop uses the Supabase MCP server package (`@supabase/mcp-server-supabase`). You need a Supabase access token (not the anon key) from your Supabase account settings → Access Tokens.

---

## Phase 5: Notion Integration

| # | Step | How |
|---|---|---|
| 1 | Go to https://www.notion.so/my-integrations | Create new integration |
| 2 | Name it "ForgeCircle Loop" | Copy the token (starts with `secret_`) |
| 3 | Share databases with the integration | Work Orders, Devin Runs, Blockers, Activity Log, Evidence Vault |
| 4 | Add the token to n8n | Create Notion API credential in n8n with this token |
| 5 | Test | In n8n, test a Notion query on the Work Orders database |

**Databases to share:**
- Work Orders (`0b7fc3f9-2cc5-4407-8165-63e647f50c5e`)
- Devin Runs (`89d395d1-4d86-435e-b7aa-9307ebe35fab`)
- Blockers & Next Steps (`b12c21a8-88a9-49c3-93f2-8046a5f02469`)
- Activity Log (`3508879b-5496-484d-adbb-2bed496d9a44`)
- Evidence Vault (`4343132f-984a-469a-9be9-8ee26460835a`)

---

## Phase 6: GitHub Webhook

| # | Step | How |
|---|---|---|
| 1 | Go to ForgeCircle repo on GitHub | Settings → Webhooks → Add webhook |
| 2 | Set Payload URL | `http://localhost:8787/github-webhook` (use ngrok/cloudflared for local exposure) |
| 3 | Set Content type | `application/json` |
| 4 | Set Secret | Same as `githubSecret` in hammerspoon-loop.lua |
| 5 | Set events | "Just the push event" |
| 6 | Test | Push a commit to an `agent/PROJ-FORGECIRCLE/*` branch → check Hammerspoon console |

**For local exposure (GitHub can't reach localhost):**
```bash
# Option A: ngrok
ngrok http 8787
# Use the ngrok URL in GitHub webhook settings

# Option B: cloudflared
cloudflared tunnel --url http://localhost:8787
```

**Note:** The Hammerspoon webhook receiver currently bypasses signature verification during setup (see `hammerspoon-loop.lua` line ~265). Remove the bypass after testing by deleting the "WARNING: Bypassing" line.

---

## Phase 7: n8n Workflow Import

| # | Step | How |
|---|---|---|
| 1 | Open n8n | `http://localhost:5678` |
| 2 | Import workflow | Import → From File → select `automation/forgecircle-loop/n8n-workflow.json` |
| 3 | Update secrets in workflow | Replace all `CHANGE_ME_TO_A_RANDOM_STRING` with your Hammerspoon secret |
| 4 | Update Supabase anon key | Replace all `YOUR_SUPABASE_ANON_KEY` with ForgeCircle anon key |
| 5 | Configure Notion credential | Select the Notion API credential you created in Phase 5 |
| 6 | Update Review Webhook path | Ensure it matches `n8nReviewWebhook` in hammerspoon-loop.lua |
| 7 | Activate the workflow | Toggle "Active" in n8n |
| 8 | Test | Create a test Work Order in Notion with Status = READY_FOR_DEVIN |

---

## Phase 8: First End-to-End Test

| # | Step | Expected result |
|---|---|---|
| 1 | Create a Work Order in Notion | Type: Refactor, Status: READY_FOR_DEVIN, Founder Approved: Yes, Project: PROJ-FORGECIRCLE |
| 2 | Wait 5 min (n8n poll) | n8n picks up WO, claims it, stages coding prompt |
| 3 | Hammerspoon notification appears | "Work Order Ready: WO-xxx — Press ⌘⌥P to paste" |
| 4 | Press ⌘⌥P | Coding prompt pastes into IDE |
| 5 | GLM-5.2 High codes the task | Commits to `agent/PROJ-FORGECIRCLE/WO-xxx-slug` |
| 6 | GitHub webhook fires | Hammerspoon receives it, calls n8n review webhook |
| 7 | n8n writes to Supabase review_queue | Commit + persona list stored |
| 8 | n8n stages review prompt | Hammerspoon notifies: "Review Ready — ⌘⌥G for ChatGPT" |
| 9 | Press ⌘⌥G | Review prompt pastes into ChatGPT Desktop |
| 10 | ChatGPT reads review_queue via MCP | Finds the pending review |
| 11 | ChatGPT runs 8 T0 personas | Writes results to review_results |
| 12 | n8n polls review_results | Finds verdict (APPROVED/REWORK/BLOCKED) |
| 13 | n8n updates Notion | Status → READY_FOR_CODEX (if APPROVED) |
| 14 | Check Notion | WO status updated, Devin Run field has summary |

---

## Quick Reference — Keybinds

| Keybind | Action |
|---|---|
| ⌘⌥P | Paste coding prompt into IDE (GLM-5.2 High) |
| ⌘⌥G | Paste review prompt into ChatGPT Desktop |
| ⌘⌥C | Paste review prompt into Claude Desktop |
| ⌘⌥R | Reload Hammerspoon config |

## Quick Reference — Endpoints

| Endpoint | Method | Purpose |
|---|---|---|
| `localhost:8787/health` | GET | Health check + state |
| `localhost:8787/stage-prompt` | POST | n8n stages coding prompt |
| `localhost:8787/stage-review` | POST | n8n stages review prompt |
| `localhost:8787/github-webhook` | POST | GitHub push webhook receiver |

## Quick Reference — Supabase Tables

| Table | Who writes | Who reads |
|---|---|---|
| `review_queue` | n8n | ChatGPT/Claude Desktop (via MCP) |
| `review_results` | ChatGPT/Claude Desktop (via MCP) | n8n (polls for verdict) |
| `persona_test_runs` | n8n (aggregate) | n8n, Notion sync |

## Quick Reference — Files

| File | Location |
|---|---|
| Hammerspoon main | `~/.hammerspoon/init.lua` |
| Hammerspoon loop | `automation/forgecircle-loop/hammerspoon-loop.lua` |
| Supabase migration | `automation/forgecircle-loop/supabase-migration.sql` |
| n8n workflow | `automation/forgecircle-loop/n8n-workflow.json` |
| Review prompt template | `automation/forgecircle-loop/review-prompt-template.md` |
| Coder prompt template | `automation/forgecircle-loop/prompt-builder-template.md` |
| Persona tier config | `automation/forgecircle-loop/persona-tier-config.md` |
| Rework rules | `automation/forgecircle-loop/REWORK-RULES.md` |
| This checklist | `automation/forgecircle-loop/SETUP-CHECKLIST.md` |
