-- Vehicle Desk Full Schema (Multi-Branch + RLS + v2 RPCs)
-- Run once on a FRESH Supabase project in SQL Editor.
-- (If upgrading an existing v1 database, run schema_v2.sql instead.)

create table public.branches(
  id text primary key,
  name text not null,
  drivers jsonb not null default '[]'::jsonb,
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

alter table public.branches enable row level security;
alter table public.profiles enable row level security;
alter table public.settings enable row level security;
alter table public.entries enable row level security;

create policy branches_read on public.branches for select to authenticated using (public.is_admin() or id=public.my_branch());
create policy branches_admin on public.branches for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy profiles_admin_write on public.profiles for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy settings_read on public.settings for select to authenticated using (true);
create policy settings_admin on public.settings for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy entries_insert on public.entries for insert to authenticated with check (created_by=auth.uid() and (public.is_admin() or branch_id=public.my_branch()));
create policy entries_read on public.entries for select to authenticated using (
  public.is_admin() or (created_by=auth.uid() and branch_id=public.my_branch() and (created_at at time zone 'Asia/Kolkata')::date=(now() at time zone 'Asia/Kolkata')::date));
create policy entries_admin_update on public.entries for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy entries_admin_delete on public.entries for delete to authenticated using (public.is_admin());

revoke all on all tables in schema public from anon;
grant select,insert,update,delete on all tables in schema public to authenticated;

create or replace function public.entry_mark_driver_out(p_driver text, p_out_time time) returns int
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_today date := (now() at time zone 'Asia/Kolkata')::date; v_count int;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if p_out_time is null then raise exception 'OUT time is required'; end if;
  update public.entries set out_time=p_out_time, updated_at=now()
  where driver=p_driver and entry_date=v_today and (created_at at time zone 'Asia/Kolkata')::date=v_today
    and spec<>'ABSENT' and (public.is_admin() or (created_by=v_uid and branch_id=public.my_branch()));
  get diagnostics v_count = row_count;
  if v_count=0 then raise exception 'No active IN entry found for % today', p_driver; end if;
  return v_count;
end $$;

create or replace function public.entry_update_today(
  p_id uuid, p_trip text default null, p_in_time time default null, p_out_time time default null,
  p_drs text default null, p_ready_time time default null, p_close_time time default null,
  p_cn int default null, p_art int default null, p_dcn int default null, p_dart int default null,
  p_spec text default '', p_remarks text default null
) returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_today date := (now() at time zone 'Asia/Kolkata')::date; v_row public.entries%rowtype;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  select * into v_row from public.entries where id=p_id;
  if not found then raise exception 'Entry not found'; end if;
  if not public.is_admin() then
    if v_row.created_by<>v_uid or v_row.branch_id<>public.my_branch() then raise exception 'Permission denied: not your branch entry'; end if;
    if v_row.entry_date<>v_today or (v_row.created_at at time zone 'Asia/Kolkata')::date<>v_today then
      raise exception 'Only today''s entries can be updated by entry users';
    end if;
  end if;
  update public.entries
  set trip=coalesce(nullif(p_trip,''),trip), in_time=p_in_time, out_time=p_out_time,
      drs=nullif(trim(coalesce(p_drs,'')),''), ready_time=p_ready_time, close_time=p_close_time,
      cn=p_cn, art=p_art, dcn=p_dcn, dart=p_dart, spec=coalesce(p_spec,''),
      remarks=nullif(trim(coalesce(p_remarks,'')),''), updated_at=now()
  where id=p_id;
end $$;

create or replace function public.admin_clear_entries(p_branch_id text default null, p_date date default null) returns int
language plpgsql security definer set search_path = public as $$
declare v_count int;
begin
  if not public.is_admin() then raise exception 'Permission denied: admin only'; end if;
  delete from public.entries where (p_branch_id is null or branch_id=p_branch_id) and (p_date is null or entry_date=p_date);
  get diagnostics v_count = row_count;
  return v_count;
end $$;

revoke all on function public.entry_mark_driver_out(text, time) from public, anon;
grant execute on function public.entry_mark_driver_out(text, time) to authenticated;
revoke all on function public.entry_update_today(uuid, text, time, time, text, time, time, int, int, int, int, text, text) from public, anon;
grant execute on function public.entry_update_today(uuid, text, time, time, text, time, time, int, int, int, int, text, text) to authenticated;
revoke all on function public.admin_clear_entries(text, date) from public, anon;
grant execute on function public.admin_clear_entries(text, date) to authenticated;

-- AFTER creating your own login in Authentication -> Users, make yourself admin:
-- update public.profiles set role='admin' where email='YOUR-EMAIL';
