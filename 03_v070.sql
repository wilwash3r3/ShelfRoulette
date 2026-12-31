-- =====================================================================
-- Shelf Roulette: database update for v0.7
-- Run once, after 02_stage1.sql: Supabase dashboard → SQL Editor → New query → paste all → Run.
-- It's safe to run again. It deletes no data.
--
-- What it adds:
--   1. watches   the dates you watched or played something. Only you can see yours.
--   2. backups   a weekly copy of the collection, kept inside the database
--   3. make_backup() and restore_backup()
-- =====================================================================

-- ---------- 1. Watch history ----------
create table if not exists public.watches (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  item_id      uuid not null,
  watched_on   date not null,
  created_at   timestamptz not null default now(),
  -- the pair means a watch can only point at a title in the SAME collection
  foreign key (household_id, item_id) references public.items(household_id, id) on delete cascade
);
create index if not exists watches_user_idx on public.watches (user_id, household_id);
create index if not exists watches_item_idx on public.watches (household_id, item_id);
alter table public.watches enable row level security;
drop policy if exists watches_own on public.watches;
create policy watches_own on public.watches for all to authenticated
  using      (user_id = (select auth.uid()) and public.is_member(household_id))
  with check (user_id = (select auth.uid()) and public.is_member(household_id));

-- ---------- 2. Backups ----------
-- Each person has their own copies, because a copy includes their private seen marks, tags and dates.
create table if not exists public.backups (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  made_at      timestamptz not null default now(),
  titles       int not null default 0,
  data         jsonb not null
);
create index if not exists backups_own_idx on public.backups (user_id, household_id, made_at desc);
create index if not exists backups_household_idx on public.backups (household_id);
alter table public.backups enable row level security;
drop policy if exists backups_own on public.backups;
create policy backups_own on public.backups for all to authenticated
  using      (user_id = (select auth.uid()) and public.is_member(household_id))
  with check (user_id = (select auth.uid()) and public.is_member(household_id));

-- Least privilege: signed-out visitors get nothing, and a backup can't be edited after it's made
revoke all on public.watches, public.backups from anon, authenticated;
grant select, insert, update, delete on public.watches to authenticated;
grant select, insert, delete on public.backups to authenticated;

-- ---------- 3. Make a backup ----------
-- "security invoker" means it runs with YOUR permissions, so it can only copy what you're allowed to see.
create or replace function public.make_backup(p_household uuid) returns timestamptz
language plpgsql security invoker set search_path = public as $$
declare v_at timestamptz;
begin
  if auth.uid() is null or not public.is_member(p_household) then raise exception 'Not a member of this collection'; end if;
  insert into public.backups (household_id, made_at, titles, data)
  select p_household, clock_timestamp(),
    (select count(*) from public.items where household_id = p_household and not archived),
    jsonb_build_object(
      'locations', (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.locations x where x.household_id = p_household),
      'items',     (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.items     x where x.household_id = p_household),
      'barcodes',  (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.barcodes  x where x.household_id = p_household),
      'loans',     (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.loans     x where x.household_id = p_household),
      'notes',     (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.notes     x where x.household_id = p_household and x.user_id = auth.uid()),
      'watches',   (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from public.watches   x where x.household_id = p_household and x.user_id = auth.uid()))
  returning made_at into v_at;
  -- keep the newest 8
  delete from public.backups where household_id = p_household and user_id = auth.uid() and id not in (
    select id from public.backups where household_id = p_household and user_id = auth.uid() order by made_at desc limit 8);
  return v_at;
end $$;

