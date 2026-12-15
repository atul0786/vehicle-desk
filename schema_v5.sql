-- Vehicle Desk v5 Migration: Branch-specific office drop-off lists.
-- Run once after schema_v4.sql on an existing Supabase database.

alter table public.branches
  add column if not exists offices jsonb not null default '["GB OFFICE"]'::jsonb;

alter table public.entries
  drop constraint if exists entries_spec_check;

-- A DRS dropped at an office is considered fully delivered.
update public.entries
set dcn = cn,
    dart = art
where spec = 'GB OFFICE';

create or replace function public.manage_branch_office(
  p_action text,
  p_office_name text,
  p_new_name text default null,
  p_branch_id text default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_profile_branch text;
  v_branch text;
  v_office text := trim(coalesce(p_office_name, ''));
  v_new_name text := trim(coalesce(p_new_name, ''));
  v_action text := lower(trim(coalesce(p_action, '')));
  v_offices jsonb;
begin
  if auth.uid() is null then raise exception 'Not authenticated'; end if;

  select role, branch_id into v_role, v_profile_branch
  from public.profiles
  where id = auth.uid();
  if not found or v_role not in ('admin', 'entry') then
    raise exception 'Permission denied: admin or entry role required';
  end if;

  if v_role = 'entry' then
    v_branch := v_profile_branch;
  else
    v_branch := coalesce(nullif(trim(p_branch_id), ''), v_profile_branch);
  end if;

  select offices into v_offices
  from public.branches
  where id = v_branch
  for update;
  if not found then raise exception 'Branch not found'; end if;
  if jsonb_typeof(v_offices) is distinct from 'array' then
    raise exception 'Branch office list is invalid';
  end if;

  if v_action = 'add' then
    if v_office = '' then raise exception 'Office name is required'; end if;
    if upper(v_office) = 'ABSENT' then raise exception 'ABSENT is reserved'; end if;
    if exists (
      select 1 from jsonb_array_elements_text(v_offices) o(value)
      where lower(trim(o.value)) = lower(v_office)
    ) then raise exception 'Office already exists in this branch'; end if;
    update public.branches
    set offices = v_offices || jsonb_build_array(v_office)
    where id = v_branch;
  elsif v_action = 'rename' then
    if v_office = '' or v_new_name = '' then raise exception 'Old and new office names are required'; end if;
    if upper(v_new_name) = 'ABSENT' then raise exception 'ABSENT is reserved'; end if;
    if not exists (
      select 1 from jsonb_array_elements_text(v_offices) o(value)
      where o.value = v_office
    ) then raise exception 'Office not found in this branch'; end if;
    if exists (
      select 1 from jsonb_array_elements_text(v_offices) o(value)
      where o.value <> v_office and lower(trim(o.value)) = lower(v_new_name)
    ) then raise exception 'Office already exists in this branch'; end if;
    select jsonb_agg(
      case when o.value = v_office then to_jsonb(v_new_name) else to_jsonb(o.value) end
      order by o.ordinality
    ) into v_offices
    from jsonb_array_elements_text(v_offices) with ordinality as o(value, ordinality);
    update public.branches set offices = v_offices where id = v_branch;
  elsif v_action = 'delete' then
    if v_office = '' then raise exception 'Office name is required'; end if;
    if not exists (
      select 1 from jsonb_array_elements_text(v_offices) o(value)
      where o.value = v_office
    ) then raise exception 'Office not found in this branch'; end if;
    select coalesce(jsonb_agg(to_jsonb(o.value) order by o.ordinality), '[]'::jsonb)
    into v_offices
    from jsonb_array_elements_text(v_offices) with ordinality as o(value, ordinality)
    where o.value <> v_office;
    update public.branches set offices = v_offices where id = v_branch;
  else
    raise exception 'Unsupported office action';
  end if;
end $$;

revoke all on function public.manage_branch_office(text, text, text, text) from public, anon;
grant execute on function public.manage_branch_office(text, text, text, text) to authenticated;
