-- Vehicle Desk v3 Migration: Allow entry users to VIEW reports across all dates of their OWN branch
-- (Edit/OUT remains strictly restricted to their own entries created today; other branches stay blocked)
-- Run ONCE in Supabase -> SQL Editor

drop policy if exists entries_read on public.entries;
create policy entries_read on public.entries for select to authenticated
  using (
    public.is_admin()
    or branch_id = public.my_branch()
  );

drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or public.is_admin()
    or branch_id = public.my_branch()
  );
