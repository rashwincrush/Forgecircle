# Devin Crash Fix — Self-Service Guide

Use this when Devin **crashes immediately upon opening a project folder**.

---

## Quick Fix (Copy-Paste These Commands)

Open **Terminal** and run:

```bash
bash scripts/devin-crash-fix.sh
```

Or if you prefer one-liners:

```bash
# 1. Quit Devin completely
pkill -f "Devin"

# 2. Backup & remove oversized chat history (>100 MB)
mkdir -p ~/Library/Application\ Support/Devin/User/acp-events-backup && \
for f in ~/Library/Application\ Support/Devin/User/acp-events/*.ndjson; do \
  [ -e "$f" ] || continue; \
  size=$(stat -f%z "$f" 2>/dev/null || stat -c%s "$f" 2>/dev/null || echo 0); \
  [ "$size" -gt 104857600 ] && mv "$f" ~/Library/Application\ Support/Devin/User/acp-events-backup/; \
done

# 3. Clear crash dumps
rm -f ~/Library/Application\ Support/Devin/Crashpad/pending/*.dmp

# 4. Reopen Devin
```

---

## What This Fixes

| Problem | Cause | Fix |
|---------|-------|-----|
| Devin crashes on project open | Corrupted workspace state (`.vscdb` files) | Deletes corrupted state DB |
| Devin becomes slow/unresponsive | Oversized chat history (`.ndjson` files >100 MB) | Moves large files to backup |
| Repeated crash loops | Pending crash dumps accumulating | Clears `Crashpad/pending` |
| "Workspace not found" errors | Mismatched workspace ID | Re-detects workspace from `workspace.json` |

---

## Manual Steps (If Script Fails)

### 1. Quit Devin Completely

```bash
pkill -f "Devin"
```

Wait 5 seconds. Check Activity Monitor if it is still running.

### 2. Find and Clear Workspace State

```bash
# Locate workspace ID for this project
grep -rl "Alumni-Standalone" ~/Library/Application\ Support/Devin/User/workspaceStorage/*/workspace.json

# Example output:
# .../workspaceStorage/abc123/workspace.json

# Delete the corrupted state
rm -f ~/Library/Application\ Support/Devin/User/workspaceStorage/abc123/state.vscdb
rm -f ~/Library/Application\ Support/Devin/User/workspaceStorage/abc123/state.vscdb.backup
```

### 3. Clear Chat History (Nuclear Option)

> ⚠️ **Warning:** This permanently deletes your conversation history. Only use if the script above did not work.

```bash
# Move ALL chat history to backup (not just oversized)
mv ~/Library/Application\ Support/Devin/User/acp-events/*.ndjson \
   ~/Library/Application\ Support/Devin/User/acp-events-backup/ 2>/dev/null || true
```

### 4. Full Reset (Last Resort)

> ⚠️ **Warning:** This resets all Devin settings, extensions, and UI state. Your code is safe.

```bash
# Rename the entire Devin user data folder
mv ~/Library/Application\ Support/Devin \
   ~/Library/Application\ Support/Devin.backup.$(date +%Y%m%d-%H%M%S)
```

Then reopen Devin. It will recreate a fresh profile.

---

## Prevention

1. **Restart Devin every 4-6 hours** of heavy use — long sessions accumulate large `.ndjson` chat files.
2. **Keep an eye on `acp-events/` folder size:**
   ```bash
   du -sh ~/Library/Application\ Support/Devin/User/acp-events/
   ```
   If it exceeds 500 MB, run the script before it crashes.
3. **Commit or stash your work** before long Devin sessions — if Devin crashes, your git state is safe.

---

## macOS Path Reference

| Asset | Path |
|-------|------|
| Workspace state | `~/Library/Application Support/Devin/User/workspaceStorage/<id>/state.vscdb` |
| Chat history | `~/Library/Application Support/Devin/User/acp-events/*.ndjson` |
| Crash dumps | `~/Library/Application Support/Devin/Crashpad/pending/*.dmp` |
| Full user profile | `~/Library/Application Support/Devin/` |

---

## Related

- See also: [FADOS Crash Recovery Reports](docs/help-feedback-os/HELP_FEEDBACK_OS_DEVIN_CRASH_RECOVERY_MASTER_STATUS_REPORT.md)
- Devin support: https://windsurf.com/support
