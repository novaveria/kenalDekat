\set ON_ERROR_STOP off
\pset pager off

create or replace function pg_temp.as_user(p_uid uuid) returns void
  language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', p_uid::text, false);
end $$;

\echo '--- 1. host creates a room ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000001');
set role authenticated;
select code, status, card_limit from create_room('Rozzan', array['deep-talk'], 20);
reset role;
select set_config('kd.code', (select code from rooms limit 1), false);

\echo '--- 2. second player joins ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000002');
set role authenticated;
select code from join_room(current_setting('kd.code'), 'Budi');
reset role;
select nickname, seat, is_host from players order by seat;

\echo '--- 3. duplicate nickname (different case) is rejected ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000003');
set role authenticated;
select code from join_room(current_setting('kd.code'), 'budi');
reset role;

\echo '--- 4. non-member cannot see the room or its players ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000099');
set role authenticated;
select count(*) as rooms_visible_to_outsider from rooms;
select count(*) as players_visible_to_outsider from players;
reset role;

\echo '--- 5. fill the room to 35 and try one more ---'
do $$
declare i int;
begin
  for i in 3..35 loop
    perform set_config('request.jwt.claim.sub',
      ('00000000-0000-0000-0000-0000000000' || lpad(i::text, 2, '0'))::uuid::text, false);
    set role authenticated;
    perform join_room(current_setting('kd.code'), 'Player' || i);
    reset role;
  end loop;
end $$;
select count(*) as players_in_room from players;

select pg_temp.as_user('00000000-0000-0000-0000-000000000036');
set role authenticated;
select code from join_room(current_setting('kd.code'), 'Player36');
reset role;

\echo '--- 6. non-host cannot start the game ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000002');
set role authenticated;
select status from start_game((select id from rooms limit 1), array['dep-001','dep-002'], array['deep-talk'], 20);
reset role;

\echo '--- 7. host starts the game ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000001');
set role authenticated;
select status, card_index, turn_index, array_length(deck,1) as deck_size
  from start_game((select id from rooms limit 1), array['dep-001','dep-002'], array['deep-talk'], 20);
reset role;

\echo '--- 8. joining a running room is rejected ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000037');
set role authenticated;
select code from join_room(current_setting('kd.code'), 'Telat');
reset role;

\echo '--- 9. any member can reveal and advance; deck end finishes the game ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000002');
set role authenticated;
select is_revealed from reveal_card((select id from rooms limit 1));
select card_index, turn_index, is_revealed from advance_card((select id from rooms limit 1));
select status, card_index from advance_card((select id from rooms limit 1));
reset role;

\echo '--- 10. host leaves; the next seat inherits the room ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000001');
set role authenticated;
select leave_room((select id from rooms limit 1));
reset role;
select p.nickname, p.is_host, (r.host_id = p.id) as matches_room_host
  from players p join rooms r on r.id = p.room_id where p.is_host;

\echo '--- 11. new host kicks a player, and cannot kick themselves ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000002');
set role authenticated;
select kick_player((select id from rooms limit 1), '00000000-0000-0000-0000-000000000003');
select kick_player((select id from rooms limit 1), '00000000-0000-0000-0000-000000000002');
reset role;
select count(*) as players_left from players;

\echo '--- 12. a player cannot rename someone else ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000004');
set role authenticated;
update players set nickname = 'Hacked' where id = '00000000-0000-0000-0000-000000000005';
update players set nickname = 'Namaku' where id = '00000000-0000-0000-0000-000000000004';
reset role;
select nickname from players where id in ('00000000-0000-0000-0000-000000000004','00000000-0000-0000-0000-000000000005') order by nickname;

\echo '--- 13. a non-host cannot edit room settings ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000004');
set role authenticated;
update rooms set card_limit = 999;
reset role;
select card_limit from rooms;

\echo '--- 14. wrong code ---'
select pg_temp.as_user('00000000-0000-0000-0000-000000000050');
set role authenticated;
select code from join_room('ZZZZZZ', 'Nyasar');
reset role;
