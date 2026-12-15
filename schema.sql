-- Vehicle Desk Full Schema v4 (Multi-Branch + Vehicle Logs/Readings + Branch-wide Entry Edit)
-- Run once on a FRESH Supabase project in SQL Editor.
-- (If upgrading an existing database, run schema_v4.sql instead.)

create table public.branches(
  id text primary key,
  name text not null,
  drivers jsonb not null default '[]'::jsonb,
  vehicles jsonb not null default '{}'::jsonb,
  trips jsonb not null default '["Trip-1","Trip-2","Trip-3"]'::jsonb,
  active boolean not null default true,
  created_at timestamptz not null default now());
insert into public.branches(id,name,drivers) values
  ('MAIN','Main Branch','["VIKRANT","KAILASH","PRASHANT","SATISH","ADITYA","AKBAR","VINOD","NARESH JI"]');

create table public.profiles(
  id uuid primary key references auth.users on delete cascade,
  email text, name text,
  role text not null default 'entry' check (role in ('admin','entry')),
  branch_id text not null default 'MAIN' references public.branches(id) on update cascade);

create table public.settings(
  id int primary key default 1 check (id=1),
  shift numeric not null default 9, tgt numeric not null default 98,
  gb text not null default 'PENDING' check (gb in ('PENDING','EXCLUDE')),
  drivers jsonb not null default '[]', trips jsonb not null default '["Trip-1","Trip-2","Trip-3"]');
insert into public.settings(id,drivers) values (1,'["VIKRANT","KAILASH","PRASHANT","SATISH","ADITYA","AKBAR","VINOD","NARESH JI"]');

create table public.vehicle_logs(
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
  constraint vl_reading_ge_in check (in_reading is null or out_reading is null or out_reading >= in_reading));
create index vehicle_logs_branch_date_idx on public.vehicle_logs(branch_id, log_date);

create table public.entries(
  id uuid primary key default gen_random_uuid(),
  branch_id text not null default 'MAIN' references public.branches(id) on update cascade,
  entry_date date not null, trip text, driver text not null,
  in_time time, out_time time, drs text, ready_time time, close_time time,
  cn int check (cn>=0), art int check (art>=0), dcn int check (dcn>=0), dart int check (dart>=0),
  spec text not null default '' check (spec in ('','ABSENT','GB OFFICE')),
  remarks text,
  created_by uuid not null default auth.uid() references auth.users,
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  constraint dcn_le_cn check (dcn is null or cn is null or dcn<=cn),
  constraint dart_le_art check (dart is null or art is null or dart<=art),
  constraint out_after_in check (in_time is null or out_time is null or out_time>=in_time));
create index on public.entries(entry_date);
create index entries_branch_date_idx on public.entries(branch_id, entry_date);

create function public.is_admin() returns boolean language sql security definer stable set search_path=public as
$$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin') $$;

create function public.my_branch() returns text language sql security definer stable set search_path=public as
$$ select coalesce(branch_id,'MAIN') from public.profiles where id=auth.uid() $$;

create function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare v_branch text := coalesce(nullif(upper(trim(new.raw_user_meta_data->>'branch_id')),''),'MAIN');
begin
  if not exists (select 1 from public.branches where id=v_branch) then v_branch:='MAIN'; end if;
  insert into public.profiles(id,email,name,branch_id)
  values (new.id,new.email,coalesce(new.raw_user_meta_data->>'name',split_part(new.email,'@',1)),v_branch);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create function public.touch_updated_at() returns trigger language plpgsql as
$$ begin new.updated_at := now(); return new; end $$;
create trigger entries_touch_updated_at before update on public.entries for each row execute function public.touch_updated_at();
create trigger vehicle_logs_touch_updated_at before update on public.vehicle_logs for each row execute function public.touch_updated_at();

alter table public.branches enable row level security;
alter table public.profiles enable row level security;
alter table public.settings enable row level security;
alter table public.vehicle_logs enable row level security;
alter table public.entries enable row level security;

create policy branches_read on public.branches for select to authenticated using (public.is_admin() or id=public.my_branch());
create policy branches_admin on public.branches for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin() or branch_id=public.my_branch());
create policy profiles_admin_write on public.profiles for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy settings_read on public.settings for select to authenticated using (true);
create policy settings_admin on public.settings for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy vl_read on public.vehicle_logs for select to authenticated using (public.is_admin() or branch_id=public.my_branch());
create policy vl_insert on public.vehicle_logs for insert to authenticated with check (public.is_admin() or branch_id=public.my_branch());
create policy vl_update on public.vehicle_logs for update to authenticated using (public.is_admin() or branch_id=public.my_branch()) with check (public.is_admin() or branch_id=public.my_branch());
create policy vl_admin_delete on public.vehicle_logs for delete to authenticated using (public.is_admin());

create policy entries_insert on public.entries for insert to authenticated with check (created_by=auth.uid() and (public.is_admin() or branch_id=public.my_branch()));
create policy entries_read on public.entries for select to authenticated using (public.is_admin() or branch_id=public.my_branch());
create policy entries_branch_update on public.entries for update to authenticated using (public.is_admin() or branch_id=public.my_branch()) with check (public.is_admin() or branch_id=public.my_branch());
create policy entries_admin_delete on public.entries for delete to authenticated using (public.is_admin());

revoke all on all tables in schema public from anon;
grant select,insert,update,delete on all tables in schema public to authenticated, service_role;

create or replace function public.admin_clear_entries(p_branch_id text default null, p_date date default null) returns int
language plpgsql security definer set search_path = public as $$
declare v_e int; v_l int;
begin
  if not public.is_admin() then raise exception 'Permission denied: admin only'; end if;
  delete from public.entries where (p_branch_id is null or branch_id=p_branch_id) and (p_date is null or entry_date=p_date);
  get diagnostics v_e = row_count;
  delete from public.vehicle_logs where (p_branch_id is null or branch_id=p_branch_id) and (p_date is null or log_date=p_date);
  get diagnostics v_l = row_count;
  return v_e + v_l;
end $$;

revoke all on function public.admin_clear_entries(text, date) from public, anon;
grant execute on function public.admin_clear_entries(text, date) to authenticated;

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

-- AFTER creating your own login in Authentication -> Users, make yourself admin:
-- update public.profiles set role='admin' where email='YOUR-EMAIL';
