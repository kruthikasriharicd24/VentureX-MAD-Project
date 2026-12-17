-- Role authorization for VentureX.
--
-- The UI hides actions that do not belong to a role, but hiding a button is not
-- authorization. These helpers and policies make the database the final
-- authority for Entrepreneur and Reviewer workflows.

create or replace function public.current_profile_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select lower(role) from public.profiles where id = auth.uid()),
    'entrepreneur'
  );
$$;

create or replace function public.is_entrepreneur()
returns boolean
language sql
stable
security definer
set search_path = public
as $$ select public.current_profile_role() = 'entrepreneur'; $$;

create or replace function public.is_reviewer()
returns boolean
language sql
stable
security definer
set search_path = public
as $$ select public.current_profile_role() = 'reviewer'; $$;

revoke all on function public.current_profile_role() from public;
revoke all on function public.is_entrepreneur() from public;
revoke all on function public.is_reviewer() from public;
grant execute on function public.current_profile_role() to authenticated;
grant execute on function public.is_entrepreneur() to authenticated;
grant execute on function public.is_reviewer() to authenticated;

-- The sign-up trigger performs an internal upsert. It must be allowed to run
-- without an auth.uid() while authenticated users are still prevented from
-- changing their own role.
create or replace function public.guard_profile_update()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and auth.uid() is distinct from old.id then
    raise exception 'Cannot update another profile';
  end if;
  if auth.uid() is not null and new.role is distinct from old.role then
    raise exception 'Role cannot be changed after registration';
  end if;
  if new.id is distinct from old.id then
    raise exception 'Profile id cannot be changed';
  end if;
  return new;
end;
$$;

-- Ideas are an Entrepreneur workflow. Reads remain available to both roles,
-- including a founder's own drafts.
drop policy if exists "ideas insert own" on public.startup_ideas;
create policy "ideas insert own" on public.startup_ideas for insert to authenticated
with check (owner_id = auth.uid() and public.is_entrepreneur());

drop policy if exists "ideas update own" on public.startup_ideas;
create policy "ideas update own" on public.startup_ideas for update to authenticated
using (owner_id = auth.uid() and public.is_entrepreneur())
with check (owner_id = auth.uid() and public.is_entrepreneur());

drop policy if exists "ideas delete own" on public.startup_ideas;
create policy "ideas delete own" on public.startup_ideas for delete to authenticated
using (owner_id = auth.uid() and public.is_entrepreneur());

-- Structured feedback is a Reviewer workflow.
drop policy if exists "reviews insert own" on public.reviews;
create policy "reviews insert own" on public.reviews for insert to authenticated
with check (reviewer_id = auth.uid() and public.is_reviewer());

drop policy if exists "reviews update own" on public.reviews;
create policy "reviews update own" on public.reviews for update to authenticated
using (reviewer_id = auth.uid() and public.is_reviewer())
with check (reviewer_id = auth.uid() and public.is_reviewer());

drop policy if exists "reviews delete own" on public.reviews;
create policy "reviews delete own" on public.reviews for delete to authenticated
using (reviewer_id = auth.uid() and public.is_reviewer());

-- Keep the rule true even if a future endpoint bypasses RLS through a
-- privileged connection. Seed/service operations have no auth.uid().
create or replace function public.enforce_reviewer_role()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_reviewer() then
    raise exception 'Only Reviewer accounts can submit reviews';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_enforce_reviewer_role on public.reviews;
create trigger trg_enforce_reviewer_role
before insert or update on public.reviews
for each row execute function public.enforce_reviewer_role();

-- Evaluator history belongs to the Entrepreneur workflow.
drop policy if exists "evaluations own" on public.idea_evaluations;
create policy "evaluations own" on public.idea_evaluations for all to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid() and public.is_entrepreneur());

-- A saved idea is a real event. The owner receives one notification, and a
-- founder saving their own idea does not notify themselves.
create or replace function public.notify_idea_owner_on_save()
returns trigger language plpgsql security definer set search_path = public as $$
declare owner uuid; idea_title text;
begin
  select owner_id, title into owner, idea_title
  from public.startup_ideas where id = new.idea_id;
  if owner is not null and owner <> new.user_id then
    insert into public.notifications (user_id, type, title, body, idea_id)
    values (
      owner,
      'save',
      'Someone saved ' || coalesce(idea_title, 'your idea'),
      'A community member added your idea to their watchlist.',
      new.idea_id
    );
  end if;
  return new;
end;
$$;

drop trigger if exists trg_notify_save on public.saved_ideas;
create trigger trg_notify_save after insert on public.saved_ideas
for each row execute function public.notify_idea_owner_on_save();

-- Indexes used by role-aware analytics.
create index if not exists reviews_reviewer_created_idx
  on public.reviews (reviewer_id, created_at desc);
create index if not exists ideas_owner_created_idx
  on public.startup_ideas (owner_id, created_at desc);