-- ---------- 4. Put a backup back ----------
-- Titles, shelves, barcodes and your own marks go back to how they were. Titles added since then stay, and so do
-- loans as they are now (a loan missing today is put back). It all works or nothing changes.
create or replace function public.restore_backup(p_backup uuid) returns jsonb
language plpgsql security invoker set search_path = public as $$
declare b public.backups; n_item int; n_code int; n_loan int; n_note int; n_watch int;
begin
  select * into b from public.backups where id = p_backup;      -- the privacy rule only finds your own
  if not found then raise exception 'That backup is not there any more'; end if;
  perform public.make_backup(b.household_id);                   -- so a restore can be undone

  insert into public.locations (id, household_id, name, sort)
  select x.id, b.household_id, x.name, x.sort from jsonb_populate_recordset(null::public.locations, b.data->'locations') x
  on conflict do nothing;

  insert into public.items as t (id, household_id, kind, title, format, category, edition, box_set, condition, location_id, genres, description, year, details, in_reel, archived)
  select x.id, b.household_id, x.kind, x.title, x.format, x.category, x.edition, x.box_set, x.condition,
    (select l.id from public.locations l left join jsonb_populate_recordset(null::public.locations, b.data->'locations') o on o.id = x.location_id
      where l.household_id = b.household_id and (l.id = x.location_id or l.name = o.name) order by (l.id = x.location_id) desc limit 1),
    x.genres, x.description, x.year, x.details, x.in_reel, x.archived
  from jsonb_populate_recordset(null::public.items, b.data->'items') x
  on conflict (id) do update set kind = excluded.kind, title = excluded.title, format = excluded.format, category = excluded.category, edition = excluded.edition,
    box_set = excluded.box_set, condition = excluded.condition, location_id = excluded.location_id, genres = excluded.genres, description = excluded.description,
    year = excluded.year, details = excluded.details, in_reel = excluded.in_reel, archived = excluded.archived
  where t.household_id = b.household_id
    and (t.kind, t.title, t.format, t.category, t.edition, t.box_set, t.condition, t.location_id, t.genres, t.description, t.year, t.details, t.in_reel, t.archived)
      is distinct from (excluded.kind, excluded.title, excluded.format, excluded.category, excluded.edition, excluded.box_set, excluded.condition,
        excluded.location_id, excluded.genres, excluded.description, excluded.year, excluded.details, excluded.in_reel, excluded.archived);
  get diagnostics n_item = row_count;

  insert into public.barcodes as t (household_id, code, item_id)
  select b.household_id, x.code, x.item_id from jsonb_populate_recordset(null::public.barcodes, b.data->'barcodes') x
  on conflict (household_id, code) do update set item_id = excluded.item_id where t.item_id <> excluded.item_id;
  get diagnostics n_code = row_count;

  insert into public.loans (id, household_id, item_id, borrower, out_at, back_at, note)
  select x.id, b.household_id, x.item_id, x.borrower, x.out_at, x.back_at, x.note from jsonb_populate_recordset(null::public.loans, b.data->'loans') x
  on conflict do nothing;
  get diagnostics n_loan = row_count;

  insert into public.notes as t (user_id, household_id, item_id, seen, nostalgic, tags)
  select auth.uid(), b.household_id, x.item_id, x.seen, x.nostalgic, x.tags from jsonb_populate_recordset(null::public.notes, b.data->'notes') x
  on conflict (user_id, item_id) do update set seen = excluded.seen, nostalgic = excluded.nostalgic, tags = excluded.tags
  where (t.seen, t.nostalgic, t.tags) is distinct from (excluded.seen, excluded.nostalgic, excluded.tags);
  get diagnostics n_note = row_count;

  insert into public.watches (id, household_id, user_id, item_id, watched_on)
  select x.id, b.household_id, auth.uid(), x.item_id, x.watched_on from jsonb_populate_recordset(null::public.watches, b.data->'watches') x
  on conflict do nothing;
  get diagnostics n_watch = row_count;

  return jsonb_build_object('items', n_item, 'barcodes', n_code, 'loans', n_loan, 'notes', n_note, 'watches', n_watch);
end $$;

revoke execute on function public.make_backup(uuid), public.restore_backup(uuid) from public, anon;
grant execute on function public.make_backup(uuid), public.restore_backup(uuid) to authenticated;

-- Done. You should see "Success. No rows returned".
