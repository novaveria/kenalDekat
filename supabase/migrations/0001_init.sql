-- ============================================================================
-- kenalDekat — initial schema
-- Rooms, players (max 35) and turn-based game state, synced over Supabase
-- Realtime. Players authenticate with Supabase Anonymous Sign-in, so
-- `players.id` is always `auth.uid()` and RLS can be written against it.
--
-- Enable Authentication → Sign In / Providers → Anonymous sign-ins first.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
do $$ begin
  create type room_status as enum ('lobby', 'playing', 'finished');
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table if not exists public.rooms (
  id              uuid primary key default gen_random_uuid(),
  code            text not null unique,
  host_id         uuid not null,
  status          room_status not null default 'lobby',

  -- Admin settings, chosen in the lobby before the game starts.
  categories      text[] not null default '{}',      -- empty = every category
  card_limit      int,                               -- null = unlimited

  -- Game state. `deck` holds question ids from src/data/questions.json.
  deck            text[] not null default '{}',
  card_index      int not null default 0,
  turn_index      int not null default 0,
  is_revealed     boolean not null default false,

  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),

  constraint rooms_code_format check (code ~ '^[A-Z0-9]{6}$'),
  constraint rooms_card_limit_positive check (card_limit is null or card_limit > 0),
  constraint rooms_card_index_non_negative check (card_index >= 0),
  constraint rooms_turn_index_non_negative check (turn_index >= 0)
);

create table if not exists public.players (
  id          uuid primary key,                      -- = auth.uid()
  room_id     uuid not null references public.rooms (id) on delete cascade,
  nickname    text not null,
  seat        int not null,                          -- turn order within the room
  is_host     boolean not null default false,
  joined_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),

  constraint players_nickname_length check (char_length(nickname) between 1 and 16),
  constraint players_seat_range check (seat between 1 and 35),
  unique (room_id, seat)
);

-- Nicknames are unique per room, case-insensitively.
create unique index if not exists players_room_nickname_key
  on public.players (room_id, lower(nickname));

create index if not exists players_room_id_idx on public.players (room_id);
create index if not exists rooms_last_activity_idx on public.rooms (last_activity_at);

-- ---------------------------------------------------------------------------
-- Constants & helpers
-- ---------------------------------------------------------------------------

-- Hard ceiling for a single room. Mirrors MAX_PLAYERS in src/lib/constants.ts.
create or replace function public.max_players()
returns int language sql immutable as $$ select 35 $$;

-- Room codes avoid 0/O and 1/I so they can be read aloud without confusion.
create or replace function public.generate_room_code()
returns text
language plpgsql
volatile
as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  candidate text;
  i int;
begin
  for attempt in 1..50 loop
    candidate := '';
    for i in 1..6 loop
      candidate := candidate || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
    end loop;
    if not exists (select 1 from public.rooms where code = candidate) then
      return candidate;
    end if;
  end loop;
  raise exception 'could_not_generate_room_code';
end;
$$;

-- SECURITY DEFINER so RLS policies on `players` can call it without recursing
-- into the very policy being evaluated.
create or replace function public.is_room_member(p_room_id uuid)
returns boolean
language sql
security definer
set search_path = public, pg_temp
stable
as $$
  select exists (
    select 1 from public.players
    where room_id = p_room_id and id = auth.uid()
  );
$$;

create or replace function public.is_room_host(p_room_id uuid)
returns boolean
language sql
security definer
set search_path = public, pg_temp
stable
as $$
  select exists (
    select 1 from public.rooms
    where id = p_room_id and host_id = auth.uid()
  );
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  new.last_activity_at := now();
  return new;
end;
$$;

drop trigger if exists rooms_touch_updated_at on public.rooms;
create trigger rooms_touch_updated_at
  before update on public.rooms
  for each row execute function public.touch_updated_at();

-- Enforces the 35-player ceiling at the database, not just in the UI.
create or replace function public.enforce_room_capacity()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  occupied int;
  room_state room_status;
