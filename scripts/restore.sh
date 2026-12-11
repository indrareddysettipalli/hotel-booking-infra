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
SOURCE_DB="${POSTGRES_DB:-hotel_db}"
RESTORE_DB="${RESTORE_DB:-${SOURCE_DB}_restore}"
BACKUP_DIR="${BACKUP_DIR:-backups}"

run_psql() {
  local db="$1"
  shift
  docker compose exec -T "$DB_SERVICE" psql -U "$DB_USER" -d "$db" -v ON_ERROR_STOP=1 "$@"
}

if [ $# -ge 1 ]; then
  BACKUP_FILE="$1"
else
  BACKUP_FILE="$(ls -1t "$BACKUP_DIR"/*.sql.gz 2>/dev/null | head -n 1 || true)"
fi

if [ -z "$BACKUP_FILE" ] || [ ! -f "$BACKUP_FILE" ]; then
  echo "ERROR: no backup file found. Run ./scripts/backup.sh first or pass a file path."
  exit 1
fi

if [ "$RESTORE_DB" = "$SOURCE_DB" ]; then
  echo "ERROR: RESTORE_DB is the same as the main database ($SOURCE_DB). Pick another name."
  exit 1
fi

echo ">> Using backup file: $BACKUP_FILE"

if ! docker compose exec -T "$DB_SERVICE" pg_isready -U "$DB_USER" > /dev/null 2>&1; then
  echo "ERROR: database is not running. Start it first with: docker compose up -d"
  exit 1
fi

echo ">> Creating fresh database '$RESTORE_DB'..."
run_psql postgres -q -c "DROP DATABASE IF EXISTS \"$RESTORE_DB\" WITH (FORCE);"
run_psql postgres -q -c "CREATE DATABASE \"$RESTORE_DB\";"

echo ">> Restoring data..."
gunzip -c "$BACKUP_FILE" | run_psql "$RESTORE_DB" -q > /dev/null

echo ">> Verifying restore..."

CHECK_SQL="
SELECT 'hotel_bookings rows', count(*)::text FROM hotel_bookings
UNION ALL
SELECT 'booking_events rows', count(*)::text FROM booking_events
UNION ALL
SELECT 'total amount', sum(amount)::text FROM hotel_bookings
UNION ALL
SELECT 'indexes', count(*)::text FROM pg_indexes WHERE schemaname = 'public';
"

SOURCE_RESULT="$(run_psql "$SOURCE_DB" -At -F ': ' -c "$CHECK_SQL")"
RESTORE_RESULT="$(run_psql "$RESTORE_DB" -At -F ': ' -c "$CHECK_SQL")"

echo
echo "Original ($SOURCE_DB):"
echo "$SOURCE_RESULT" | sed 's/^/  /'
echo
echo "Restored ($RESTORE_DB):"
echo "$RESTORE_RESULT" | sed 's/^/  /'
echo

if [ "$SOURCE_RESULT" = "$RESTORE_RESULT" ]; then
  echo ">> Restore OK: restored database matches the original."
else
  echo ">> WARNING: restored database does not match the original."
  echo "   This is expected only if data changed in '$SOURCE_DB' after the backup was taken."
  exit 1
fi
