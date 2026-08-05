#!/bin/bash
# Devin Chat Archive Script
# Moves Devin chat history (.ndjson) files to a backup folder so you can delete them later.
# Default mode: archives chats from yesterday 00:00 until today 09:00, > 20 MB.
# 'small' mode: archives chats from the last 30 days that are < 20 MB.
# This version does NOT kill Devin, does NOT clear workspace state, and does NOT delete files permanently.
# Safe to run while Devin is open (it archives already-written chat files).

set -e

DRY_RUN=0
THRESHOLD_ARG="20M"
BEFORE_EPOCH=""
START_EPOCH_ARG=""
END_EPOCH_ARG=""
SMALL_MODE=0

usage() {
  echo "Usage: $0 [options] [20M|50M|small]"
  echo ""
  echo "Options:"
  echo "  --dry-run       Only track/report matching files; do not move them"
  echo "  --before-epoch  Unix timestamp; only archive files created before this time"
  echo "  --start-epoch  Unix timestamp; override the start of the time window"
  echo "  --end-epoch    Unix timestamp; override the end of the time window"
  echo ""
  echo "Modes:"
  echo "  20M|50M|1M     Default: archive files larger than threshold"
  echo "  small           Archive files smaller than 20 MB from the last 30 days"
  echo ""
  echo "Defaults:"
  echo "  Threshold: 20M"
  echo "  Time window: yesterday 00:00 - today 09:00 local time"
  echo "  Skips the currently active Devin chat session"
  exit 1
}

parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) DRY_RUN=1 ;;
      --before-epoch) shift; BEFORE_EPOCH="$1" ;;
      --start-epoch) shift; START_EPOCH_ARG="$1" ;;
      --end-epoch) shift; END_EPOCH_ARG="$1" ;;
      --help|-h) usage ;;
      --small) SMALL_MODE=1; THRESHOLD_ARG="20M" ;;
      small) SMALL_MODE=1; THRESHOLD_ARG="20M" ;;
      50M|50MB|50mb|20M|20MB|20mb|1M|1MB|1mb) THRESHOLD_ARG="$1" ;;
      *) echo "Unknown option: $1"; usage ;;
    esac
    shift
  done
}

parse_args "$@"

case "$THRESHOLD_ARG" in
  50M|50MB|50mb) SIZE_THRESHOLD_BYTES=52428800 ;;
  20M|20MB|20mb) SIZE_THRESHOLD_BYTES=20971520 ;;
  1M|1MB|1mb) SIZE_THRESHOLD_BYTES=1048576 ;;
  *) usage ;;
esac

# Detect BSD vs GNU date/stat
if stat -f%z "$0" >/dev/null 2>&1; then
  STAT_BSD=1
else
  STAT_BSD=0
fi

if [ "$SMALL_MODE" -eq 1 ]; then
  # Time window: last 30 days
  if [ "$STAT_BSD" -eq 1 ]; then
    START_EPOCH=$(date -v-30d -v0H -v0M -v0S +%s)
    END_EPOCH=$(date +%s)
  else
    START_EPOCH=$(date -d "30 days ago 00:00:00" +%s)
    END_EPOCH=$(date +%s)
  fi
else
  # Time window: yesterday 00:00 - today 09:00
  if [ "$STAT_BSD" -eq 1 ]; then
    YESTERDAY_MIDNIGHT=$(date -v-1d -v0H -v0M -v0S +%s)
    TODAY_9AM=$(date -v9H -v0M -v0S +%s)
  else
    YESTERDAY_MIDNIGHT=$(date -d "yesterday 00:00:00" +%s)
    TODAY_9AM=$(date -d "today 09:00:00" +%s)
  fi

  START_EPOCH="${START_EPOCH_ARG:-$YESTERDAY_MIDNIGHT}"
  END_EPOCH="${END_EPOCH_ARG:-$TODAY_9AM}"
fi