begin
  select status into room_state from public.rooms where id = new.room_id for update;

  if room_state is null then
    raise exception 'room_not_found';
  end if;

  if room_state <> 'lobby' then
    raise exception 'room_already_started';
  end if;

  select count(*) into occupied from public.players where room_id = new.room_id;

  if occupied >= public.max_players() then
    raise exception 'room_full';
  end if;

  return new;
end;
$$;

drop trigger if exists players_enforce_capacity on public.players;
create trigger players_enforce_capacity
  before insert on public.players
  for each row execute function public.enforce_room_capacity();

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.rooms enable row level security;
alter table public.players enable row level security;

-- Rooms are only readable by the people inside them. Discovery happens through
-- join_room(), which is SECURITY DEFINER, so a room code stays the only way in.
drop policy if exists rooms_select_members on public.rooms;
create policy rooms_select_members on public.rooms
  for select to authenticated
  using (public.is_room_member(id));

-- Only the host edits settings directly; game progression goes through RPCs.
drop policy if exists rooms_update_host on public.rooms;
create policy rooms_update_host on public.rooms
  for update to authenticated
  using (host_id = auth.uid())
  with check (host_id = auth.uid());

drop policy if exists rooms_delete_host on public.rooms;
create policy rooms_delete_host on public.rooms
  for delete to authenticated
  using (host_id = auth.uid());

drop policy if exists players_select_members on public.players;
create policy players_select_members on public.players
  for select to authenticated
  using (public.is_room_member(room_id));

-- A player may only ever edit or remove their own row; the host may remove any.
drop policy if exists players_update_self on public.players;
create policy players_update_self on public.players
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

drop policy if exists players_delete_self_or_host on public.players;
create policy players_delete_self_or_host on public.players
  for delete to authenticated
  using (id = auth.uid() or public.is_room_host(room_id));

-- ---------------------------------------------------------------------------
-- RPCs — every state change that needs to be atomic or checked server-side
-- ---------------------------------------------------------------------------

create or replace function public.create_room(
  p_nickname text,
  p_categories text[] default '{}',
  p_card_limit int default null
)
returns public.rooms
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_room public.rooms;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  insert into public.rooms (code, host_id, categories, card_limit)
  values (public.generate_room_code(), v_uid, coalesce(p_categories, '{}'), p_card_limit)
  returning * into v_room;

  insert into public.players (id, room_id, nickname, seat, is_host)
  values (v_uid, v_room.id, btrim(p_nickname), 1, true);

  return v_room;
end;
$$;

create or replace function public.join_room(p_code text, p_nickname text)
returns public.rooms
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_room public.rooms;
  v_next_seat int;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  select * into v_room from public.rooms where code = upper(btrim(p_code)) for update;

  if v_room.id is null then
    raise exception 'room_not_found';
  end if;

  -- Rejoining (refresh, dropped connection) just returns the room.
  if exists (select 1 from public.players where room_id = v_room.id and id = v_uid) then
    update public.players set last_seen_at = now()
      where room_id = v_room.id and id = v_uid;
    return v_room;
  end if;

  if v_room.status <> 'lobby' then
    raise exception 'room_already_started';
  end if;

  select coalesce(max(seat), 0) + 1 into v_next_seat
    from public.players where room_id = v_room.id;

  if v_next_seat > public.max_players() then
    raise exception 'room_full';
  end if;

  begin
    insert into public.players (id, room_id, nickname, seat)
    values (v_uid, v_room.id, btrim(p_nickname), v_next_seat);
  exception when unique_violation then
    raise exception 'nickname_taken';
  end;

  update public.rooms set last_activity_at = now() where id = v_room.id;

  return v_room;
end;
$$;

create or replace function public.start_game(
  p_room_id uuid,
  p_deck text[],
  p_categories text[],
  p_card_limit int default null
)
returns public.rooms
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room public.rooms;
begin
  if not public.is_room_host(p_room_id) then
    raise exception 'not_host';
  end if;

  if coalesce(array_length(p_deck, 1), 0) = 0 then
    raise exception 'empty_deck';
  end if;

  update public.rooms
     set status = 'playing',
         deck = p_deck,
         categories = coalesce(p_categories, '{}'),
         card_limit = p_card_limit,
         card_index = 0,
         turn_index = 0,
         is_revealed = false
   where id = p_room_id
   returning * into v_room;

  return v_room;
