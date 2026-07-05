#!/bin/bash
# Devin Chat Archive Script
# Moves oversized Devin chat history (.ndjson) files to a backup folder so you can delete them later.
# This version does NOT kill Devin, does NOT clear workspace state, and does NOT delete files permanently.
# Safe to run while Devin is open (it archives already-written chat files).

set -e

# Usage: ./devin-crash-fix.sh [50M|20M]
# Default: 50M
THRESHOLD_ARG="${1:-50M}"
case "$THRESHOLD_ARG" in
  50M|50MB|50mb) SIZE_THRESHOLD_BYTES=52428800 ;;
  20M|20MB|20mb) SIZE_THRESHOLD_BYTES=20971520 ;;
  *)
    echo "Usage: $0 [50M|20M]"
    echo "Default: 50M"
    exit 1
    ;;
esac

# Warn if running inside Devin/Windsurf/VSCode
if [ -n "$DEVIN_SESSION_ID" ] || [ -n "$WINDSURF_SESSION_ID" ] || [ -n "$VSCODE_PID" ]; then
  echo "WARNING: Running inside Devin/Windsurf/VSCode."
  echo "This script only archives files, but use at your own risk."
  echo ""
fi

echo "=== Devin Chat Archive ==="
echo "Threshold: $THRESHOLD_ARG ($(($SIZE_THRESHOLD_BYTES / 1024 / 1024)) MB)"
echo ""

AcpEvents="$HOME/Library/Application Support/Devin/User/acp-events"
BackupDir="$HOME/Library/Application Support/Devin/User/acp-events-backup"

echo "Source: $AcpEvents"
echo "Backup: $BackupDir"
mkdir -p "$BackupDir"

echo ""
MOVED=0
for f in "$AcpEvents"/*.ndjson; do
  [ -e "$f" ] || continue
  size=$(stat -f%z "$f" 2>/dev/null || stat -c%s "$f" 2>/dev/null || echo 0)
  if [ "$size" -gt "$SIZE_THRESHOLD_BYTES" ]; then
    echo "Archiving: $f ($(du -h "$f" | cut -f1))"
    mv "$f" "$BackupDir/"
    MOVED=$((MOVED + 1))
  fi
done

echo ""
if [ "$MOVED" -gt 0 ]; then
  echo "Archived $MOVED file(s) to: $BackupDir"
else
  echo "No chat files larger than $THRESHOLD_ARG found."
fi

if [ -d "$BackupDir" ]; then
  BACKUP_SIZE=$(du -sh "$BackupDir" 2>/dev/null | cut -f1)
  echo "Current backup folder size: $BACKUP_SIZE"
fi

echo ""
echo "Delete the backup later with:"
echo "rm -rf \"$BackupDir\""
echo ""
echo "To archive at 20 MB, run: $0 20M"
