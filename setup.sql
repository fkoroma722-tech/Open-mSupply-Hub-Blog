-- Hub Updates blog: database setup
-- Run this once in Supabase: SQL Editor > New query > paste > Run.
-- Safe to run again; it skips anything that already exists.

-- 1. Staff who may post ------------------------------------------------------
create table if not exists public.editors (
  user_id      uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  is_admin     boolean not null default false,
  created_at   timestamptz not null default now()
);

-- 2. Blog posts ----------------------------------------------------------------
create table if not exists public.posts (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (char_length(title) between 1 and 140),
  body        text not null check (char_length(body) between 1 and 20000),
  category    text not null check (category in ('review','rollout','training','mentoring','baseline','support','news')),
  district    text not null default 'National',
  photo_path  text,
  author_id   uuid references auth.users(id) on delete set null,
  author_name text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz
);
create index if not exists posts_created_at_idx on public.posts (created_at desc);

-- 3. Helper checks (used by the access rules) --------------------------------
create or replace function public.is_editor() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.editors where user_id = auth.uid());
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.editors where user_id = auth.uid() and is_admin);
$$;

-- 4. Author, dates and name are set by the database, not the browser ---------
create or replace function public.posts_stamp() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    new.author_id   := auth.uid();
    new.author_name := (select display_name from public.editors where user_id = auth.uid());
    new.created_at  := now();
    new.updated_at  := null;
  else
    new.author_id   := old.author_id;
    new.author_name := old.author_name;
    new.created_at  := old.created_at;
    new.updated_at  := now();
  end if;
  return new;
end $$;

drop trigger if exists posts_stamp on public.posts;
create trigger posts_stamp before insert or update on public.posts
for each row execute function public.posts_stamp();

-- 5. Access rules --------------------------------------------------------------
alter table public.posts   enable row level security;
alter table public.editors enable row level security;

-- Anyone, signed in or not, can read posts.
drop policy if exists "Public can read posts" on public.posts;
create policy "Public can read posts" on public.posts
  for select to anon, authenticated using (true);

-- Only staff on the editors list can post.
drop policy if exists "Editors can post" on public.posts;
create policy "Editors can post" on public.posts
  for insert to authenticated with check (public.is_editor());

-- Staff can edit or delete their own posts; admins can edit or delete any.
drop policy if exists "Authors and admins can edit" on public.posts;
create policy "Authors and admins can edit" on public.posts
  for update to authenticated
  using (public.is_editor() and (author_id = auth.uid() or public.is_admin()))
  with check (public.is_editor() and (author_id = auth.uid() or public.is_admin()));

drop policy if exists "Authors and admins can delete" on public.posts;
create policy "Authors and admins can delete" on public.posts
  for delete to authenticated
  using (public.is_editor() and (author_id = auth.uid() or public.is_admin()));

-- Signed-in staff can see only their own editors row (the site uses it to show the Post button).
-- Adding or removing editors is done by you in the Supabase dashboard, never from the website.
drop policy if exists "Editors see own row" on public.editors;
create policy "Editors see own row" on public.editors
  for select to authenticated using (user_id = auth.uid());

-- 6. Photo storage ---------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('post-photos', 'post-photos', true, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "Editors upload photos" on storage.objects;
create policy "Editors upload photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'post-photos' and public.is_editor());

drop policy if exists "Owners and admins delete photos" on storage.objects;
create policy "Owners and admins delete photos" on storage.objects
  for delete to authenticated
  using (bucket_id = 'post-photos' and (owner_id = auth.uid()::text or public.is_admin()));

-- 7. Make yourself the first admin -----------------------------------------------
-- First create your login: Authentication > Users > Add user > Create new user
-- (tick "Auto Confirm User"). Then edit the email and name below and run just these lines:
--
-- insert into public.editors (user_id, display_name, is_admin)
-- select id, 'Pharm. Abass Koroma', true from auth.users where email = 'you@example.com';
--
-- To add another staff member, create their login the same way, then:
--
-- insert into public.editors (user_id, display_name)
-- select id, 'Their Name' from auth.users where email = 'their@email.com';
