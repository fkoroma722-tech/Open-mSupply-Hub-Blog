-- Open mSupply Hub blog: Supabase schema and access policies.
-- Run in Supabase Dashboard > SQL Editor > New query.
-- Safe to rerun after changes; policies, columns, and the bucket are updated.

create table if not exists public.editors (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  is_admin boolean not null default false,
  institution text not null default 'hub' check (institution in ('hub','dps','nmsa')),
  created_at timestamptz not null default now()
);

alter table public.editors add column if not exists institution text not null default 'hub';
alter table public.editors drop constraint if exists editors_institution_check;
alter table public.editors add constraint editors_institution_check
  check (institution in ('hub','dps','nmsa'));

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 140),
  body text not null check (char_length(body) between 1 and 20000),
  category text not null,
  district text not null default 'National',
  institution text not null default 'hub',
  photo_path text,
  gallery_paths text[] not null default '{}'::text[],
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
alter table public.posts add column if not exists institution text not null default 'hub';
alter table public.posts drop constraint if exists posts_institution_check;
alter table public.posts add constraint posts_institution_check
  check (institution in ('hub','dps','nmsa'));
alter table public.posts add column if not exists photo_path text;
alter table public.posts add column if not exists gallery_paths text[] not null default '{}'::text[];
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

alter table public.posts drop constraint if exists posts_category_check;

create table if not exists public.blog_settings (
  id integer primary key default 1 check (id = 1),
  site_name text not null default 'Open mSupply Hub',
  site_description text not null default 'Stories, insights, and field work from the Open mSupply Hub community.',
  homepage_eyebrow text not null default 'Open mSupply Journal',
  homepage_heading text not null default 'Better systems. Stronger supply chains.',
  homepage_intro text not null default 'Ideas and field stories from the people building more reliable, accessible health supply chains.',
  hero_stat_title text not null default 'One hub.',
  hero_stat_text text not null default 'Shared lessons for supply chain teams, partners, and communities.',
  footer_tagline text not null default 'Supply chain insight for stronger health systems',
  categories text[] not null default array['news','review','rollout','training','mentoring','baseline','support'],
  default_category text not null default 'news',
  default_district text not null default 'National',
  default_layout text not null default 'photo-top'
    check (default_layout in ('photo-top','photo-left','photo-right','text-only')),
  default_action text not null default 'draft'
    check (default_action in ('draft','publish')),
  contact_email text not null default 'elmishubopenmsupply@gmail.com',
  newsletter_url text not null default '',
  office_address text not null default 'Central Medical Stores, Off Jomo Kenyatta Road, New England Ville, Freetown.',
  contact_phone text not null default '+23276580455',
  dps_url text not null default '',
  nmsa_url text not null default 'https://nmsa.gov.sl/',
  about_url text not null default '#about',
  strategy_button_label text not null default 'Strategy 2030',
  strategy_title text not null default 'Strategy 2030',
  strategy_body text not null default '',
  impact_metrics jsonb not null default '[]'::jsonb
    check (jsonb_typeof(impact_metrics) = 'array'),
  district_rollout jsonb not null default '{
    "Kailahun": "ongoing",
    "Kenema": "pending",
    "Kono": "pending",
    "Bombali": "pending",
    "Koinadugu": "pending",
    "Tonkolili": "complete",
    "Falaba": "complete",
    "Bo": "ongoing",
    "Bonthe": "complete",
    "Moyamba": "ongoing",
    "Pujehun": "complete",
    "Western Area Rural": "complete",
    "Western Area Urban": "pending",
    "Kambia": "pending",
    "Karene": "pending",
    "Port Loko": "complete"
  }'::jsonb
    check (jsonb_typeof(district_rollout) = 'object'),
  reader_languages text[] not null default array['en','kri','fr','zh-CN','es'],
  social_links jsonb not null default '[]'::jsonb
    check (jsonb_typeof(social_links) = 'array'),
  theme text not null default 'terracotta'
    check (theme in ('terracotta','civic','clinical','emerald','nordic','forest','ocean','plum','sunset')),
  updated_at timestamptz not null default now(),
  check (cardinality(categories) between 1 and 20),
  check (default_category = any(categories))
);

