-- VentureX synthetic catalogue seed.
--
-- Run AFTER:
--   0001_initial.sql ... 0005_synthetic_data.sql
--   supabase/seed.sql (category taxonomy)
--
-- What it creates (all deterministic and idempotent):
--   * 25 synthetic founder profiles (Entrepreneur role)
--   * 25 synthetic published ideas with country / state / city evidence
--   * 150 synthetic reviewer profiles (Reviewer role, no password)
--   * 100-150 synthetic reviews per idea, each by a distinct reviewer
--
-- The generated accounts cannot sign in: encrypted_password is null and the
-- addresses use the reserved `.invalid` TLD. Run this against demo or staging
-- projects only; it is not a production data migration.

begin;

create or replace function public.seed_synthetic_identity(
  p_id uuid,
  p_email text,
  p_name text,
  p_role text,
  p_country text default '',
  p_state text default '',
  p_city text default ''
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from auth.users where id = p_id) then
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, confirmation_token, recovery_token,
      email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data
    ) values (
      '00000000-0000-0000-0000-000000000000',
      p_id,
      'authenticated',
      'authenticated',
      p_email,
      null,
      now(),
      '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('display_name', p_name, 'role', p_role)
    );
  end if;

  update public.profiles
     set display_name = p_name,
         role = p_role,
         is_synthetic = true,
         country = p_country,
         state_region = p_state,
         city = p_city
   where id = p_id;
end;
$$;

do $$
declare
  v_countries text[] := array[
    'India', 'India', 'India', 'United States', 'United States',
    'United States', 'United Kingdom', 'Germany', 'Singapore', 'Canada',
    'Australia'
  ];
  v_states text[] := array[
    'Karnataka', 'Maharashtra', 'Delhi', 'California', 'New York', 'Texas',
    'England', 'Berlin', 'Singapore', 'Ontario', 'New South Wales'
  ];
  v_cities text[] := array[
    'Bengaluru', 'Mumbai', 'New Delhi', 'San Francisco', 'New York',
    'Austin', 'London', 'Berlin', 'Singapore', 'Toronto', 'Sydney'
  ];
  v_titles text[] := array[
    'Coursera', 'Udemy', 'Duolingo', 'Khan Academy',
    'PayPal', 'Stripe', 'Mint', 'Chime',
    'Uber Eats', 'DoorDash', 'Zomato', 'Deliveroo',
    'Teladoc', 'MyFitnessPal', 'Practo',
    'Amazon', 'eBay', 'Etsy', 'Shopify',
    'Uber', 'Lyft', 'Bolt',
    'Slack', 'Notion', 'Zoom'
  ];
  v_categories text[] := array[
    'EdTech', 'EdTech', 'EdTech', 'EdTech',
    'FinTech', 'FinTech', 'FinTech', 'FinTech',
    'Food Delivery', 'Food Delivery', 'Food Delivery', 'Food Delivery',
    'HealthTech', 'HealthTech', 'HealthTech',
    'E-Commerce', 'E-Commerce', 'E-Commerce', 'E-Commerce',
    'Mobility', 'Mobility', 'Mobility',
    'SaaS', 'SaaS', 'SaaS'
  ];
  v_descriptions text[] := array[
    'Online learning platform partnering with universities for courses and professional certificates.',
    'Marketplace of instructor-led video courses covering technical and creative skills with lifetime access.',
    'Gamified language-learning app with short daily lessons and streak-based motivation.',
    'Non-profit providing free video lessons and practice exercises for school subjects.',
    'Global digital wallet and online payment processor for consumers and merchants.',
    'Developer-first payments infrastructure for internet businesses with extensive APIs.',
    'Personal finance app that aggregates accounts, tracks spending and builds budgets.',
    'Neobank offering fee-free checking, automatic savings and early paycheck access.',
    'On-demand food delivery marketplace connecting restaurants, couriers and customers.',
    'Local delivery platform for restaurant meals, groceries and convenience items.',
    'Restaurant discovery and food delivery service with ratings and dining offers.',
    'Premium restaurant delivery service operating in dense urban areas.',
    'Telehealth provider offering virtual doctor visits and chronic condition management.',
    'Calorie counting and nutrition tracking app with a large food database.',
    'Doctor discovery, appointment booking and teleconsultation platform for patients.',
    'Large online marketplace with fast shipping, subscription benefits and vast product choice.',
    'Auction and fixed-price marketplace for new, refurbished and second-hand goods.',
    'Marketplace focused on handmade, vintage and creative goods from independent sellers.',
    'Hosted storefront and commerce platform that lets merchants sell online and in person.',
    'Ride-hailing marketplace matching drivers and riders with real-time pricing.',
    'Ride-sharing service focused on friendly drivers and regional coverage.',
    'European mobility platform offering rides, scooters and car sharing.',
    'Team messaging workspace with channels, search and hundreds of integrations.',
    'Connected workspace combining docs, wikis, databases and project tracking.',
    'Video conferencing platform with meetings, webinars and cloud recording.'
  ];
  v_i int;
  v_location int;
  v_founder uuid;
  v_owner uuid;
