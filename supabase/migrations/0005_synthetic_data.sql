-- Synthetic-data support for VentureX.
--
-- The Flutter client writes market location on published ideas and labels
-- seeded feedback, so the columns must exist before the catalogue seed runs.
-- This migration is schema-only: the data itself lives in
-- supabase/seed_synthetic_catalogue.sql and is verified by
-- supabase/verification/verify_synthetic_reviews.sql.

alter table public.startup_ideas
  add column if not exists country text not null default '',
  add column if not exists state_region text not null default '',
  add column if not exists city text not null default '',
  add column if not exists is_synthetic boolean not null default false;

create index if not exists idx_ideas_location
  on public.startup_ideas(country, state_region, city);
create index if not exists idx_ideas_synthetic
  on public.startup_ideas(is_synthetic) where is_synthetic;

alter table public.profiles
  add column if not exists is_synthetic boolean not null default false;
create index if not exists idx_profiles_synthetic
  on public.profiles(is_synthetic) where is_synthetic;

alter table public.reviews
  add column if not exists is_synthetic boolean not null default false;
create index if not exists idx_reviews_synthetic
  on public.reviews(idea_id) where is_synthetic;

-- Synthetic feedback must not flood a founder's notification feed. The real
-- notification contract is unchanged for genuine reviews.
create or replace function public.notify_idea_owner()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid; idea_title text;
begin
  if coalesce(new.is_synthetic, false) then
    return new;
  end if;
  select owner_id, title into owner, idea_title from public.startup_ideas where id = new.idea_id;
  if owner is not null and owner <> new.reviewer_id then
    insert into public.notifications (user_id, type, title, body, idea_id, review_id)
    values (owner, 'review', 'New feedback on ' || idea_title, new.title, new.idea_id, new.id);
  end if;
  return new;
end;
$$;