alter table public.blog_settings add column if not exists office_address text not null default '';
alter table public.blog_settings add column if not exists contact_phone text not null default '';
alter table public.blog_settings add column if not exists dps_url text not null default '';
alter table public.blog_settings add column if not exists nmsa_url text not null default 'https://nmsa.gov.sl/';
alter table public.blog_settings alter column nmsa_url set default 'https://nmsa.gov.sl/';
update public.blog_settings set nmsa_url = 'https://nmsa.gov.sl/' where id = 1 and coalesce(trim(nmsa_url), '') = '';
alter table public.blog_settings add column if not exists about_url text not null default '#about';
alter table public.blog_settings add column if not exists strategy_button_label text not null default 'Strategy 2030';
alter table public.blog_settings add column if not exists strategy_title text not null default 'Strategy 2030';
alter table public.blog_settings add column if not exists strategy_body text not null default '';
alter table public.blog_settings add column if not exists impact_metrics jsonb not null default '[]'::jsonb;
alter table public.blog_settings add column if not exists reader_languages text[] not null default array['en','kri','fr','zh-CN','es'];
alter table public.blog_settings drop constraint if exists blog_settings_theme_check;
alter table public.blog_settings add constraint blog_settings_theme_check
  check (theme in ('terracotta','civic','clinical','emerald','nordic','forest','ocean','plum','sunset'));
alter table public.blog_settings alter column theme set default 'terracotta';
alter table public.blog_settings add column if not exists district_rollout jsonb not null default '{
    "Kailahun": "ongoing",
    "Kenema": "pending",
    "Kono": "pending",
    "Bombali": "pending",
    "Koinadugu": "pending",
    "Tonkolili": "complete",
    "Falaba": "complete",
    "Bo": "ongoing",
    "Bonthe": "complete",
    "Moyamba": "ongoing",
    "Pujehun": "complete",
    "Western Area Rural": "complete",
    "Western Area Urban": "pending",
    "Kambia": "pending",
    "Karene": "pending",
    "Port Loko": "complete"
  }'::jsonb;

insert into public.blog_settings (id) values (1)
on conflict (id) do nothing;

