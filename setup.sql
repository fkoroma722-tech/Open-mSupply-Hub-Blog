-- Open mSupply Hub blog: Supabase schema and access policies.
-- Run in Supabase Dashboard > SQL Editor > New query.
-- Safe to rerun after changes; policies, columns, and the bucket are updated.

create table if not exists public.editors (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  is_admin boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 140),
  body text not null check (char_length(body) between 1 and 20000),
  category text not null,
  district text not null default 'National',
  photo_path text,
  document_path text,
  document_name text,
  document_type text,
  published boolean not null default true,
  publish_at timestamptz,
  author_id uuid references auth.users(id) on delete set null,
  author_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

alter table public.posts add column if not exists published boolean not null default true;
alter table public.posts add column if not exists district text not null default 'National';
alter table public.posts add column if not exists photo_path text;
alter table public.posts add column if not exists document_path text;
alter table public.posts add column if not exists document_name text;
alter table public.posts add column if not exists document_type text;
alter table public.posts add column if not exists layout text not null default 'photo-top';
alter table public.posts add column if not exists publish_at timestamptz;
alter table public.posts add column if not exists author_id uuid references auth.users(id) on delete set null;
alter table public.posts add column if not exists author_name text;
alter table public.posts add column if not exists updated_at timestamptz;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'posts_layout_check' and conrelid = 'public.posts'::regclass
  ) then
    alter table public.posts add constraint posts_layout_check
      check (layout in ('photo-top','photo-left','photo-right','text-only'));
  end if;
end $$;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'posts_category_check' and conrelid = 'public.posts'::regclass
  ) then
    alter table public.posts add constraint posts_category_check
      check (category in ('review','rollout','training','mentoring','baseline','support','news'));
  end if;
end $$;

create index if not exists posts_created_at_idx on public.posts (created_at desc);

create or replace function public.is_editor()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.editors where user_id = auth.uid()
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.editors where user_id = auth.uid() and is_admin
  );
$$;

create or replace function public.posts_stamp()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.author_id := auth.uid();
    new.author_name := (
      select display_name from public.editors where user_id = auth.uid()
    );
    new.created_at := now();
    new.updated_at := null;
  else
    new.author_id := old.author_id;
    new.author_name := old.author_name;
    new.created_at := old.created_at;
    new.updated_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists posts_stamp on public.posts;
create trigger posts_stamp
before insert or update on public.posts
for each row execute function public.posts_stamp();

alter table public.posts enable row level security;
alter table public.editors enable row level security;

grant select, insert, update, delete on public.posts to anon, authenticated;
grant usage on schema public to anon, authenticated;
grant select on public.editors to authenticated;

drop policy if exists "Public can read posts" on public.posts;
drop policy if exists "Public can read published posts" on public.posts;
create policy "Public can read published posts" on public.posts
  for select to anon using (
    published = true and (publish_at is null or publish_at <= now())
  );

drop policy if exists "Editors can read all posts" on public.posts;
create policy "Editors can read all posts" on public.posts
  for select to authenticated using (public.is_editor());

drop policy if exists "Editors can post" on public.posts;
create policy "Editors can post" on public.posts
  for insert to authenticated with check (public.is_editor());

drop policy if exists "Authors and admins can edit" on public.posts;
create policy "Authors and admins can edit" on public.posts
  for update to authenticated
  using (public.is_editor() and (author_id = auth.uid() or public.is_admin()))
  with check (public.is_editor() and (author_id = auth.uid() or public.is_admin()));

drop policy if exists "Authors and admins can delete" on public.posts;
create policy "Authors and admins can delete" on public.posts
  for delete to authenticated
  using (public.is_editor() and (author_id = auth.uid() or public.is_admin()));

drop policy if exists "Editors see own row" on public.editors;
create policy "Editors see own row" on public.editors
  for select to authenticated using (user_id = auth.uid());

revoke all on function public.is_editor() from public;
revoke all on function public.is_admin() from public;
grant execute on function public.is_editor() to authenticated;
grant execute on function public.is_admin() to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('post-photos', 'post-photos', false, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'post-documents',
  'post-documents',
  false,
  26214400,
  array[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.ms-powerpoint',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'application/vnd.ms-excel',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'text/csv'
  ]
)
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

grant usage on schema storage to anon, authenticated;
grant select on table storage.objects to anon, authenticated;
grant insert, delete on table storage.objects to authenticated;

drop policy if exists "Editors upload photos" on storage.objects;
create policy "Editors upload photos" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'post-photos'
    and public.is_editor()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Readers can view published photos" on storage.objects;
drop policy if exists "Editors can view photos" on storage.objects;
create policy "Readers can view published photos" on storage.objects
  for select to anon
  using (
    bucket_id = 'post-photos'
    and exists (
      select 1 from public.posts
      where public.posts.photo_path = storage.objects.name
        and public.posts.published = true
        and (public.posts.publish_at is null or public.posts.publish_at <= now())
    )
  );

create policy "Editors can view photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'post-photos' and public.is_editor());

drop policy if exists "Owners and admins delete photos" on storage.objects;
create policy "Owners and admins delete photos" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'post-photos'
    and public.is_editor()
    and (owner_id = auth.uid()::text or public.is_admin())
  );

drop policy if exists "Editors upload documents" on storage.objects;
create policy "Editors upload documents" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'post-documents'
    and public.is_editor()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Readers can view published documents" on storage.objects;
drop policy if exists "Editors can view documents" on storage.objects;
create policy "Readers can view published documents" on storage.objects
  for select to anon
  using (
    bucket_id = 'post-documents'
    and exists (
      select 1 from public.posts
      where public.posts.document_path = storage.objects.name
        and public.posts.published = true
        and (public.posts.publish_at is null or public.posts.publish_at <= now())
    )
  );

create policy "Editors can view documents" on storage.objects
  for select to authenticated
  using (bucket_id = 'post-documents' and public.is_editor());

drop policy if exists "Owners and admins delete documents" on storage.objects;
create policy "Owners and admins delete documents" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'post-documents'
    and public.is_editor()
    and (owner_id = auth.uid()::text or public.is_admin())
  );

-- Bootstrap the first administrator only after inviting them under
-- Authentication > Users. Replace the email/name and run this separately:
--
-- insert into public.editors (user_id, display_name, is_admin)
-- select id, 'Your Name', true
-- from auth.users
-- where email = 'you@example.com'
-- on conflict (user_id) do update set
--   display_name = excluded.display_name,
--   is_admin = true;
--
-- To add another invited staff member, invite them in Authentication > Users,
-- then run separately (change the email/name):
--
-- insert into public.editors (user_id, display_name)
-- select id, 'Staff Name'
-- from auth.users
-- where email = 'staff@example.com'
-- on conflict (user_id) do update set display_name = excluded.display_name;