begin
  for v_i in 1 .. 25 loop
    v_location := ((v_i - 1) % 11) + 1;
    v_founder := md5('venturex:synthetic:founder:' || v_i)::uuid;

    perform public.seed_synthetic_identity(
      v_founder,
      'synthetic.founder.' || lpad(v_i::text, 3, '0') || '@venturex.invalid',
      'Synthetic Founder ' || lpad(v_i::text, 3, '0'),
      'entrepreneur',
      v_countries[v_location],
      v_states[v_location],
      v_cities[v_location]
    );

    insert into public.startup_ideas (
      id, owner_id, category, title, tagline, description,
      problem, solution, target_audience, features, status,
      country, state_region, city, is_synthetic, created_at, updated_at,
      published_at
    ) values (
      md5('venturex:synthetic:idea:' || v_i)::uuid,
      v_founder,
      v_categories[v_i],
      v_titles[v_i],
      'Synthetic benchmark profile for ' || v_titles[v_i],
      v_descriptions[v_i],
      'Synthetic benchmark problem statement for ' || v_titles[v_i] || '.',
      'Synthetic benchmark solution statement for ' || v_titles[v_i] || '.',
      'Synthetic benchmark audience for ' || v_titles[v_i] || '.',
      '[]'::jsonb,
      'published',
      v_countries[v_location],
      v_states[v_location],
      v_cities[v_location],
      true,
      now() - make_interval(days => 40 - v_i),
      now() - make_interval(days => 40 - v_i),
      now() - make_interval(days => 40 - v_i)
    )
    on conflict (id) do update set
      country = excluded.country,
      state_region = excluded.state_region,
      city = excluded.city,
      is_synthetic = true;
  end loop;

  for v_i in 1 .. 150 loop
    perform public.seed_synthetic_identity(
      md5('venturex:synthetic:reviewer:' || v_i)::uuid,
      'synthetic.reviewer.' || lpad(v_i::text, 3, '0') || '@venturex.invalid',
      'Synthetic Reviewer ' || lpad(v_i::text, 3, '0'),
      'reviewer'
    );
  end loop;
end;
$$;

