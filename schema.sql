-- Vehicle Desk: run once in Supabase -> SQL Editor
create table public.profiles(
  id uuid primary key references auth.users on delete cascade,
  email text, name text,
  role text not null default 'entry' check (role in ('admin','entry')));

create table public.settings(
  id int primary key default 1 check (id=1),
  shift numeric not null default 9, tgt numeric not null default 98,
  gb text not null default 'PENDING' check (gb in ('PENDING','EXCLUDE')),
  drivers jsonb not null default '[]', trips jsonb not null default '["Trip-1","Trip-2","Trip-3"]');
insert into public.settings(id,drivers) values (1,'["VIKRANT","KAILASH","PRASHANT","SATISH","ADITYA","AKBAR","VINOD","NARESH JI"]');

create table public.entries(
  id uuid primary key default gen_random_uuid(),
  entry_date date not null, trip text, driver text not null,
  in_time time, out_time time, drs text, ready_time time, close_time time,
  cn int check (cn>=0), art int check (art>=0), dcn int check (dcn>=0), dart int check (dart>=0),
  spec text not null default '' check (spec in ('','ABSENT','GB OFFICE')),
  remarks text,
  created_by uuid not null default auth.uid() references auth.users,
  created_at timestamptz not null default now(),
  constraint dcn_le_cn check (dcn is null or cn is null or dcn<=cn),
  constraint dart_le_art check (dart is null or art is null or dart<=art),
  constraint out_after_in check (in_time is null or out_time is null or out_time>=in_time));
create index on public.entries(entry_date);

create function public.is_admin() returns boolean language sql security definer stable set search_path=public as
$$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin') $$;

create function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as
$$ begin insert into public.profiles(id,email,name) values (new.id,new.email,coalesce(new.raw_user_meta_data->>'name',split_part(new.email,'@',1))); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.settings enable row level security;
alter table public.entries enable row level security;

create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy profiles_admin_write on public.profiles for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy settings_read on public.settings for select to authenticated using (true);
create policy settings_admin on public.settings for all to authenticated using (public.is_admin()) with check (public.is_admin());
-- entry users: can ADD rows, and see only their own rows of today (IST). Admin: everything.
create policy entries_insert on public.entries for insert to authenticated with check (created_by=auth.uid());
create policy entries_read on public.entries for select to authenticated using (
  public.is_admin() or (created_by=auth.uid() and (created_at at time zone 'Asia/Kolkata')::date=(now() at time zone 'Asia/Kolkata')::date));
create policy entries_admin_update on public.entries for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy entries_admin_delete on public.entries for delete to authenticated using (public.is_admin());

revoke all on all tables in schema public from anon;
grant select,insert,update,delete on all tables in schema public to authenticated;
-- AFTER creating your own login in Authentication -> Users, make yourself admin:
-- update public.profiles set role='admin' where email='YOUR-EMAIL';