# Warn if running inside Devin/Windsurf/VSCode
if [ -n "$DEVIN_SESSION_ID" ] || [ -n "$WINDSURF_SESSION_ID" ] || [ -n "$VSCODE_PID" ]; then
  echo "WARNING: Running inside Devin/Windsurf/VSCode."
  echo "This script only archives files, but use at your own risk."
  echo ""
fi

echo "=== Devin Chat Archive ==="
[ "$DRY_RUN" -eq 1 ] && echo "MODE: DRY-RUN (no files will be moved)"
if [ "$SMALL_MODE" -eq 1 ]; then
  echo "Mode: small files (< $THRESHOLD_ARG, max $(($SIZE_THRESHOLD_BYTES / 1024 / 1024)) MB)"
else
  echo "Threshold: $THRESHOLD_ARG ($(($SIZE_THRESHOLD_BYTES / 1024 / 1024)) MB)"
fi
echo "Time window: $(date -r "$START_EPOCH" 2>/dev/null || date -d "@$START_EPOCH") - $(date -r "$END_EPOCH" 2>/dev/null || date -d "@$END_EPOCH")"
if [ -n "$BEFORE_EPOCH" ]; then
  HUMAN_CUTOFF=$(date -r "$BEFORE_EPOCH" 2>/dev/null || date -d "@$BEFORE_EPOCH" 2>/dev/null || echo "$BEFORE_EPOCH")
  echo "Additional cutoff: created before $HUMAN_CUTOFF"
fi
echo ""

AcpEvents="$HOME/Library/Application Support/Devin/User/acp-events"
BackupDir="$HOME/Library/Application Support/Devin/User/acp-events-backup"
TrackLog="$BackupDir/devin-crash-track.log"

echo "Source: $AcpEvents"
echo "Backup: $BackupDir"
echo "Track log: $TrackLog"
mkdir -p "$BackupDir"

# Start track log
TRACK_START=$(date -r "$START_EPOCH" 2>/dev/null || date -d "@$START_EPOCH")
TRACK_END=$(date -r "$END_EPOCH" 2>/dev/null || date -d "@$END_EPOCH")
{
  echo "# Devin chat crash fix run — $(date)"
  if [ "$SMALL_MODE" -eq 1 ]; then
    echo "# Mode: small files (< $THRESHOLD_ARG)"
  else
    echo "# Threshold: $THRESHOLD_ARG"
  fi
  echo "# Time window: $TRACK_START - $TRACK_END"
  echo "# Columns: action | file | size | created | reason"
} >> "$TrackLog"

# Identify active Devin chat files
# 1. Files currently open by Devin processes
ACTIVE_FILES=""
if command -v lsof >/dev/null 2>&1; then
  ACTIVE_FILES=$(lsof +D "$AcpEvents" 2>/dev/null | awk 'NF > 0 && $NF ~ /\.ndjson$/ {print $NF}' | sort -u)
fi

