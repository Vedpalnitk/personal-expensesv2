#!/usr/bin/env bash
# Back up the PostgreSQL database to a timestamped .sql file.
# Usage: ./scripts/backup-db.sh [output_dir]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${1:-$PROJECT_DIR/backups}"

# Load DATABASE_URL from .env files
if [ -f "$PROJECT_DIR/apps/web/.env.local" ]; then
  source "$PROJECT_DIR/apps/web/.env.local"
elif [ -f "$PROJECT_DIR/.env" ]; then
  source "$PROJECT_DIR/.env"
fi

if [ -z "${DATABASE_URL:-}" ]; then
  echo "ERROR: DATABASE_URL is not set. Check your .env files." >&2
  exit 1
fi

# Strip ?schema=public (or similar) — pg_dump doesn't support it
DATABASE_URL="${DATABASE_URL%%\?*}"

mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="$BACKUP_DIR/backup_${TIMESTAMP}.sql"

echo "Backing up database to $BACKUP_FILE ..."
pg_dump "$DATABASE_URL" --no-owner --no-acl > "$BACKUP_FILE"

SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
echo "Backup complete: $BACKUP_FILE ($SIZE)"

# Keep only the 10 most recent backups
cd "$BACKUP_DIR"
ls -t backup_*.sql 2>/dev/null | tail -n +11 | xargs rm -f 2>/dev/null || true

echo "Done."
