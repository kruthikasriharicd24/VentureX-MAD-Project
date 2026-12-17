-- Verification for the VentureX synthetic catalogue.
-- Run after supabase/seed_synthetic_catalogue.sql. It raises an exception if
-- any synthetic idea misses the 100-150 review contract or if role/label
-- invariants are broken. Safe to run repeatedly; it writes nothing.

do $$
declare
  v_ideas int;
  v_total int;
  v_min int;
  v_max int;
  v_bad_volume int;
  v_duplicates int;
  v_orphans int;
  v_wrong_owner_role int;
  v_wrong_reviewer_role int;
  v_missing_location int;
begin
  select count(*), coalesce(min(per_idea.review_count), 0),
         coalesce(max(per_idea.review_count), 0),
         coalesce(sum(per_idea.review_count), 0)
    into v_ideas, v_min, v_max, v_total
  from (
    select i.id, count(r.id) as review_count
    from public.startup_ideas i
    left join public.reviews r
      on r.idea_id = i.id and r.is_synthetic
    where i.is_synthetic
    group by i.id
  ) as per_idea;

  select count(*)
    into v_bad_volume
  from (
    select i.id
    from public.startup_ideas i
    left join public.reviews r
      on r.idea_id = i.id and r.is_synthetic
    where i.is_synthetic
    group by i.id
    having count(r.id) not between 100 and 150
  ) as bad;

  select count(*)
    into v_duplicates
  from (
    select idea_id, reviewer_id
    from public.reviews
    where is_synthetic
    group by idea_id, reviewer_id
    having count(*) > 1
  ) as duplicate_pairs;

  select count(*)
    into v_orphans
  from public.reviews r
  join public.profiles p on p.id = r.reviewer_id
  where r.is_synthetic and not p.is_synthetic;

  select count(*)
    into v_wrong_owner_role
  from public.startup_ideas i
  join public.profiles p on p.id = i.owner_id
  where i.is_synthetic and p.role <> 'entrepreneur';

  select count(*)
    into v_wrong_reviewer_role
  from public.reviews r
  join public.profiles p on p.id = r.reviewer_id
  where r.is_synthetic and p.role <> 'reviewer';

  select count(*)
    into v_missing_location
  from public.startup_ideas
  where is_synthetic
    and (trim(country) = '' or trim(state_region) = '' or trim(city) = '');

  if v_ideas = 0 then
    raise exception 'No synthetic ideas found. Run supabase/seed_synthetic_catalogue.sql first.';
  end if;
  if v_bad_volume > 0 then
    raise exception '% synthetic idea(s) outside the 100-150 review contract.', v_bad_volume;
  end if;
  if v_duplicates > 0 then
    raise exception '% duplicate synthetic reviewer assignment(s) found.', v_duplicates;
  end if;
  if v_orphans > 0 then
    raise exception '% synthetic review(s) are not authored by a synthetic reviewer profile.', v_orphans;
  end if;
  if v_wrong_owner_role > 0 then
    raise exception '% synthetic idea owner(s) do not have the Entrepreneur role.', v_wrong_owner_role;
  end if;
  if v_wrong_reviewer_role > 0 then
    raise exception '% synthetic reviewer profile(s) do not have the Reviewer role.', v_wrong_reviewer_role;
  end if;
  if v_missing_location > 0 then
    raise exception '% synthetic idea(s) are missing country/state/city evidence.', v_missing_location;
  end if;

  raise notice 'Synthetic catalogue verified: % ideas, % reviews, %-% per idea, no duplicates.',
    v_ideas, v_total, v_min, v_max;
end;
$$;
