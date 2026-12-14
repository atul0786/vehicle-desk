-- Vehicle Desk v2 Migration: run ONCE in Supabase -> SQL Editor
-- Safe to run on top of an existing v1 database (profiles, settings, entries).

-- 1. Track last update timestamp on entries
alter table public.entries
  add column if not exists updated_at timestamptz;

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists entries_touch_updated_at on public.entries;
create trigger entries_touch_updated_at
  before update on public.entries
  for each row execute function public.touch_updated_at();

-- 2. Secure RPC: Entry user (or admin) can mark Vehicle OUT on today's active entries
create or replace function public.entry_mark_driver_out(
  p_driver text,
  p_out_time time
) returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_count int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;
  if p_out_time is null then
    raise exception 'OUT time is required';
  end if;

  update public.entries
  set out_time = p_out_time,
      updated_at = now()
  where driver = p_driver
    and entry_date = v_today
    and (created_at at time zone 'Asia/Kolkata')::date = v_today
    and spec <> 'ABSENT'
    and (created_by = v_uid or public.is_admin());

  get diagnostics v_count = row_count;
  if v_count = 0 then
    raise exception 'No active IN entry found for % today', p_driver;
  end if;
  return v_count;
end;
$$;

-- 3. Secure RPC: Entry user (or admin) can update today's own entry (OUT, DRS, Delivery, Remarks)
create or replace function public.entry_update_today(
  p_id uuid,
  p_trip text default null,
  p_in_time time default null,
  p_out_time time default null,
  p_drs text default null,
  p_ready_time time default null,
  p_close_time time default null,
  p_cn int default null,
  p_art int default null,
  p_dcn int default null,
  p_dart int default null,
  p_spec text default '',
  p_remarks text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date := (now() at time zone 'Asia/Kolkata')::date;
  v_row public.entries%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select * into v_row from public.entries where id = p_id;
  if not found then
    raise exception 'Entry not found';
  end if;

  if not public.is_admin() then
    if v_row.created_by <> v_uid then
      raise exception 'Permission denied: not your entry';
    end if;
    if v_row.entry_date <> v_today
       or (v_row.created_at at time zone 'Asia/Kolkata')::date <> v_today then
      raise exception 'Only today''s entries can be updated by entry users';
    end if;
  end if;

  update public.entries
  set trip       = coalesce(nullif(p_trip, ''), trip),
      in_time    = p_in_time,
      out_time   = p_out_time,
      drs        = nullif(trim(coalesce(p_drs, '')), ''),
      ready_time = p_ready_time,
      close_time = p_close_time,
      cn         = p_cn,
      art        = p_art,
      dcn        = p_dcn,
      dart       = p_dart,
      spec       = coalesce(p_spec, ''),
      remarks    = nullif(trim(coalesce(p_remarks, '')), ''),
      updated_at = now()
  where id = p_id;
end;
$$;

revoke all on function public.entry_mark_driver_out(text, time) from public, anon;
grant execute on function public.entry_mark_driver_out(text, time) to authenticated;

revoke all on function public.entry_update_today(uuid, text, time, time, text, time, time, int, int, int, int, text, text) from public, anon;
grant execute on function public.entry_update_today(uuid, text, time, time, text, time, time, int, int, int, int, text, text) to authenticated;
