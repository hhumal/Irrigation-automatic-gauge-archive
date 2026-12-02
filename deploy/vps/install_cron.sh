#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="${RIVERNET_ARCHIVE_DIR:-$HOME/rivernet-archive}"
LOG_DIR="${RIVERNET_LOG_DIR:-$HOME/rivernet-archive-logs}"
RUNNER="$REPO_DIR/deploy/vps/run_archive.sh"
LOG_FILE="$LOG_DIR/archive.log"
TAG="# rivernet-archive-vps"

if [[ ! -x "$RUNNER" ]]; then
  printf 'Archive runner is missing or not executable: %s\n' "$RUNNER" >&2
  exit 1
fi

mkdir -p "$LOG_DIR"

current_crontab="$(crontab -l 2>/dev/null || true)"
filtered_crontab="$(
  printf '%s\n' "$current_crontab" |
    grep -vF "$TAG" || true
)"

{
  printf '%s\n' "$filtered_crontab"
  printf '15 1,13 * * * RIVERNET_ARCHIVE_DIR=%q RIVERNET_LOG_DIR=%q %q backfill >> %q 2>&1 %s\n' \
    "$REPO_DIR" "$LOG_DIR" "$RUNNER" "$LOG_FILE" "$TAG"
  printf '30 2 * * * RIVERNET_ARCHIVE_DIR=%q RIVERNET_LOG_DIR=%q %q housekeep >> %q 2>&1 %s\n' \
    "$REPO_DIR" "$LOG_DIR" "$RUNNER" "$LOG_FILE" "$TAG"
} | crontab -

printf 'Installed VPS archive crontab for %s\n' "$REPO_DIR"
printf 'Backfill runs: 01:15 and 13:15 UTC\n'
printf 'Housekeeping runs: 02:30 UTC\n'
