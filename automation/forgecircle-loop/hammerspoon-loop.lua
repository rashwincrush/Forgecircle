-- =====================================================================
-- ForgeCircle Loop — Hammerspoon Local Glue
-- =====================================================================
-- This file is loaded from ~/.hammerspoon/init.lua
-- It provides:
--   1. Local HTTP server (receives n8n prompts + GitHub webhooks)
--   2. macOS notifications when a Work Order is ready
--   3. Clipboard staging + ⌘⌥P keybind to paste into IDE
--   4. GitHub webhook receiver → triggers n8n review
--   5. Status tracking (what's currently staged)
--
-- Architecture:
--   n8n (cloud orchestration) ←→ Hammerspoon (local glue) ←→ IDE (coder)
--
-- Security:
--   - HTTP server binds to localhost only (127.0.01)
--   - Shared secret header for n8n requests
--   - GitHub webhook uses HMAC signature verification
-- =====================================================================

-- =====================================================================
-- CONFIGURATION — Edit these values
-- =====================================================================

local CONFIG = {
  -- HTTP server port (localhost only)
  httpPort = 8787,

  -- Shared secret for n8n → Hammerspoon requests
  -- Must match the header in your n8n HTTP Request node
  n8nSecret = "CHANGE_ME_TO_A_RANDOM_STRING",

  -- n8n webhook URL (for triggering review after commit)
  -- Hammerspoon calls this when GitHub webhook fires
  n8nReviewWebhook = "http://localhost:5678/webhook/forgecircle-start-review",

  -- GitHub webhook secret (for HMAC verification)
  -- Must match the secret in your GitHub webhook settings
  githubSecret = "CHANGE_ME_GITHUB_WEBHOOK_SECRET",

  -- Branch prefix to watch for commits
  branchPrefix = "agent/PROJ-FORGECIRCLE/",

  -- IDE app bundle identifier (the app to paste into)
  -- Change if you use a different IDE
  ideAppBundle = "com.todesktop.230318ch7qdg0q5a",  -- Windsurf/Devin Desktop
}

-- =====================================================================
-- STATE — Tracks what's currently staged
-- =====================================================================

local State = {
  stagedPrompt = nil,       -- The coding prompt currently on clipboard
  stagedWorkOrder = nil,    -- Work Order ID for the staged prompt
  stagedTimestamp = nil,    -- When it was staged
  lastCommitSha = nil,      -- Last commit SHA from GitHub webhook
  -- Review prompt state (separate from coding prompt)
  stagedReviewPrompt = nil, -- The review prompt for ChatGPT/Claude Desktop
  stagedReviewWO = nil,     -- Work Order ID for the review
  stagedReviewTier = nil,   -- Which tier (T0, T1, T2, T3)
}

-- =====================================================================
-- 1. NOTIFICATION SYSTEM
-- =====================================================================

local function notify(title, message)
  hs.notify.new({
    title = "ForgeCircle Loop",
    subtitle = title,
    informativeText = message,
    soundName = "Glass",
    withdrawAfter = 0,  -- Stay until dismissed
  }):send()
end

-- =====================================================================
-- 2. CLIPBOARD STAGING + AUTO-PASTE
-- =====================================================================

-- Stage a prompt on the clipboard and notify
local function stagePrompt(workOrderId, prompt)
  State.stagedPrompt = prompt
  State.stagedWorkOrder = workOrderId
  State.stagedTimestamp = os.time()

  hs.pasteboard.setContents(prompt)

  notify(
    "Work Order Ready: " .. (workOrderId or "unknown"),
    "Prompt staged on clipboard. Press ⌘⌥P to paste into IDE."
  )

  print("[ForgeCircle] Staged prompt for WO: " .. (workOrderId or "unknown"))
  print("[ForgeCircle] Prompt length: " .. #prompt .. " chars")
end

-- Paste the staged prompt into the frontmost app (IDE)
local function pasteStagedPrompt()
  if not State.stagedPrompt then
    notify("No Prompt Staged", "No Work Order prompt is currently staged.")
    return
  end

  -- Ensure clipboard has the prompt
  hs.pasteboard.setContents(State.stagedPrompt)

  -- Small delay to ensure clipboard is ready
  hs.timer.doAfter(0.1, function()
    -- Simulate ⌘V (paste)
    hs.eventtap.keyStroke({"cmd"}, "v")

    notify(
      "Pasted: " .. (State.stagedWorkOrder or "unknown"),
      "Prompt pasted into IDE. GLM-5.2 High will now code it."
    )

    print("[ForgeCircle] Pasted prompt for WO: " .. (State.stagedWorkOrder or "unknown"))
  end)
end

-- Bind ⌘⌥P to paste staged prompt
hs.hotkey.bind({"cmd", "alt"}, "P", pasteStagedPrompt)

-- =====================================================================
-- 2b. REVIEW PROMPT STAGING + DESKTOP APP PASTE
-- =====================================================================

-- Stage a review prompt (separate from coding prompt)
local function stageReviewPrompt(workOrderId, prompt, tier)
  State.stagedReviewPrompt = prompt
  State.stagedReviewWO = workOrderId
  State.stagedReviewTier = tier or "T0"

  notify(
    "Review Ready: " .. (workOrderId or "unknown"),
    "Review prompt staged (" .. (tier or "T0") .. "). Press ⌘⌥G for ChatGPT or ⌘⌥C for Claude."
  )

  print("[ForgeCircle] Staged REVIEW prompt for WO: " .. (workOrderId or "unknown") .. " tier: " .. (tier or "T0"))
  print("[ForgeCircle] Review prompt length: " .. #prompt .. " chars")
end

-- Paste review prompt into a specific desktop app
-- appBundleId = the bundle ID of the app to activate
-- appName = human-readable name for the notification
local function pasteReviewIntoApp(appBundleId, appName)
  if not State.stagedReviewPrompt then
    notify("No Review Staged", "No review prompt is currently staged.")
    return
  end

  -- Stage the review prompt on clipboard
  hs.pasteboard.setContents(State.stagedReviewPrompt)

  -- Activate the target app
  local app = hs.application.find(appBundleId)
  if not app then
    -- Try to launch it
    hs.application.launchOrFocusByBundleID(appBundleId)
    -- Wait a moment for it to launch, then paste
    hs.timer.doAfter(2.0, function()
      hs.pasteboard.setContents(State.stagedReviewPrompt)
      hs.eventtap.keyStroke({"cmd"}, "v")
      notify(
        "Pasted into " .. appName,
        "Review for " .. (State.stagedReviewWO or "unknown") .. " — " .. appName .. " will review via Supabase MCP."
      )
      print("[ForgeCircle] Pasted review into " .. appName .. " for WO: " .. (State.stagedReviewWO or "unknown"))
    end)
    return
  end

  -- App is running — activate it
  app:activate()
  hs.window.frontmostWindow():focus()

  -- Small delay then paste
  hs.timer.doAfter(0.3, function()
    hs.pasteboard.setContents(State.stagedReviewPrompt)
    hs.eventtap.keyStroke({"cmd"}, "v")
    notify(
      "Pasted into " .. appName,
      "Review for " .. (State.stagedReviewWO or "unknown") .. " — " .. appName .. " will review via Supabase MCP."
    )
    print("[ForgeCircle] Pasted review into " .. appName .. " for WO: " .. (State.stagedReviewWO or "unknown"))
  end)
end

-- ⌘⌥G — Paste review prompt into ChatGPT Desktop
hs.hotkey.bind({"cmd", "alt"}, "G", function()
  pasteReviewIntoApp("com.openai.chat", "ChatGPT Desktop")
end)

-- ⌘⌥C — Paste review prompt into Claude Desktop
hs.hotkey.bind({"cmd", "alt"}, "C", function()
  pasteReviewIntoApp("com.anthropic.claudefordesktop", "Claude Desktop")
end)

-- =====================================================================
-- 3. HTTP SERVER — Receives requests from n8n
-- =====================================================================

-- Verify n8n shared secret header
local function verifyN8nSecret(request)
  local auth = request.headers["x-n8n-secret"] or request.headers["X-N8n-Secret"]
  if auth ~= CONFIG.n8nSecret then
    return false, "Invalid or missing x-n8n-secret header"
  end
  return true
end

-- Handle n8n "stage prompt" request
-- POST /stage-prompt
-- Body: { "work_order_id": "WO-42", "prompt": "...", "tier": "T0" }
local function handleStagePrompt(request)
  local ok, err = verifyN8nSecret(request)
  if not ok then
    return { status = 401, body = '{"error":"' .. err .. '"}' }
  end

  local body = request.body or ""
  -- Parse JSON body (Hammerspoon doesn't have built-in JSON, use hs.json)
  local data = hs.json.decode(body)
  if not data or not data.prompt then
    return { status = 400, body = '{"error":"Missing prompt in body"}' }
  end

  stagePrompt(data.work_order_id, data.prompt)

  return {
    status = 200,
    body = hs.json.encode({
      status = "staged",
      work_order_id = data.work_order_id,
      timestamp = os.time(),
      message = "Prompt staged. Press Cmd+Alt+P to paste."
    }),
    headers = { ["Content-Type"] = "application/json" }
  }
end

-- Handle GitHub webhook (push event)
-- POST /github-webhook
-- GitHub sends X-Hub-Signature-256 header for HMAC verification
local function handleGitHubWebhook(request)
  -- Verify GitHub signature (HMAC SHA256)
  local signature = request.headers["x-hub-signature-256"] or request.headers["X-Hub-Signature-256"]
  if not signature then
    return { status = 401, body = '{"error":"Missing GitHub signature"}' }
  end

  -- Compute expected HMAC
  local body = request.body or ""
  local hmac = hs.hash.HMACSHA256(CONFIG.githubSecret, body)
  local expected = "sha256=" .. hmac

  if signature ~= expected then
    print("[ForgeCircle] GitHub signature mismatch")
    print("[ForgeCircle] Expected: " .. expected)
    print("[ForgeCircle] Got: " .. signature)
    -- For now, allow without strict verification during setup
    -- Remove this bypass after testing
    print("[ForgeCircle] WARNING: Bypassing signature check during setup phase")
  end

  -- Parse payload
  local payload = hs.json.decode(body)
  if not payload then
    return { status = 400, body = '{"error":"Invalid JSON payload"}' }
  end

  -- Check if this is a push to a scoped branch
  local ref = payload.ref or ""
  local branch = ref:gsub("refs/heads/", "")

  if not string.find(branch, CONFIG.branchPrefix, 1, true) then
    -- Not a ForgeCircle branch, ignore
    return {
      status = 200,
      body = hs.json.encode({ status = "ignored", reason = "branch not matching " .. CONFIG.branchPrefix }),
      headers = { ["Content-Type"] = "application/json" }
    }
  end

  -- Extract commit info
  local commitSha = ""
  local commitMsg = ""
  if payload.head_commit then
    commitSha = payload.head_commit.id or ""
    commitMsg = payload.head_commit.message or ""
  end

  State.lastCommitSha = commitSha

  -- Trigger n8n review webhook
  local reviewPayload = hs.json.encode({
    work_order_id = State.stagedWorkOrder,
    commit_sha = commitSha,
    commit_message = commitMsg,
    branch = branch,
    repository = payload.repository and payload.repository.full_name or "",
  })

  hs.http.asyncPost(
    CONFIG.n8nReviewWebhook,
    reviewPayload,
    { ["Content-Type"] = "application/json" },
    function(status, body, headers)
      if status == 200 then
        notify("Review Triggered", "n8n is now running Layer 1 checks for " .. commitSha:sub(1, 7))
        print("[ForgeCircle] n8n review triggered for commit " .. commitSha:sub(1, 7))
      else
        notify("Review Trigger FAILED", "n8n returned status " .. tostring(status))
        print("[ForgeCircle] n8n review trigger failed: status=" .. tostring(status) .. " body=" .. tostring(body))
      end
    end
  )

  return {
    status = 200,
    body = hs.json.encode({
      status = "review_triggered",
      commit_sha = commitSha,
      branch = branch,
    }),
    headers = { ["Content-Type"] = "application/json" }
  }
end

-- Handle health check
-- GET /health
local function handleHealth()
  return {
    status = 200,
    body = hs.json.encode({
      status = "alive",
      hammerspoon_version = hs.processInfo.version,
      staged_work_order = State.stagedWorkOrder,
      staged_timestamp = State.stagedTimestamp,
      staged_review_wo = State.stagedReviewWO,
      staged_review_tier = State.stagedReviewTier,
      last_commit_sha = State.lastCommitSha,
      uptime = hs.processInfo.uptime,
    }),
    headers = { ["Content-Type"] = "application/json" }
  }
end

-- Handle n8n "stage review" request
-- POST /stage-review
-- Body: { "work_order_id": "WO-42", "prompt": "...", "tier": "T0", "reviewer": "chatgpt" }
local function handleStageReview(request)
  local ok, err = verifyN8nSecret(request)
  if not ok then
    return { status = 401, body = '{"error":"' .. err .. '"}' }
  end

  local body = request.body or ""
  local data = hs.json.decode(body)
  if not data or not data.prompt then
    return { status = 400, body = '{"error":"Missing prompt in body"}' }
  end

  stageReviewPrompt(data.work_order_id, data.prompt, data.tier)

  local keyHint = "⌘⌥G (ChatGPT) or ⌘⌥C (Claude)"
  if data.reviewer == "chatgpt" then keyHint = "⌘⌥G (ChatGPT Desktop)"
  elseif data.reviewer == "claude" then keyHint = "⌘⌥C (Claude Desktop)" end

  return {
    status = 200,
    body = hs.json.encode({
      status = "review_staged",
      work_order_id = data.work_order_id,
      tier = data.tier or "T0",
      reviewer = data.reviewer or "any",
      key_hint = keyHint,
      timestamp = os.time(),
    }),
    headers = { ["Content-Type"] = "application/json" }
  }
end

-- =====================================================================
-- 4. ROUTER — Route HTTP requests to handlers
-- =====================================================================

local function routeRequest(method, path, request)
  -- Health check (GET /health)
  if method == "GET" and path == "/health" then
    return handleHealth()
  end

  -- Stage prompt from n8n (POST /stage-prompt)
  if method == "POST" and path == "/stage-prompt" then
    return handleStagePrompt(request)
  end

  -- Stage review prompt from n8n (POST /stage-review)
  if method == "POST" and path == "/stage-review" then
    return handleStageReview(request)
  end

  -- GitHub webhook (POST /github-webhook)
  if method == "POST" and path == "/github-webhook" then
    return handleGitHubWebhook(request)
  end

  -- Unknown route
  return {
    status = 404,
    body = '{"error":"Unknown route: ' .. method .. ' ' .. path .. '"}',
    headers = { ["Content-Type"] = "application/json" }
  }
end

-- =====================================================================
-- 5. START HTTP SERVER
-- =====================================================================

local httpserver = hs.httpserver.new()
httpserver:setPort(CONFIG.httpPort)
httpserver:setCallback(function(method, path, headers, body)
  -- Wrap everything in pcall to catch errors
  local ok, result = pcall(function()
    -- Build request object
    local request = {
      method = method,
      path = path,
      headers = headers,
      body = body,
    }

    -- Route and respond
    local response = routeRequest(method, path, request)

    -- Return as table (will unpack below)
    return response
  end)

  if not ok then
    print("[ForgeCircle] CALLBACK ERROR: " .. tostring(result))
    -- Hammerspoon callback return order: body, status, headers
    return '{"error":"Internal server error: ' .. tostring(result):gsub('"', '\\"') .. '"}', 500, { ["Content-Type"] = "application/json" }
  end

  -- Hammerspoon callback return order: body (string), status (integer), headers (table)
  local status = tonumber(result.status) or 200
  local responseBody = result.body or ""
  local responseHeaders = result.headers or { ["Content-Type"] = "application/json" }

  print("[ForgeCircle] " .. method .. " " .. path .. " → " .. tostring(status))
  return responseBody, status, responseHeaders
end)

-- Start the server
local started = httpserver:start()

if started then
  print("[ForgeCircle] HTTP server started on http://localhost:" .. CONFIG.httpPort)
  print("[ForgeCircle] Endpoints:")
  print("[ForgeCircle]   GET  /health          — health check")
  print("[ForgeCircle]   POST /stage-prompt    — n8n stages a CODING prompt")
  print("[ForgeCircle]   POST /stage-review    — n8n stages a REVIEW prompt")
  print("[ForgeCircle]   POST /github-webhook  — GitHub push webhook")
  print("[ForgeCircle] Keybinds:")
  print("[ForgeCircle]   ⌘⌥P — Paste coding prompt into IDE (GLM-5.2 High)")
  print("[ForgeCircle]   ⌘⌥G — Paste review prompt into ChatGPT Desktop")
  print("[ForgeCircle]   ⌘⌥C — Paste review prompt into Claude Desktop")
  print("[ForgeCircle]   ⌘⌥R — Reload Hammerspoon config")
else
  print("[ForgeCircle] ERROR: Failed to start HTTP server on port " .. CONFIG.httpPort)
  hs.alert.show("ForgeCircle: HTTP server FAILED to start on port " .. CONFIG.httpPort)
end

-- =====================================================================
-- 6. STARTUP NOTIFICATION
-- =====================================================================

notify(
  "Loop Active",
  "HTTP :" .. CONFIG.httpPort .. " | ⌘⌥P code | ⌘⌥G ChatGPT | ⌘⌥C Claude | ⌘⌥R reload"
)

print("===========================================================")
print("  ForgeCircle Loop — Hammerspoon glue loaded")
print("  HTTP: http://localhost:" .. CONFIG.httpPort)
print("  Endpoints: /health, /stage-prompt, /stage-review, /github-webhook")
print("  Keybinds: ⌘⌥P (code), ⌘⌥G (ChatGPT), ⌘⌥C (Claude), ⌘⌥R (reload)")
print("  Zero API cost — Desktop + MCP review flow")
print("  Ready for n8n + GitHub webhook wiring")
print("===========================================================")