do $$
declare
  v_titles text[] := array[
    'Excellent value for the price',
    'Too expensive for students',
    'Smooth and reliable experience',
    'Support never replied',
    'Great support team',
    'App crashes constantly',
    'Fast delivery and clear tracking',
    'Delivery always late',
    'Trustworthy and transparent',
    'Data privacy concerns',
    'Intuitive design saves time',
    'Confusing interface',
    'Dependable during peak hours',
    'Unreliable service',
    'Helpful onboarding',
    'Rude staff and slow response',
    'Affordable and worth it',
    'Overpriced premium plan',
    'Secure and reliable payments',
    'Hidden charges at checkout',
    'Great user experience overall',
    'Slow and buggy',
    'Consistent quality',
    'Delivery tracking missing'
  ];
  v_bodies text[] := array[
    'The pricing is fair and the app is easy to use. I recommend it to students starting out.',
    'The pricing is expensive and the subscription fee is hard to justify. Cheaper alternatives exist.',
    'Works reliably every day and the interface is intuitive. Support answered my question quickly.',
    'Support was unhelpful and ignored my ticket for days. Very frustrating experience.',
    'The support team was friendly and responsive. They fixed my issue in one chat session.',
    'The app crashes on launch and the bugs make it unusable. Very disappointing and unreliable.',
    'Delivery arrived early and tracking was accurate. Packaging was clean and the order was correct.',
    'Delivery was late twice and the courier never arrived on time. Tracking was missing for hours.',
    'I trust this service. Payments are secure, refunds are transparent and there are no hidden charges.',
    'Privacy settings are unclear and my data felt exposed. I am concerned about security and hidden charges.',
    'The clean design and intuitive navigation make everyday tasks quick and pleasant.',
    'The interface is confusing and clunky. Search is slow and I could not find basic settings.',
    'The service stayed stable during peak hours. No downtime and the experience was smooth.',
    'Frequent downtime and outages make this unreliable. It failed during an important deadline.',
    'Helpful instructions and a friendly team made onboarding easy. I would recommend it to beginners.',
    'Staff were rude and response times were terrible. My complaint was ignored for a week.',
    'Affordable plans with generous free tier. The value for money is excellent for small teams.',
    'The premium plan is overpriced and the fee increases every year without clear value.',
    'Payments are fast, secure and reliable. The refund process was transparent and quick.',
    'Hidden charges appeared at checkout and billing was unclear. I regret using this service.',
    'Clean screens, useful search and a smooth experience. It works well on mobile and desktop.',
    'The app is slow and buggy with constant errors. Every update seems to break something else.',
    'Consistent quality, reliable service and fair pricing. It has become part of my daily routine.',
    'My order was delayed and there was no delivery tracking. Support could not explain where it was.'
  ];
  v_ratings int[] := array[
    5, 2, 5, 1, 5, 1, 5, 2, 5, 2, 5, 2, 5, 1, 5, 1, 5, 2, 5, 1, 5, 2, 5, 2
  ];
  v_aspects text[] := array[
    'price,ux', 'price', 'ux,reliability,support', 'support', 'support,ux',
    'ux,reliability', 'delivery,trust', 'delivery', 'trust,price',
    'trust,price', 'ux', 'ux,reliability', 'reliability,ux', 'reliability',
    'support,ux', 'support,trust', 'price', 'price,trust',
    'trust,reliability', 'price,trust', 'ux', 'ux,reliability',
    'reliability,price', 'delivery,support'
  ];
  v_sentiment double precision[] := array[
    0.6351489523872873, -0.3941185679308146, 0.5827829453479101,
    -0.8798266996519848, 0.39411856793081457, -0.945936183533936,
    0.525083943312195, 0.0, 0.8700616617426719, -0.525083943312195,
    0.8482836399575129, -0.7615941559557649, 0.0, -0.8232006455858832,
    0.8889014796847765, -0.9051482536448665, 0.8889014796847765,
    -0.7615941559557649, 0.8889014796847765, -0.7615941559557649,
    0.8232006455858832, -0.6351489523872873, 0.6351489523872873,
    -0.32151273753163434
  ];
  v_idea record;
  v_reviewer uuid;
  v_index int;
  v_count int;
  v_offset int;
  v_step int;
begin
  for v_idea in
    select id, row_number() over (order by title) as ordinal
    from public.startup_ideas
    where is_synthetic
    order by title
  loop
    v_count := 100 + (
      abs(hashtext(v_idea.id::text)::bigint) % 51
    )::int;
    v_offset := (
      abs(hashtext(v_idea.id::text || ':offset')::bigint) % 150
    )::int;

    for v_step in 0 .. v_count - 1 loop
      v_reviewer := md5(
        'venturex:synthetic:reviewer:'
        || ((v_offset + v_step) % 150 + 1)
      )::uuid;
      v_index := 1 + ((v_idea.ordinal::int * 11 + v_step * 7) % 24);

      insert into public.reviews (
        idea_id, reviewer_id, rating, title, body, strengths, weaknesses,
        suggestion, sentiment_score, aspects, is_synthetic, created_at,
        updated_at
      ) values (
        v_idea.id,
        v_reviewer,
        v_ratings[v_index],
        v_titles[v_index],
        v_bodies[v_index],
        '[]'::jsonb,
        '[]'::jsonb,
        '',
        v_sentiment[v_index],
        to_jsonb(string_to_array(v_aspects[v_index], ',')),
        true,
        now() - make_interval(hours => v_step * 4)
              - make_interval(days => v_idea.ordinal::int),
        now() - make_interval(hours => v_step * 4)
              - make_interval(days => v_idea.ordinal::int)
      )
      on conflict (idea_id, reviewer_id) do nothing;
    end loop;
  end loop;
end;
$$;

drop function if exists public.seed_synthetic_identity(uuid, text, text, text, text, text, text);

commit;
