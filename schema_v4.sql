-- Vehicle Desk v4 Migration:
-- 1. Separate Vehicle Attendance & Odometer Readings (vehicle_logs) from DRS (entries)
-- 2. Vehicle Number per Driver in branches.vehicles
-- 3. Allow entry users to add & update past-date DRS/logs within their OWN branch (Delete remains admin-only)
-- Run ONCE in Supabase -> SQL Editor

-- 1. Store Driver -> Vehicle No map per branch
alter table public.branches
  add column if not exists vehicles jsonb not null default '{}'::jsonb;

-- 2. Separate Vehicle IN/OUT + Reading + Attendance table (1 row per branch + date + driver)
create table if not exists public.vehicle_logs (
  id uuid primary key default gen_random_uuid(),
  branch_id text not null default 'MAIN' references public.branches(id) on update cascade,
  log_date date not null,
  driver text not null,
  vehicle_no text,
  in_time time,
  in_reading numeric check (in_reading >= 0),
  out_time time,
  out_reading numeric check (out_reading >= 0),
  absent boolean not null default false,
  remarks text,
  created_by uuid not null default auth.uid() references auth.users,
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  constraint vl_unique_driver_day unique (branch_id, log_date, driver),
  constraint vl_out_after_in check (in_time is null or out_time is null or out_time >= in_time),
  constraint vl_reading_ge_in check (in_reading is null or out_reading is null or out_reading >= in_reading)
);

create index if not exists vehicle_logs_branch_date_idx on public.vehicle_logs(branch_id, log_date);

drop trigger if exists vehicle_logs_touch_updated_at on public.vehicle_logs;
create trigger vehicle_logs_touch_updated_at
  before update on public.vehicle_logs
  for each row execute function public.touch_updated_at();

alter table public.vehicle_logs enable row level security;

drop policy if exists vl_read on public.vehicle_logs;
create policy vl_read on public.vehicle_logs for select to authenticated
  using (public.is_admin() or branch_id = public.my_branch());

drop policy if exists vl_insert on public.vehicle_logs;
create policy vl_insert on public.vehicle_logs for insert to authenticated
  with check (public.is_admin() or branch_id = public.my_branch());

drop policy if exists vl_update on public.vehicle_logs;
create policy vl_update on public.vehicle_logs for update to authenticated
  using (public.is_admin() or branch_id = public.my_branch())
  with check (public.is_admin() or branch_id = public.my_branch());

drop policy if exists vl_admin_delete on public.vehicle_logs;
create policy vl_admin_delete on public.vehicle_logs for delete to authenticated
  using (public.is_admin());

revoke all on public.vehicle_logs from anon;
grant select, insert, update, delete on public.vehicle_logs to authenticated, service_role;

-- 3. Backfill existing IN/OUT/ABSENT data from public.entries into public.vehicle_logs
insert into public.vehicle_logs (branch_id, log_date, driver, in_time, out_time, absent, created_by)
select
  branch_id,
  entry_date,
  driver,
  min(in_time) filter (where spec <> 'ABSENT'),
  case
    when min(in_time) filter (where spec <> 'ABSENT') is null
      or max(out_time) filter (where spec <> 'ABSENT') >= min(in_time) filter (where spec <> 'ABSENT')
    then max(out_time) filter (where spec <> 'ABSENT')
    else null
  end,
  bool_or(spec = 'ABSENT') and count(*) filter (where spec <> 'ABSENT') = 0,
  (array_agg(created_by))[1]
from public.entries
where in_time is not null or out_time is not null or spec = 'ABSENT'
group by branch_id, entry_date, driver
on conflict (branch_id, log_date, driver) do nothing;

-- 4. Allow entry users to update past/today DRS entries of their OWN branch (Delete remains admin-only)
drop policy if exists entries_branch_update on public.entries;
drop policy if exists entries_admin_update on public.entries;
create policy entries_branch_update on public.entries for update to authenticated
  using (public.is_admin() or branch_id = public.my_branch())
  with check (public.is_admin() or branch_id = public.my_branch());

-- 5. Update admin_clear_entries so Demo Cleanup wipes BOTH entries & vehicle_logs cleanly
create or replace function public.admin_clear_entries(
  p_branch_id text default null,
  p_date date default null
) returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_e int;
  v_l int;
begin
  if not public.is_admin() then
    raise exception 'Permission denied: admin only';
  end if;

  delete from public.entries
  where (p_branch_id is null or branch_id = p_branch_id)
    and (p_date is null or entry_date = p_date);
  get diagnostics v_e = row_count;

  delete from public.vehicle_logs
  where (p_branch_id is null or branch_id = p_branch_id)
    and (p_date is null or log_date = p_date);
  get diagnostics v_l = row_count;

  return v_e + v_l;
end;
$$;

-- Allow entry users to append drivers/vehicles and trips to their assigned branch only.
create or replace function public.entry_add_branch_driver(p_driver text, p_vehicle_no text) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_branch text;
  v_driver text := upper(trim(coalesce(p_driver, '')));
  v_vehicle text := upper(trim(coalesce(p_vehicle_no, '')));
  v_drivers jsonb;
begin
  if auth.uid() is null then raise exception 'Not authenticated'; end if;
  if v_driver = '' or v_vehicle = '' then raise exception 'Driver name and vehicle number are required'; end if;

  select branch_id into v_branch
  from public.profiles
  where id = auth.uid() and role = 'entry';
  if not found then raise exception 'Permission denied: entry users only'; end if;

  select drivers into v_drivers
  from public.branches
  where id = v_branch
  for update;
  if not found then raise exception 'Assigned branch not found'; end if;
  if exists (
    select 1 from jsonb_array_elements_text(coalesce(v_drivers, '[]'::jsonb)) d(value)
    where upper(trim(d.value)) = v_driver
  ) then raise exception 'Driver already exists in this branch'; end if;

  update public.branches
  set drivers = coalesce(v_drivers, '[]'::jsonb) || jsonb_build_array(v_driver),
      vehicles = coalesce(vehicles, '{}'::jsonb) || jsonb_build_object(v_driver, v_vehicle)
  where id = v_branch;
end $$;

create or replace function public.entry_add_branch_trip(p_trip text) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_branch text;
  v_trip text := trim(coalesce(p_trip, ''));
  v_trips jsonb;
begin
  if auth.uid() is null then raise exception 'Not authenticated'; end if;
  if v_trip = '' then raise exception 'Trip name is required'; end if;

  select branch_id into v_branch
  from public.profiles
  where id = auth.uid() and role = 'entry';
  if not found then raise exception 'Permission denied: entry users only'; end if;

  select trips into v_trips
  from public.branches
  where id = v_branch
  for update;
  if not found then raise exception 'Assigned branch not found'; end if;
  if exists (
    select 1 from jsonb_array_elements_text(coalesce(v_trips, '[]'::jsonb)) t(value)
    where lower(trim(t.value)) = lower(v_trip)
  ) then raise exception 'Trip already exists in this branch'; end if;

  update public.branches
  set trips = coalesce(v_trips, '[]'::jsonb) || jsonb_build_array(v_trip)
  where id = v_branch;
end $$;

revoke all on function public.entry_add_branch_driver(text, text) from public, anon;
grant execute on function public.entry_add_branch_driver(text, text) to authenticated;
revoke all on function public.entry_add_branch_trip(text) from public, anon;
grant execute on function public.entry_add_branch_trip(text) to authenticated;
