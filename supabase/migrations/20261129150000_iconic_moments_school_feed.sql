-- Migration: 20261129150000_iconic_moments_school_feed.sql
-- Description: Multi-school shared iconic moments with school-wide RLS visibility, Realtime, and tamper-proof membership.

-- 1. Schools table for multi-school scoping
create table if not exists public.schools (
  id text primary key,
  name text not null,
  code text unique,
  location text,
  created_at timestamptz not null default now()
);

-- Seed schools if not existing
insert into public.schools (id, name, code, location)
values
  ('mdrs_dorigudda', 'Morarji Desai Residential School, Dorigudda', 'MDRS_DOR', 'Shahapur, Karnataka'),
  ('mdrs_shahapur', 'Morarji Desai Residential School, Shahapur Central', 'MDRS_SHA', 'Shahapur, Karnataka')
on conflict (id) do nothing;

-- 2. Link student profiles to schools
alter table public.profiles
  add column if not exists school_id text references public.schools(id) default 'mdrs_dorigudda';

update public.profiles
set school_id = 'mdrs_dorigudda'
where school_id is null;

create index if not exists profiles_school_id_idx on public.profiles (school_id);

-- 3. Secure server-side function to resolve caller's school
-- Verified from auth.uid() -> profiles.school_id or JWT metadata; cannot be spoofed by client headers.
create or replace function public.get_auth_user_school_id()
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_school_id text;
begin
  if auth.uid() is not null then
    select school_id into v_school_id
    from public.profiles
    where user_id = auth.uid()
    limit 1;

    if v_school_id is not null then
      return v_school_id;
    end if;

    v_school_id := coalesce(
      auth.jwt() -> 'app_metadata' ->> 'school_id',
      auth.jwt() -> 'user_metadata' ->> 'school_id'
    );
    if v_school_id is not null then
      return v_school_id;
    end if;
  end if;

  return 'mdrs_dorigudda';
end;
$$;

-- 4. Iconic Moments Table
create table if not exists public.iconic_moments (
  id uuid primary key default gen_random_uuid(),
  school_id text not null references public.schools(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  student_name text not null,
  student_avatar_url text,
  batch text not null default '2015',
  category text not null default 'Campus',
  badge_emoji text not null default '✨',
  title text not null,
  story text not null,
  image_url text,
  reactions jsonb not null default '{"👏": 0, "❤️": 0, "😂": 0, "🔥": 0, "🏆": 0}'::jsonb,
  is_published boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists iconic_moments_school_created_idx
  on public.iconic_moments (school_id, created_at desc);

create index if not exists iconic_moments_user_id_idx
  on public.iconic_moments (user_id);

create index if not exists iconic_moments_batch_idx
  on public.iconic_moments (batch);

-- 5. Trigger to guarantee tamper-proof school membership on write
create or replace function public.set_iconic_moment_membership()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_verified_school_id text;
begin
  v_verified_school_id := public.get_auth_user_school_id();
  new.school_id := v_verified_school_id;

  if auth.uid() is not null then
    if TG_OP = 'INSERT' then
      new.user_id := auth.uid();
    elsif TG_OP = 'UPDATE' then
      new.user_id := old.user_id; -- Prevent changing ownership
    end if;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists tr_set_iconic_moment_membership on public.iconic_moments;
create trigger tr_set_iconic_moment_membership
  before insert or update on public.iconic_moments
  for each row
  execute function public.set_iconic_moment_membership();

-- 6. Enable Row Level Security (RLS)
alter table public.iconic_moments enable row level security;

-- SELECT Policy: School-wide visibility (all students in the same school see all published moments)
-- Cross-school access is strictly prevented.
drop policy if exists "iconic_moments_select_school" on public.iconic_moments;
create policy "iconic_moments_select_school"
  on public.iconic_moments
  for select
  to anon, authenticated
  using (
    school_id = public.get_auth_user_school_id()
    and (is_published = true or (auth.uid() is not null and user_id = auth.uid()))
  );

-- INSERT Policy: School-verified insert
drop policy if exists "iconic_moments_insert_school" on public.iconic_moments;
create policy "iconic_moments_insert_school"
  on public.iconic_moments
  for insert
  to anon, authenticated
  with check (
    school_id = public.get_auth_user_school_id()
    and (auth.uid() is null or user_id = auth.uid())
  );

-- UPDATE Policy: Students can edit ONLY their own moments
drop policy if exists "iconic_moments_update_own" on public.iconic_moments;
create policy "iconic_moments_update_own"
  on public.iconic_moments
  for update
  to authenticated
  using (auth.uid() is not null and user_id = auth.uid())
  with check (auth.uid() is not null and user_id = auth.uid());

-- DELETE Policy: Students can delete ONLY their own moments
drop policy if exists "iconic_moments_delete_own" on public.iconic_moments;
create policy "iconic_moments_delete_own"
  on public.iconic_moments
  for delete
  to authenticated
  using (auth.uid() is not null and user_id = auth.uid());

-- 7. School-scoped RPC for reactions
create or replace function public.react_to_iconic_moment(
  p_moment_id uuid,
  p_emoji text
)
returns public.iconic_moments
language plpgsql
security definer
set search_path = public
as $$
declare
  v_moment public.iconic_moments;
  v_current_count int;
  v_user_school text;
begin
  v_user_school := public.get_auth_user_school_id();

  select * into v_moment
  from public.iconic_moments
  where id = p_moment_id and school_id = v_user_school;

  if not found then
    raise exception 'Moment not found or belongs to another school';
  end if;

  v_current_count := coalesce((v_moment.reactions ->> p_emoji)::int, 0);

  update public.iconic_moments
  set reactions = jsonb_set(
    reactions,
    array[p_emoji],
    to_jsonb(v_current_count + 1)
  ),
  updated_at = now()
  where id = p_moment_id
  returning * into v_moment;

  return v_moment;
end;
$$;

-- 8. Enable Realtime on iconic_moments
do $$
begin
  alter publication supabase_realtime add table public.iconic_moments;
exception
  when duplicate_object then null;
end $$;

alter table public.iconic_moments replica identity full;

-- 9. Storage Bucket for Iconic Moment Images with public read permissions
insert into storage.buckets (id, name, public)
values ('iconic-moments', 'iconic-moments', true)
on conflict (id) do update set public = excluded.public;

drop policy if exists "iconic_images_select_public" on storage.objects;
create policy "iconic_images_select_public"
  on storage.objects
  for select
  to anon, authenticated
  using (bucket_id = 'iconic-moments');

drop policy if exists "iconic_images_insert_auth" on storage.objects;
create policy "iconic_images_insert_auth"
  on storage.objects
  for insert
  to anon, authenticated
  with check (bucket_id = 'iconic-moments');

drop policy if exists "iconic_images_update_own" on storage.objects;
create policy "iconic_images_update_own"
  on storage.objects
  for update
  to authenticated
  using (bucket_id = 'iconic-moments' and auth.uid() = owner);

drop policy if exists "iconic_images_delete_own" on storage.objects;
create policy "iconic_images_delete_own"
  on storage.objects
  for delete
  to authenticated
  using (bucket_id = 'iconic-moments' and auth.uid() = owner);

notify pgrst, 'reload schema';
