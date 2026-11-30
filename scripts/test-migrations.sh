#!/usr/bin/env bash
# Apply all Supabase migrations + seed to a throwaway local PostgreSQL cluster and run the
# RLS/constraint checks. Never touches a remote database. Requires PostgreSQL 15+ binaries.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PG_BIN="${PG_BIN:-$(dirname "$(command -v pg_ctl 2>/dev/null || ls -d /usr/lib/postgresql/*/bin/pg_ctl | tail -1)")}"
WORK="$(mktemp -d)"
PORT="${PGTEST_PORT:-55432}"
trap '"$PG_BIN/pg_ctl" -D "$WORK/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

RUN_AS=()
if [ "$(id -u)" = "0" ]; then
  id pgtest >/dev/null 2>&1 || useradd -M pgtest
  chown -R pgtest "$WORK"
  RUN_AS=(su pgtest -s /bin/bash -c)
fi
run() { if [ ${#RUN_AS[@]} -gt 0 ]; then "${RUN_AS[@]}" "$*"; else bash -c "$*"; fi; }

run "'$PG_BIN/initdb' -D '$WORK/data' -U postgres -A trust >/dev/null"
run "'$PG_BIN/pg_ctl' -D '$WORK/data' -o '-p $PORT -k $WORK -c listen_addresses=' -l '$WORK/log' -w start >/dev/null"

PSQL=("$PG_BIN/psql" -h "$WORK" -p "$PORT" -U postgres -d postgres -v ON_ERROR_STOP=1 -q)
"${PSQL[@]}" -f "$ROOT/supabase/tests/local_auth_stub.sql"
for f in "$ROOT"/supabase/migrations/*.sql; do
  echo "migrate: $(basename "$f")"
  "${PSQL[@]}" -f "$f"
done
"${PSQL[@]}" -f "$ROOT/supabase/seed.sql"
PG_BIN="$PG_BIN" DATABASE_URL="postgresql://postgres@localhost:$PORT/postgres?host=$WORK" \
  bash "$ROOT/scripts/run-db-tests.sh"

# Upgrade test for 0008: data that existed under the Phase 1 schema must survive the move of
# ticker/exchange/ISIN/currency into the history tables (owner's condition for approving the drop).
echo "upgrade test: Phase 1 data through 0008"
"${PSQL[@]}" -c "create database upgrade_test"
UPSQL=("$PG_BIN/psql" -h "$WORK" -p "$PORT" -U postgres -d upgrade_test -v ON_ERROR_STOP=1 -q)
"${UPSQL[@]}" -f "$ROOT/supabase/tests/local_auth_stub.sql"
for f in "$ROOT"/supabase/migrations/*.sql; do
  case "$(basename "$f")" in 2026113000000[1-7]_*) "${UPSQL[@]}" -f "$f" ;; esac
done
"${UPSQL[@]}" -f "$ROOT/supabase/seed.sql"
"${UPSQL[@]}" -c "insert into public.instruments (id, exchange_id, symbol, isin, name, currency, listed_on, source, fetched_at)
  select '00000000-0000-0000-0000-0000000000c1', id, 'TESTLEGACY', 'XX0000000009', 'Synthetic legacy row', 'USD',
         '2000-01-03', 'manual', '2000-01-03T00:00:00Z' from public.exchanges where mic = 'XNYS'"
for f in "$ROOT"/supabase/migrations/*.sql; do
  case "$(basename "$f")" in 2026113000000[1-7]_*) ;; *) "${UPSQL[@]}" -f "$f" ;; esac
done
"${UPSQL[@]}" -c "do \$\$ begin
  if not exists (select 1 from public.instrument_listings l join public.exchanges e on e.id = l.exchange_id
    where l.instrument_id = '00000000-0000-0000-0000-0000000000c1' and l.symbol = 'TESTLEGACY' and e.mic = 'XNYS'
      and l.currency = 'USD' and l.valid_from = '2000-01-03' and l.valid_to is null) then
    raise exception 'FAIL: legacy listing not migrated'; end if;
  if not exists (select 1 from public.instrument_identifiers where instrument_id = '00000000-0000-0000-0000-0000000000c1'
    and id_type = 'isin' and id_value = 'XX0000000009') then raise exception 'FAIL: legacy ISIN not migrated'; end if;
end \$\$"
echo "PASS upgrade test (no identity data lost)"
