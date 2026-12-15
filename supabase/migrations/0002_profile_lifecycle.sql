-- Profile lifecycle hardening for the auth flow.
--
-- `profiles` is created in 0001 and filled by the `handle_new_user` trigger on
-- `auth.users`. This migration adds the remaining guarantees the Flutter client
-- depends on:
--
--   * every account can insert its own row if the trigger was ever missing;
--   * `updated_at` moves forward automatically on every update;
--   * the email address stays in `auth.users` (private) instead of being copied
--     into a table that every signed-in founder can read.
--
-- Apply with the Supabase SQL Editor or `supabase db push`.

-- ---------- updated_at ----------
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at
before update on public.profiles
for each row execute function public.touch_updated_at();

-- ---------- own-row insert ----------
-- The security-definer trigger normally creates the row during sign-up. This
-- policy is a safe fallback for accounts created before the trigger existed.
drop policy if exists "profiles self insert" on public.profiles;
create policy "profiles self insert" on public.profiles for insert to authenticated
with check (auth.uid() = id);

-- ---------- backfill ----------
-- Accounts that signed up before the trigger was installed have no profile row.
insert into public.profiles (id, display_name)
select
  u.id,
  coalesce(
    nullif(trim(u.raw_user_meta_data->>'display_name'), ''),
    split_part(u.email, '@', 1)
  )
from auth.users u
on conflict (id) do nothing;
