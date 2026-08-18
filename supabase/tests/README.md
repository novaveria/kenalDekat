# Schema tests

`01_schema_test.sql` exercises the migration against a throwaway Postgres 16
instance: the 35-player ceiling, nickname collisions, host inheritance, the
game lifecycle, and every RLS policy (an outsider sees zero rows; a player
cannot rename anyone else; a non-host cannot edit room settings).

`00_supabase_stub.sql` stands in for the Supabase platform objects the
migration depends on — the `authenticated` role, `auth.uid()`, and the
`supabase_realtime` publication — so the same SQL runs on plain Postgres.

```bash
initdb -D /tmp/kd-pg/data -A trust -U postgres
pg_ctl -D /tmp/kd-pg/data -o '-k /tmp/kd-pg -p 5433' start

psql -h /tmp/kd-pg -p 5433 -U postgres -f supabase/tests/00_supabase_stub.sql
psql -h /tmp/kd-pg -p 5433 -U postgres -f supabase/migrations/0001_init.sql
psql -h /tmp/kd-pg -p 5433 -U postgres -f supabase/tests/01_schema_test.sql
```

Expected failures are part of the output — `nickname_taken`, `room_full`,
`not_host`, `room_already_started`, `cannot_kick_self`, `room_not_found`, plus
`UPDATE 0` where RLS blocks a write.