# 2. Fallback: any file modified in the last 10 minutes is treated as active
NOW_EPOCH=$(date +%s)
RECENTLY_ACTIVE=""
for f in "$AcpEvents"/*.ndjson; do
  [ -e "$f" ] || continue
  mtime=$(stat -f%m "$f" 2>/dev/null || stat -c%Y "$f" 2>/dev/null || echo 0)
  if [ "$((NOW_EPOCH - mtime))" -lt 600 ]; then
    RECENTLY_ACTIVE="$RECENTLY_ACTIVE
$f"
  fi
done

ACTIVE_FILES="$ACTIVE_FILES$RECENTLY_ACTIVE"

echo ""
MOVED=0
SKIPPED=0
for f in "$AcpEvents"/*.ndjson; do
  [ -e "$f" ] || continue

  size=$(stat -f%z "$f" 2>/dev/null || stat -c%s "$f" 2>/dev/null || echo 0)
  birth=$(stat -f%B "$f" 2>/dev/null || stat -c%W "$f" 2>/dev/null || echo 0)
  # Fallback to modification time if birth time is unavailable
  if [ -z "$birth" ] || [ "$birth" -eq 0 ] 2>/dev/null; then
    birth=$(stat -f%m "$f" 2>/dev/null || stat -c%Y "$f" 2>/dev/null || echo 0)
  fi
  [ -z "$birth" ] && birth=0

  human_size=$(du -h "$f" 2>/dev/null | cut -f1)
  human_time=$(date -r "$birth" 2>/dev/null || date -d "@$birth" 2>/dev/null || echo "$birth")
  basename_f=$(basename "$f")

  # Size check
  SIZE_SKIP=0
  if [ "$SMALL_MODE" -eq 1 ]; then
    if [ "$size" -ge "$SIZE_THRESHOLD_BYTES" ]; then
      SIZE_REASON="larger than"
      SIZE_SKIP=1
    fi
  else
    if [ "$size" -le "$SIZE_THRESHOLD_BYTES" ]; then
      SIZE_REASON="smaller than"
      SIZE_SKIP=1
    fi
  fi
  if [ "$SIZE_SKIP" -eq 1 ]; then
    echo "SKIPPED (size): $basename_f ($human_size)"
    printf "SKIPPED_SIZE | %s | %s | %s | %s %s\n" "$basename_f" "$human_size" "$human_time" "$SIZE_REASON" "$THRESHOLD_ARG" >> "$TrackLog"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # Time window check
  if [ "$birth" -lt "$START_EPOCH" ] || [ "$birth" -ge "$END_EPOCH" ]; then
    echo "SKIPPED (time): $basename_f ($human_size, $human_time)"
    printf "SKIPPED_TIME | %s | %s | %s | outside window\n" "$basename_f" "$human_size" "$human_time" >> "$TrackLog"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # Optional additional before-epoch cutoff
  if [ -n "$BEFORE_EPOCH" ] && [ "$birth" -ge "$BEFORE_EPOCH" ] 2>/dev/null; then
    echo "SKIPPED (cutoff): $basename_f ($human_time)"
    printf "SKIPPED_CUTOFF | %s | %s | %s | after before-epoch\n" "$basename_f" "$human_size" "$human_time" >> "$TrackLog"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # Active session check
  if echo "$ACTIVE_FILES" | grep -qx "$f"; then
    echo "SKIPPED (active): $basename_f ($human_size, $human_time)"
    printf "SKIPPED_ACTIVE | %s | %s | %s | currently open by Devin\n" "$basename_f" "$human_size" "$human_time" >> "$TrackLog"
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # Archive / dry-run
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "TRACKED: $basename_f ($human_size, $human_time)"
    printf "DRY_RUN | %s | %s | %s | would archive\n" "$basename_f" "$human_size" "$human_time" >> "$TrackLog"
    MOVED=$((MOVED + 1))
  else
    echo "Archiving: $basename_f ($human_size, $human_time)"
    mv "$f" "$BackupDir/"
    printf "ARCHIVED | %s | %s | %s | archived to backup\n" "$basename_f" "$human_size" "$human_time" >> "$TrackLog"
    MOVED=$((MOVED + 1))
  fi
done

echo ""
if [ "$DRY_RUN" -eq 1 ]; then
  echo "Tracked $MOVED file(s); none moved."
else
  if [ "$MOVED" -gt 0 ]; then
    echo "Archived $MOVED file(s) to: $BackupDir"
  else
    echo "No chat files matched criteria."
  fi
fi

[ "$SKIPPED" -gt 0 ] && echo "Skipped $SKIPPED file(s)."

if [ -d "$BackupDir" ]; then
  BACKUP_SIZE=$(du -sh "$BackupDir" 2>/dev/null | cut -f1)
  echo "Current backup folder size: $BACKUP_SIZE"
fi

echo ""
echo "Track log: $TrackLog"
echo "Delete the backup later with:"
echo "rm -rf \"$BackupDir\""
echo ""
echo "To preview without moving, run: $0 --dry-run"
