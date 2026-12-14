-- VentureX cloud schema. Apply with the Supabase SQL Editor or Supabase CLI.
-- Every table is RLS-enabled; the service_role key is never shipped in Flutter.

create extension if not exists pgcrypto;

-- ---------- profiles ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 60),
  avatar_url text,
  bio text default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1)))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------- startup_categories ----------
create table if not exists public.startup_categories (
  slug text primary key,
  name text not null unique,
  description text not null default '',
  icon text not null default 'lightbulb',
  sort_order integer not null default 0
);

-- ---------- startup_ideas ----------
create table if not exists public.startup_ideas (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  category text not null references public.startup_categories(slug),
  title text not null check (char_length(title) between 2 and 100),
  tagline text not null default '',
  description text not null check (char_length(description) >= 20),
  problem text not null default '',
  solution text not null default '',
  target_audience text not null default '',
  features jsonb not null default '[]'::jsonb,
  image_url text,
  website text,
  revenue_model text not null default '',
  status text not null default 'published' check (status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  published_at timestamptz
);
create index if not exists idx_ideas_owner on public.startup_ideas(owner_id);
create index if not exists idx_ideas_category on public.startup_ideas(category);
create index if not exists idx_ideas_published on public.startup_ideas(published_at desc) where status = 'published';
create index if not exists idx_ideas_search on public.startup_ideas
  using gin (to_tsvector('english', title || ' ' || tagline || ' ' || description));

-- ---------- reviews ----------
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  idea_id uuid not null references public.startup_ideas(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  title text not null check (char_length(title) between 3 and 120),
  body text not null check (char_length(body) >= 20),
  strengths jsonb not null default '[]'::jsonb,
  weaknesses jsonb not null default '[]'::jsonb,
  suggestion text not null default '',
  sentiment_score double precision not null default 0,
  aspects jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint one_review_per_idea_per_user unique (idea_id, reviewer_id)
);
create index if not exists idx_reviews_idea on public.reviews(idea_id);
create index if not exists idx_reviews_reviewer on public.reviews(reviewer_id);

create or replace function public.prevent_self_review()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  select owner_id into owner from public.startup_ideas where id = new.idea_id;
  if owner = new.reviewer_id then
    raise exception 'You cannot review your own idea';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_self_review on public.reviews;
create trigger trg_prevent_self_review before insert or update on public.reviews
for each row execute function public.prevent_self_review();

-- ---------- review_ratings (helpful votes) ----------
create table if not exists public.review_ratings (
  review_id uuid not null references public.reviews(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (review_id, user_id)
);

-- ---------- saved_ideas ----------
create table if not exists public.saved_ideas (
  user_id uuid not null references public.profiles(id) on delete cascade,
  idea_id uuid not null references public.startup_ideas(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, idea_id)
);
create index if not exists idx_saved_idea on public.saved_ideas(idea_id);

-- ---------- notifications ----------
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null check (type in ('review','save','system')),
  title text not null,
  body text not null,
  idea_id uuid references public.startup_ideas(id) on delete cascade,
  review_id uuid references public.reviews(id) on delete cascade,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists idx_notifications_user on public.notifications(user_id, created_at desc);

create or replace function public.notify_idea_owner()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid; idea_title text;
begin
  select owner_id, title into owner, idea_title from public.startup_ideas where id = new.idea_id;
  if owner is not null and owner <> new.reviewer_id then
    insert into public.notifications (user_id, type, title, body, idea_id, review_id)
    values (owner, 'review', 'New feedback on ' || idea_title, new.title, new.idea_id, new.id);
  end if;
  return new;
end;
$$;

drop trigger if exists trg_notify_review on public.reviews;
create trigger trg_notify_review after insert on public.reviews
for each row execute function public.notify_idea_owner();

-- ---------- idea_evaluations (preserved evaluator history) ----------
create table if not exists public.idea_evaluations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  idea_name text not null,
  category text not null default '',
  inputs jsonb not null default '{}'::jsonb,
  scores jsonb not null default '{}'::jsonb,
  verdict text not null,
  viability_score integer not null check (viability_score between 0 and 100),
  confidence_low integer,
  confidence_high integer,
  stability text,
  sensitivity jsonb not null default '[]'::jsonb,
  themes jsonb not null default '[]'::jsonb,
  recommendations jsonb not null default '[]'::jsonb,
  competitors jsonb not null default '[]'::jsonb,
  pain_points jsonb not null default '[]'::jsonb,
  formula text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists idx_evaluations_user on public.idea_evaluations(user_id, created_at desc);

-- ---------- RLS ----------
alter table public.profiles enable row level security;
alter table public.startup_categories enable row level security;
alter table public.startup_ideas enable row level security;
alter table public.reviews enable row level security;
alter table public.review_ratings enable row level security;
alter table public.saved_ideas enable row level security;
alter table public.notifications enable row level security;
alter table public.idea_evaluations enable row level security;

drop policy if exists "profiles readable" on public.profiles;
create policy "profiles readable" on public.profiles for select to authenticated using (true);
drop policy if exists "profiles self update" on public.profiles;
create policy "profiles self update" on public.profiles for update to authenticated
using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "categories readable" on public.startup_categories;
create policy "categories readable" on public.startup_categories for select to authenticated using (true);

drop policy if exists "ideas readable" on public.startup_ideas;
create policy "ideas readable" on public.startup_ideas for select to authenticated
using (status = 'published' or owner_id = auth.uid());
drop policy if exists "ideas insert own" on public.startup_ideas;
create policy "ideas insert own" on public.startup_ideas for insert to authenticated
with check (owner_id = auth.uid());
drop policy if exists "ideas update own" on public.startup_ideas;
create policy "ideas update own" on public.startup_ideas for update to authenticated
using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "ideas delete own" on public.startup_ideas;
create policy "ideas delete own" on public.startup_ideas for delete to authenticated
using (owner_id = auth.uid());

drop policy if exists "reviews readable" on public.reviews;
create policy "reviews readable" on public.reviews for select to authenticated using (true);
drop policy if exists "reviews insert own" on public.reviews;
create policy "reviews insert own" on public.reviews for insert to authenticated
with check (reviewer_id = auth.uid());
drop policy if exists "reviews update own" on public.reviews;
create policy "reviews update own" on public.reviews for update to authenticated
using (reviewer_id = auth.uid()) with check (reviewer_id = auth.uid());
drop policy if exists "reviews delete own" on public.reviews;
create policy "reviews delete own" on public.reviews for delete to authenticated
using (reviewer_id = auth.uid());

drop policy if exists "ratings readable" on public.review_ratings;
create policy "ratings readable" on public.review_ratings for select to authenticated using (true);
drop policy if exists "ratings insert own" on public.review_ratings;
create policy "ratings insert own" on public.review_ratings for insert to authenticated
with check (user_id = auth.uid());
drop policy if exists "ratings delete own" on public.review_ratings;
create policy "ratings delete own" on public.review_ratings for delete to authenticated
using (user_id = auth.uid());

drop policy if exists "saved own" on public.saved_ideas;
create policy "saved own" on public.saved_ideas for all to authenticated
using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "notifications own" on public.notifications;
create policy "notifications own" on public.notifications for select to authenticated
using (user_id = auth.uid());
drop policy if exists "notifications read own" on public.notifications;
create policy "notifications read own" on public.notifications for update to authenticated
using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "evaluations own" on public.idea_evaluations;
create policy "evaluations own" on public.idea_evaluations for all to authenticated
using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------- storage ----------
insert into storage.buckets (id, name, public)
values ('idea-images', 'idea-images', true)
on conflict (id) do nothing;

drop policy if exists "idea images readable" on storage.objects;
create policy "idea images readable" on storage.objects for select to authenticated
using (bucket_id = 'idea-images');
drop policy if exists "idea images insert own" on storage.objects;
create policy "idea images insert own" on storage.objects for insert to authenticated
with check (bucket_id = 'idea-images' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "idea images delete own" on storage.objects;
create policy "idea images delete own" on storage.objects for delete to authenticated
using (bucket_id = 'idea-images' and (storage.foldername(name))[1] = auth.uid()::text);

-- ---------- realtime ----------
-- Realtime inherits RLS, so clients only receive rows their policies allow.
do $$
declare table_name text;
begin
  foreach table_name in array array[
    'startup_ideas', 'reviews', 'saved_ideas', 'notifications'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and tablename = table_name
    ) then
      execute format('alter publication supabase_realtime add table public.%I', table_name);
    end if;
  end loop;
end;
$$;