create table if not exists public.reader_feedback (
  id uuid primary key default gen_random_uuid(),
  name text,
  email text,
  message text not null check (char_length(trim(message)) between 3 and 3000),
  read_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.reader_feedback add column if not exists read_at timestamptz;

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

create or replace function public.is_institution_editor(p_institution text)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.editors
    where user_id = auth.uid() and institution = p_institution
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

create or replace function public.posts_institution_guard()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE'
      and new.institution is distinct from old.institution
      and not public.is_admin() then
    raise exception 'Only administrators can change a story institution'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists posts_stamp on public.posts;
create trigger posts_stamp
before insert or update on public.posts
for each row execute function public.posts_stamp();

drop trigger if exists posts_institution_guard on public.posts;
create trigger posts_institution_guard
before update on public.posts
for each row execute function public.posts_institution_guard();

alter table public.posts enable row level security;
alter table public.editors enable row level security;
alter table public.blog_settings enable row level security;
alter table public.reader_feedback enable row level security;

grant select, insert, update, delete on public.posts to anon, authenticated;
grant usage on schema public to anon, authenticated;
grant select on public.editors to authenticated;
grant select on public.blog_settings to anon, authenticated;
grant insert, update on public.blog_settings to authenticated;
revoke insert on public.reader_feedback from anon, authenticated;
grant insert (name, email, message) on public.reader_feedback to anon, authenticated;
grant select on public.reader_feedback to authenticated;
grant delete on public.reader_feedback to authenticated;
grant update (read_at) on public.reader_feedback to authenticated;

drop policy if exists "Public can read blog settings" on public.blog_settings;
create policy "Public can read blog settings" on public.blog_settings
  for select to anon, authenticated using (true);

drop policy if exists "Admins can insert blog settings" on public.blog_settings;
create policy "Admins can insert blog settings" on public.blog_settings
  for insert to authenticated with check (public.is_admin());

drop policy if exists "Admins can update blog settings" on public.blog_settings;
create policy "Admins can update blog settings" on public.blog_settings
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "Readers can submit feedback" on public.reader_feedback;
create policy "Readers can submit feedback" on public.reader_feedback
  for insert to anon, authenticated
  with check (
    char_length(trim(message)) between 3 and 3000
    and (email is null or char_length(email) <= 254)
    and (name is null or char_length(name) <= 100)
  );

drop policy if exists "Editors can read reader feedback" on public.reader_feedback;
create policy "Editors can read reader feedback" on public.reader_feedback
  for select to authenticated using (public.is_editor());

drop policy if exists "Editors can delete reader feedback" on public.reader_feedback;
create policy "Editors can delete reader feedback" on public.reader_feedback
  for delete to authenticated using (public.is_editor());

drop policy if exists "Editors can update reader feedback" on public.reader_feedback;
create policy "Editors can update reader feedback" on public.reader_feedback
  for update to authenticated
  using (public.is_editor())
  with check (public.is_editor());

drop policy if exists "Public can read posts" on public.posts;
drop policy if exists "Public can read published posts" on public.posts;
create policy "Public can read published posts" on public.posts
  for select to anon, authenticated using (
    published = true and (publish_at is null or publish_at <= now())
  );

drop policy if exists "Editors can read all posts" on public.posts;
drop policy if exists "Editors can read institution posts" on public.posts;
create policy "Editors can read institution posts" on public.posts
  for select to authenticated using (
    public.is_admin() or public.is_institution_editor(institution)
  );

drop policy if exists "Editors can post" on public.posts;
create policy "Editors can post" on public.posts
  for insert to authenticated with check (
    public.is_editor()
    and (public.is_admin() or public.is_institution_editor(institution))
  );

drop policy if exists "Authors and admins can edit" on public.posts;
create policy "Authors and admins can edit" on public.posts
  for update to authenticated
  using (
    public.is_editor()
    and (public.is_admin() or (author_id = auth.uid() and public.is_institution_editor(institution)))
  )
  with check (
    public.is_editor()
    and (public.is_admin() or (author_id = auth.uid() and public.is_institution_editor(institution)))
  );

drop policy if exists "Authors and admins can delete" on public.posts;
create policy "Authors and admins can delete" on public.posts
  for delete to authenticated
  using (
    public.is_editor()
    and (public.is_admin() or (author_id = auth.uid() and public.is_institution_editor(institution)))
  );

drop policy if exists "Editors see own row" on public.editors;
create policy "Editors see own row" on public.editors
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "Admins can view editorial staff" on public.editors;
create policy "Admins can view editorial staff" on public.editors
  for select to authenticated using (public.is_admin());

revoke all on function public.is_editor() from public;
revoke all on function public.is_admin() from public;
revoke all on function public.is_institution_editor(text) from public;
grant execute on function public.is_editor() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_institution_editor(text) to authenticated;

drop function if exists public.admin_list_editors();
create or replace function public.admin_list_editors()
returns table (
  user_id uuid,
  email text,
  display_name text,
  is_admin boolean,
  institution text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  return query
    select e.user_id, u.email::text, e.display_name, e.is_admin, e.institution, e.created_at
    from public.editors e
    join auth.users u on u.id = e.user_id
    order by e.created_at asc;
end;
$$;

drop function if exists public.admin_add_editor(text, text, boolean);
create or replace function public.admin_add_editor(
  p_email text,
  p_display_name text,
  p_is_admin boolean,
  p_institution text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  invited_user_id uuid;
begin
  if not public.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if nullif(trim(p_email), '') is null or nullif(trim(p_display_name), '') is null
      or char_length(trim(p_display_name)) > 100 then
    raise exception 'Enter a valid email address and a display name of 1-100 characters';
  end if;
  if p_institution is null or p_institution not in ('hub','dps','nmsa') then
    raise exception 'Choose Hub, DPS, or NMSA for the staff member';
  end if;
  select u.id into invited_user_id
  from auth.users u
  where lower(u.email) = lower(trim(p_email))
  limit 1;
  if invited_user_id is null then
    raise exception 'Invite this person in Supabase Authentication first, then add them here';
  end if;
  if not coalesce(p_is_admin, false)
      and exists (select 1 from public.editors e where e.user_id = invited_user_id and e.is_admin)
      and (select count(*) from public.editors e where e.is_admin) <= 1 then
    raise exception 'At least one administrator must remain';
  end if;
  insert into public.editors (user_id, display_name, is_admin, institution)
  values (invited_user_id, trim(p_display_name), coalesce(p_is_admin, false), p_institution)
  on conflict (user_id) do update
    set display_name = excluded.display_name,
        is_admin = excluded.is_admin,
        institution = excluded.institution;
end;
$$;

drop function if exists public.admin_update_editor(uuid, text, boolean);
create or replace function public.admin_update_editor(
  p_user_id uuid,
  p_display_name text,
  p_is_admin boolean,
  p_institution text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if nullif(trim(p_display_name), '') is null or char_length(trim(p_display_name)) > 100 then
    raise exception 'Display name must be between 1 and 100 characters';
  end if;
  if p_institution is null or p_institution not in ('hub','dps','nmsa') then
    raise exception 'Choose Hub, DPS, or NMSA for the staff member';
  end if;
  if not exists (select 1 from public.editors e where e.user_id = p_user_id) then
    raise exception 'Editorial account not found';
  end if;
  if not coalesce(p_is_admin, false)
      and exists (select 1 from public.editors e where e.user_id = p_user_id and e.is_admin)
      and (select count(*) from public.editors e where e.is_admin) <= 1 then
    raise exception 'At least one administrator must remain';
  end if;
  update public.editors e
  set display_name = trim(p_display_name),
      is_admin = coalesce(p_is_admin, false),
      institution = p_institution
  where e.user_id = p_user_id;
end;
$$;

create or replace function public.admin_remove_editor(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
  if not exists (select 1 from public.editors e where e.user_id = p_user_id) then
    raise exception 'Editorial account not found';
  end if;
  if exists (select 1 from public.editors e where e.user_id = p_user_id and e.is_admin)
      and (select count(*) from public.editors e where e.is_admin) <= 1 then
    raise exception 'The last administrator cannot be removed';
  end if;
  delete from public.editors e where e.user_id = p_user_id;
end;
$$;

revoke all on function public.admin_list_editors() from public, anon;
revoke all on function public.admin_add_editor(text, text, boolean, text) from public, anon;
revoke all on function public.admin_update_editor(uuid, text, boolean, text) from public, anon;
revoke all on function public.admin_remove_editor(uuid) from public, anon;
grant execute on function public.admin_list_editors() to authenticated;
grant execute on function public.admin_add_editor(text, text, boolean, text) to authenticated;
grant execute on function public.admin_update_editor(uuid, text, boolean, text) to authenticated;
grant execute on function public.admin_remove_editor(uuid) to authenticated;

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
  for select to anon, authenticated
  using (
    bucket_id = 'post-photos'
    and exists (
      select 1 from public.posts
      where (public.posts.photo_path = storage.objects.name or storage.objects.name = any(public.posts.gallery_paths))
        and public.posts.published = true
        and (public.posts.publish_at is null or public.posts.publish_at <= now())
    )
  );

create policy "Editors can view photos" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'post-photos'
    and (
      public.is_admin()
      or owner_id = auth.uid()::text
      or exists (
        select 1 from public.posts
        where (public.posts.photo_path = storage.objects.name or storage.objects.name = any(public.posts.gallery_paths))
          and public.is_institution_editor(public.posts.institution)
      )
    )
  );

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
  for select to anon, authenticated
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
  using (
    bucket_id = 'post-documents'
    and (
      public.is_admin()
      or owner_id = auth.uid()::text
      or exists (
        select 1 from public.posts
        where public.posts.document_path = storage.objects.name
          and public.is_institution_editor(public.posts.institution)
      )
    )
  );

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


create table if not exists public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_key text not null check (char_length(trim(post_key)) between 1 and 140),
  author_name text not null check (char_length(trim(author_name)) between 1 and 80),
  author_role text check (author_role is null or char_length(author_role) <= 100),
  body text not null check (char_length(trim(body)) between 2 and 2000),
  approved boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists post_comments_post_key_idx on public.post_comments (post_key, created_at asc);

alter table public.post_comments enable row level security;

grant select on public.post_comments to anon, authenticated;
grant insert (post_key, author_name, author_role, body) on public.post_comments to anon, authenticated;
grant delete on public.post_comments to authenticated;

drop policy if exists "Public can read approved comments" on public.post_comments;
create policy "Public can read approved comments" on public.post_comments
  for select to anon, authenticated using (approved = true);

drop policy if exists "Editors can read all comments" on public.post_comments;
create policy "Editors can read all comments" on public.post_comments
  for select to authenticated using (public.is_editor());

drop policy if exists "Readers can add comments" on public.post_comments;
create policy "Readers can add comments" on public.post_comments
  for insert to anon, authenticated
  with check (
    approved = true
    and char_length(trim(post_key)) between 1 and 140
    and char_length(trim(author_name)) between 1 and 80
    and char_length(trim(body)) between 2 and 2000
    and (author_role is null or char_length(author_role) <= 100)
  );

drop policy if exists "Editors can delete comments" on public.post_comments;
create policy "Editors can delete comments" on public.post_comments
  for delete to authenticated using (public.is_editor());

notify pgrst, 'reload schema';