end;
$$;

-- Flip the current card face-up. Anyone in the room may do it, so a spectator
-- watching on another screen stays in sync with the player holding the phone.
create or replace function public.reveal_card(p_room_id uuid)
returns public.rooms
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room public.rooms;
begin
  if not public.is_room_member(p_room_id) then
    raise exception 'not_a_member';
  end if;

  update public.rooms set is_revealed = true
   where id = p_room_id and status = 'playing'
   returning * into v_room;

  if v_room.id is null then
    raise exception 'game_not_running';
  end if;

  return v_room;
end;
$$;

-- Advance to the next card and hand the turn to the next player.
create or replace function public.advance_card(p_room_id uuid)
returns public.rooms
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room public.rooms;
  v_deck_size int;
begin
  if not public.is_room_member(p_room_id) then
    raise exception 'not_a_member';
  end if;

  select * into v_room from public.rooms where id = p_room_id for update;

  if v_room.id is null then
    raise exception 'room_not_found';
  end if;

  if v_room.status <> 'playing' then
    raise exception 'game_not_running';
  end if;

  v_deck_size := coalesce(array_length(v_room.deck, 1), 0);

  if v_room.card_index + 1 >= v_deck_size then
    update public.rooms
       set status = 'finished', is_revealed = false
     where id = p_room_id
     returning * into v_room;
    return v_room;
  end if;

  update public.rooms
     set card_index = card_index + 1,
         turn_index = turn_index + 1,
         is_revealed = false
   where id = p_room_id
   returning * into v_room;

  return v_room;
end;
$$;

create or replace function public.leave_room(p_room_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_was_host boolean;
  v_heir uuid;
begin
  select is_host into v_was_host
    from public.players where room_id = p_room_id and id = v_uid;

  if v_was_host is null then
    return; -- not in this room; nothing to do
  end if;

  delete from public.players where room_id = p_room_id and id = v_uid;

  -- The room dies with its last player; otherwise the next seat inherits it.
  if not exists (select 1 from public.players where room_id = p_room_id) then
    delete from public.rooms where id = p_room_id;
    return;
  end if;

  if v_was_host then
    select id into v_heir
      from public.players where room_id = p_room_id order by seat limit 1;

    update public.players set is_host = true where id = v_heir;
    update public.rooms set host_id = v_heir where id = p_room_id;
  end if;
end;
$$;

create or replace function public.kick_player(p_room_id uuid, p_player_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not public.is_room_host(p_room_id) then
    raise exception 'not_host';
  end if;

  if p_player_id = auth.uid() then
    raise exception 'cannot_kick_self';
  end if;

  delete from public.players where room_id = p_room_id and id = p_player_id;
end;
$$;

-- Housekeeping for abandoned rooms. Schedule with pg_cron if available.
create or replace function public.purge_stale_rooms(p_older_than interval default '24 hours')
returns int
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_deleted int;
begin
  delete from public.rooms where last_activity_at < now() - p_older_than;
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;

-- ---------------------------------------------------------------------------
-- Grants — anon key callers arrive as `authenticated` after anonymous sign-in
-- ---------------------------------------------------------------------------
-- Table privileges. Inserts are deliberately absent: rows are only ever created
-- through create_room() / join_room(), which validate the room first.
grant select, update, delete on public.rooms to authenticated;
grant select, update, delete on public.players to authenticated;

revoke all on function public.purge_stale_rooms(interval) from public;

grant execute on function public.create_room(text, text[], int) to authenticated;
grant execute on function public.join_room(text, text) to authenticated;
grant execute on function public.start_game(uuid, text[], text[], int) to authenticated;
grant execute on function public.reveal_card(uuid) to authenticated;
grant execute on function public.advance_card(uuid) to authenticated;
grant execute on function public.leave_room(uuid) to authenticated;
grant execute on function public.kick_player(uuid, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Realtime
-- ---------------------------------------------------------------------------
alter publication supabase_realtime add table public.rooms;
alter publication supabase_realtime add table public.players;

-- Realtime sends full old rows on delete/update only with replica identity full.
alter table public.rooms replica identity full;
alter table public.players replica identity full;
