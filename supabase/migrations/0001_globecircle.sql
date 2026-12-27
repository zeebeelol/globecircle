-- Initial schema foundation. Review and test policies before public launch.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null check (char_length(username) between 3 and 24),
  display_name text not null check (char_length(display_name) between 1 and 50),
  country text,
  bio text check (char_length(coalesce(bio,'')) <= 300),
  languages text[] not null default '{}',
  created_at timestamptz not null default now()
);
create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name text not null,
  description text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.community_members (
  community_id uuid references public.communities(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (community_id,user_id)
);
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  community_id uuid references public.communities(id) on delete set null,
  country text,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  unique(sender_id,receiver_id),
  check(sender_id <> receiver_id)
);
alter table public.profiles enable row level security;
alter table public.communities enable row level security;
alter table public.community_members enable row level security;
alter table public.posts enable row level security;
alter table public.friend_requests enable row level security;
-- Conservative starter policies. Add reviewed, tested policies for all intended
-- feed visibility, membership, friend relationships, blocking and reporting
-- before enabling public use. No unrestricted direct-message table is created.
create policy "profiles read authenticated" on public.profiles for select to authenticated using (true);
create policy "profile owner insert" on public.profiles for insert to authenticated with check (auth.uid() = id);
create policy "profile owner update" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);
create policy "communities read" on public.communities for select to authenticated using (true);
create policy "members read" on public.community_members for select to authenticated using (true);
create policy "members join self" on public.community_members for insert to authenticated with check (auth.uid() = user_id);
create policy "posts read authenticated" on public.posts for select to authenticated using (true);
create policy "posts create self" on public.posts for insert to authenticated with check (auth.uid() = author_id);
create policy "requests read participant" on public.friend_requests for select to authenticated using (auth.uid() = sender_id or auth.uid() = receiver_id);
create policy "requests send self" on public.friend_requests for insert to authenticated with check (auth.uid() = sender_id);
create policy "requests update receiver" on public.friend_requests for update to authenticated using (auth.uid() = receiver_id) with check (auth.uid() = receiver_id);
insert into public.communities(slug,name,description) values
('language-exchange','Language Exchange','Practice languages and swap expressions.'),
('culture-traditions','Culture & Traditions','Share everyday life, celebrations, food and art.'),
('entrepreneurship','Entrepreneurship & Ideas','Discuss creative projects and early ideas.'),
('learning-together','Learning Together','Study groups and curious questions.'),
('travel-places','Travel & Places','Discover places through local perspectives.'),
('books-film-music','Books, Film & Music','Discuss stories and creative work.')
on conflict(slug) do nothing;
