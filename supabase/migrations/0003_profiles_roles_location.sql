-- Profile role + location fields for VentureX.
-- Safe, idempotent migration: keeps existing users, defaults role to entrepreneur.

alter table public.profiles
  add column if not exists role text not null default 'entrepreneur',
  add column if not exists country text not null default '',
  add column if not exists state_region text not null default '',
  add column if not exists city text not null default '',
  add column if not exists phone text not null default '';

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_role_check'
  ) then
    alter table public.profiles
      add constraint profiles_role_check check (role in ('entrepreneur', 'reviewer'));
  end if;
end $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name, role, country, state_region, city, phone)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'display_name'), ''), split_part(new.email, '@', 1)),
    case when lower(coalesce(new.raw_user_meta_data->>'role', 'entrepreneur')) in ('entrepreneur','reviewer')
      then lower(new.raw_user_meta_data->>'role') else 'entrepreneur' end,
    coalesce(new.raw_user_meta_data->>'country', ''),
    coalesce(new.raw_user_meta_data->>'state_region', ''),
    coalesce(new.raw_user_meta_data->>'city', ''),
    coalesce(new.raw_user_meta_data->>'phone', '')
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    role = coalesce(public.profiles.role, excluded.role),
    country = case when public.profiles.country = '' then excluded.country else public.profiles.country end,
    state_region = case when public.profiles.state_region = '' then excluded.state_region else public.profiles.state_region end,
    city = case when public.profiles.city = '' then excluded.city else public.profiles.city end,
    phone = case when public.profiles.phone = '' then excluded.phone else public.profiles.phone end;
  return new;
end;
$$;

-- Prevent self role escalation / protected field changes.
create or replace function public.guard_profile_update()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is distinct from old.id then
    raise exception 'Cannot update another profile';
  end if;
  if new.role is distinct from old.role then
    raise exception 'Role cannot be changed after registration';
  end if;
  if new.id is distinct from old.id then
    raise exception 'Profile id cannot be changed';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_guard_update on public.profiles;
create trigger profiles_guard_update
before update on public.profiles
for each row execute function public.guard_profile_update();

drop policy if exists "profiles self insert" on public.profiles;
create policy "profiles self insert" on public.profiles
  for insert with check (
    auth.uid() = id
    and role in ('entrepreneur', 'reviewer')
  );

drop policy if exists "profiles self update" on public.profiles;
create policy "profiles self update" on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id and role in ('entrepreneur','reviewer'));

create index if not exists profiles_role_idx on public.profiles(role);
create index if not exists profiles_location_idx on public.profiles(country, state_region, city);
