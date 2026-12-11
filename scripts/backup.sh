#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ -f .env ]; then
  set -a
  source .env
  set +a
fi

DB_SERVICE="db"
DB_USER="${POSTGRES_USER:-postgres}"
DB_NAME="${POSTGRES_DB:-hotel_db}"
BACKUP_DIR="${BACKUP_DIR:-backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${TIMESTAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"

echo ">> Checking database is reachable..."
if ! docker compose exec -T "$DB_SERVICE" pg_isready -U "$DB_USER" -d "$DB_NAME" > /dev/null 2>&1; then
  echo "ERROR: database is not running. Start it first with: docker compose up -d"
  exit 1
fi

echo ">> Backing up database '$DB_NAME'..."
if ! docker compose exec -T "$DB_SERVICE" \
      pg_dump -U "$DB_USER" -d "$DB_NAME" --no-owner --no-privileges \
      | gzip > "$BACKUP_FILE"; then
  echo "ERROR: pg_dump failed, removing incomplete file"
  rm -f "$BACKUP_FILE"
  exit 1
fi

if ! gzip -t "$BACKUP_FILE" || [ ! -s "$BACKUP_FILE" ]; then
  echo "ERROR: backup file looks broken: $BACKUP_FILE"
  exit 1
fi

echo ">> Backup completed"
echo "   file : $BACKUP_FILE"
echo "   size : $(du -h "$BACKUP_FILE" | cut -f1)"
