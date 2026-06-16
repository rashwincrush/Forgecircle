#!/bin/bash
# Devin Crash Self-Recovery Script
# Run this when Devin crashes immediately upon opening a project folder
#
# IMPORTANT: Run this from an EXTERNAL Terminal, NOT from inside Devin.
# If run from within Devin, it will kill Devin itself.

set -e

# Safety guard: abort if running inside Devin
if [ -n "$DEVIN_SESSION_ID" ] || [ -n "$WINDSURF_SESSION_ID" ] || [ -n "$VSCODE_PID" ]; then
  echo "ERROR: Do not run this script inside Devin/Windsurf."
  echo "Open a separate Terminal.app window and run it from there."
  exit 1
fi

echo "=== Devin Crash Self-Recovery ==="
echo ""

# 1. Find the workspace ID for this project
PROJECT_PATH="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE"
WORKSPACE_DIR="$HOME/Library/Application Support/Devin/User/workspaceStorage"

echo "Step 1: Finding workspace ID..."
WORKSPACE_ID=$(grep -rl "$PROJECT_PATH" "$WORKSPACE_DIR"/*/workspace.json 2>/dev/null | head -1 | xargs -I {} dirname {} | xargs basename 2>/dev/null || true)

if [ -n "$WORKSPACE_ID" ]; then
  echo "  Found workspace: $WORKSPACE_ID"
else
  echo "  No workspace found — will clear all Devin caches anyway"
fi

# 2. Kill Devin if running
echo "Step 2: Quitting Devin..."
pkill -f "Devin" || true
sleep 2

# 3. Clear workspace state (corrupted UI state)
if [ -n "$WORKSPACE_ID" ]; then
  echo "Step 3: Clearing corrupted workspace state..."
  rm -f "$WORKSPACE_DIR/$WORKSPACE_ID/state.vscdb" "$WORKSPACE_DIR/$WORKSPACE_ID/state.vscdb.backup" 2>/dev/null || true
  echo "  Done"
fi

# 4. Move oversized chat history files (the #1 cause of crashes)
echo "Step 4: Moving oversized chat history files..."
AcpEvents="$HOME/Library/Application Support/Devin/User/acp-events"
BackupDir="$HOME/Library/Application Support/Devin/User/acp-events-backup"
mkdir -p "$BackupDir"

MOVED=0
for f in "$AcpEvents"/*.ndjson; do
  [ -e "$f" ] || continue
  size=$(stat -f%z "$f" 2>/dev/null || stat -c%s "$f" 2>/dev/null || echo 0)
  if [ "$size" -gt 104857600 ]; then
    mv "$f" "$BackupDir/"
    MOVED=$((MOVED + 1))
  fi
done

if [ "$MOVED" -gt 0 ]; then
  echo "  Moved $MOVED oversized chat files to backup"
else
  echo "  No oversized chat files found"
fi

# 5. Clear crash dumps
echo "Step 5: Clearing crash dumps..."
rm -f "$HOME/Library/Application Support/Devin/Crashpad/pending"/*.dmp 2>/dev/null || true
echo "  Done"

# 6. Report space saved from backup folder
echo ""
echo "=== Recovery Complete ==="
if [ -d "$BackupDir" ]; then
  BACKUP_SIZE=$(du -sh "$BackupDir" 2>/dev/null | cut -f1)
  echo "Chat history backup size: $BACKUP_SIZE"
fi
echo ""
echo "Next: Reopen Devin and load your project."
echo "If it still crashes, run: rm ~/Library/Application\ Support/Devin/User/acp-events/*.ndjson"
