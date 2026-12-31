-- =====================================================================
-- Shelf Roulette: database update for Stage 1 (v0.6)
-- Run once, after 01_setup.sql: Supabase dashboard → SQL Editor → New query → paste all → Run.
-- It's safe to run again. It deletes no data.
-- If you ever re-run 01_setup.sql, run this one again right after it.
--
-- What it changes:
--   1. items.edition    allows 500 characters (one of your box sets lists 314)
--   2. loans.out_at     may be blank, meaning "out, but nobody remembers since when"
--   3. upc_lookups      stores the edition and cover links, and only the server function can write to it
--   4. import_collection()  the one-time import: everything goes in, or nothing does
-- =====================================================================

-- ---------- 1. Longer editions ----------
alter table public.items drop constraint if exists items_edition_check;
alter table public.items add constraint items_edition_check check (char_length(edition) <= 500);

-- ---------- 2. Loans with an unknown start date ----------
alter table public.loans alter column out_at drop not null;

-- ---------- 3. Barcode cache: more detail, and read-only for the app ----------
alter table public.upc_lookups add column if not exists edition text check (char_length(edition) <= 200);
alter table public.upc_lookups add column if not exists images  text[] not null default '{}';
alter table public.upc_lookups add column if not exists found   boolean not null default true;

-- Before this, any signed-in user could add a made-up title to the cache that everyone shares.
-- Now only the upc-lookup server function writes to it (least privilege).
drop policy if exists upc_add on public.upc_lookups;
revoke insert, update, delete on public.upc_lookups from authenticated;
grant select, insert, update on public.upc_lookups to service_role;
grant select on public.household_members to service_role;   -- so the function can check you belong to a collection

-- ---------- 4. One-time import ----------
-- A function runs as a single transaction: if any row is refused, the whole import is undone.
-- "security invoker" means it runs with YOUR permissions, so the privacy rules still apply inside it.
create or replace function public.import_collection(p_household uuid, p_data jsonb) returns jsonb
language plpgsql security invoker set search_path = public as $$
declare
  n_loc int; n_item int; n_code int; n_loan int; n_note int;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  if not public.is_owner(p_household) then raise exception 'Only the owner can import into this collection'; end if;

  -- lock the household row, so two devices can't both import at the same moment
  perform 1 from public.households where id = p_household for update;
  if exists (select 1 from public.items where household_id = p_household) then
    raise exception 'This collection already has titles in it';
  end if;

  insert into public.locations (id, household_id, name, sort)
  select x.id, p_household, x.name, coalesce(x.sort, 0)
  from jsonb_to_recordset(coalesce(p_data->'locations', '[]'::jsonb)) as x(id uuid, name text, sort int);
  get diagnostics n_loc = row_count;

  insert into public.items (id, household_id, kind, title, format, category, edition, box_set, condition,
                            location_id, genres, description, details, in_reel)
  select x.id, p_household, x.kind, x.title, x.format, x.category, x.edition, x.box_set, x.condition,
         x.location_id, coalesce(x.genres, '{}'), x.description, coalesce(x.details, '{}'::jsonb), coalesce(x.in_reel, true)
  from jsonb_to_recordset(coalesce(p_data->'items', '[]'::jsonb)) as x(
    id uuid, kind text, title text, format text, category text, edition text, box_set text, condition text,
    location_id uuid, genres text[], description text, details jsonb, in_reel boolean);
  get diagnostics n_item = row_count;

  insert into public.barcodes (household_id, code, item_id)
  select p_household, x.code, x.item_id
  from jsonb_to_recordset(coalesce(p_data->'barcodes', '[]'::jsonb)) as x(code text, item_id uuid);
  get diagnostics n_code = row_count;

  insert into public.loans (id, household_id, item_id, borrower, out_at, back_at)
  select x.id, p_household, x.item_id, x.borrower, x.out_at, x.back_at
  from jsonb_to_recordset(coalesce(p_data->'loans', '[]'::jsonb)) as x(
    id uuid, item_id uuid, borrower text, out_at timestamptz, back_at timestamptz);
  get diagnostics n_loan = row_count;

  insert into public.notes (user_id, household_id, item_id, seen, nostalgic, tags)
  select auth.uid(), p_household, x.item_id, x.seen, coalesce(x.nostalgic, false), coalesce(x.tags, '{}')
  from jsonb_to_recordset(coalesce(p_data->'notes', '[]'::jsonb)) as x(
    item_id uuid, seen smallint, nostalgic boolean, tags text[]);
  get diagnostics n_note = row_count;

  return jsonb_build_object('locations', n_loc, 'items', n_item, 'barcodes', n_code, 'loans', n_loan, 'notes', n_note);
end $$;

revoke execute on function public.import_collection(uuid, jsonb) from public, anon;
grant execute on function public.import_collection(uuid, jsonb) to authenticated;

-- Done. You should see "Success. No rows returned".
