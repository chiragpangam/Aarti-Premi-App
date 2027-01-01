-- Aarti App: database security rules for the "rooms" table.
-- Run in Supabase: SQL Editor > New query.
--
-- What you get:
--   * anyone can READ rooms (members need this to join and follow)
--   * only the phone that CREATED a room can change or delete it

-- ------------------------------------------------------------------
-- STEP A (read only). Run this first, on its own, and keep a copy of
-- the result. It shows the rules you have today.
-- ------------------------------------------------------------------
select policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname = 'public' and tablename = 'rooms';

-- ------------------------------------------------------------------
-- STEP B. Select from "begin;" down to "commit;" and run it.
-- If any line fails, nothing changes.
-- ------------------------------------------------------------------
begin;

alter table public.rooms enable row level security;

-- Remove the old rules, whatever their names are.
do $$
declare
  p record;
begin
  for p in
    select policyname from pg_policies
    where schemaname = 'public' and tablename = 'rooms'
  loop
    execute format('drop policy %I on public.rooms', p.policyname);
  end loop;
end $$;

create policy "anyone can read rooms"
  on public.rooms for select
  to anon, authenticated
  using (true);

create policy "host creates own room"
  on public.rooms for insert
  to authenticated
  with check (host_id = (select auth.uid())::text);

create policy "host updates own room"
  on public.rooms for update
  to authenticated
  using (host_id = (select auth.uid())::text)
  with check (host_id = (select auth.uid())::text);

create policy "host deletes own room"
  on public.rooms for delete
  to authenticated
  using (host_id = (select auth.uid())::text);

commit;

-- ------------------------------------------------------------------
-- UNDO, only if something stops working and you need rooms to be open
-- again while we look at it. Remove the "--" at the start of each line.
-- ------------------------------------------------------------------
-- begin;
-- drop policy "anyone can read rooms" on public.rooms;
-- drop policy "host creates own room" on public.rooms;
-- drop policy "host updates own room" on public.rooms;
-- drop policy "host deletes own room" on public.rooms;
-- create policy "temporary open access" on public.rooms
--   for all to anon, authenticated using (true) with check (true);
-- commit;
