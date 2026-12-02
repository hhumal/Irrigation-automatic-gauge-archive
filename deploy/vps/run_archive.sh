#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="${RIVERNET_ARCHIVE_DIR:-$HOME/rivernet-archive}"
LOG_DIR="${RIVERNET_LOG_DIR:-$HOME/rivernet-archive-logs}"
LOCK_FILE="${RIVERNET_LOCK_FILE:-$HOME/.rivernet-archive.lock}"
BRANCH="${RIVERNET_ARCHIVE_BRANCH:-main}"
REMOTE="${RIVERNET_ARCHIVE_REMOTE:-origin}"
JOB="${1:-backfill}"

case "$JOB" in
  backfill|housekeep) ;;
  *)
    printf 'Invalid job: %s (expected backfill or housekeep)\n' "$JOB" >&2
    exit 2
    ;;
esac

mkdir -p "$LOG_DIR"
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  printf '%s archive run skipped: another run holds %s\n' \
    "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" "$LOCK_FILE"
  exit 0
fi

cd "$REPO_DIR"

if ! git diff --quiet || ! git diff --cached --quiet; then
  printf '%s archive run aborted: checkout has uncommitted changes\n' \
    "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" >&2
  exit 1
fi

printf '\n[%s] Starting %s run\n' \
  "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" "$JOB"

git pull --ff-only "$REMOTE" "$BRANCH"

case "$JOB" in
  backfill) python3 backfill.py ;;
  housekeep) python3 housekeep.py ;;
esac

git add -- data archive state
if git diff --cached --quiet; then
  printf '[%s] No archive changes to commit.\n' \
    "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
  exit 0
fi

git -c user.name="hhumal" \
  -c user.email="hhumal@users.noreply.github.com" \
  commit -m "$JOB: update archive from VPS $(date -u +'%Y-%m-%dT%H:%M:%SZ')"

for attempt in 1 2 3; do
  if git push "$REMOTE" "HEAD:$BRANCH"; then
    printf '[%s] Archive run completed and pushed.\n' \
      "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
    exit 0
  fi

  printf '[%s] Push failed (attempt %s); rebasing on %s/%s\n' \
    "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" "$attempt" "$REMOTE" "$BRANCH" >&2
  git pull --rebase --autostash "$REMOTE" "$BRANCH"
done

printf '[%s] Push failed after 3 attempts\n' \
  "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" >&2
exit 1
