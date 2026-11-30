#!/usr/bin/env bash
# Run the SQL test files in supabase/tests/sql against DATABASE_URL (already migrated + seeded).
# Used both for the throwaway local PostgreSQL and for the real local Supabase stack in CI.
# Each test file runs in its own transaction and rolls back, so files are independent.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${DATABASE_URL:?DATABASE_URL is required}"
PSQL_BIN="${PSQL_BIN:-psql}"
if [ -n "${PG_BIN:-}" ]; then PSQL_BIN="$PG_BIN/psql"; fi

"$PSQL_BIN" "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f "$ROOT/supabase/tests/sql/_helpers.sql"

shopt -s nullglob
passed=0; failed=0
for f in "$ROOT"/supabase/tests/sql/[0-9]*.sql; do
  name="$(basename "$f")"
  if out=$("$PSQL_BIN" "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -X -f "$f" 2>&1); then
    n=$(grep -c "ok - " <<<"$out" || true)
    echo "PASS $name ($n assertions)"
    passed=$((passed + 1))
  else
    echo "FAIL $name"
    grep -E "ok - |FAIL|ERROR" <<<"$out" | tail -15
    failed=$((failed + 1))
  fi
done
echo "SQL test files: $passed passed, $failed failed"
[ "$failed" -eq 0 ]
