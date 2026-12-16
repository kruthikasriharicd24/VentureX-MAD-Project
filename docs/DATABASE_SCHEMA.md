# Database Schema (VentureX)

## Source of truth
- `supabase/migrations/0001_initial.sql` — core tables, RLS, storage, realtime
- `supabase/migrations/0002_profile_lifecycle.sql` — profile timestamps/backfill
- `supabase/migrations/0003_profiles_roles_location.sql` — role + location
- `supabase/migrations/0004_role_authorization.sql` — role-aware policies/triggers
- `supabase/migrations/0005_synthetic_data.sql` — idea location, synthetic flags
- `supabase/seed.sql` — category taxonomy
- `supabase/seed_synthetic_catalogue.sql` — deterministic demo catalogue
- `supabase/verification/verify_synthetic_reviews.sql` — review-contract check

Local cache schema: `docs/schema/venturex_v4.sql` (SQLite; evaluator cache only).

## Tables

### profiles
- `id uuid pk -> auth.users.id`
- `display_name text` (2–60 chars)
- `avatar_url text?`, `bio text`
- `role text` (`entrepreneur` | `reviewer`), immutable after registration
- `country text`, `state_region text`, `city text`, `phone text`
- `is_synthetic boolean` — seeded demo identities that cannot sign in
- `created_at`, `updated_at`
- RLS: authenticated read; self insert/update; role/id escalation blocked by
  `guard_profile_update`; reviewer reviews enforced by trigger.

### startup_categories
- `slug pk`, `name`, `description`, `icon`, `sort_order`
- RLS: read by authenticated users. Seeded by `supabase/seed.sql`.

### startup_ideas
- `id uuid pk`, `owner_id -> profiles`
- `category -> startup_categories.slug`
- `title`, `tagline`, `description`, `problem`, `solution`, `target_audience`
- `features jsonb`, `image_url`, `website`, `revenue_model`
- `status` (`draft` | `published` | `archived`)
- `country`, `state_region`, `city` — market area written by the publish form
- `is_synthetic boolean`
- `created_at`, `updated_at`, `published_at`
- RLS: authenticated read of published ideas or own drafts; Entrepreneur-only
  insert/update/delete of own rows.

### reviews
- `id uuid pk`, `idea_id -> startup_ideas`, `reviewer_id -> profiles`
- `rating 1–5`, `title`, `body`
- `strengths jsonb`, `weaknesses jsonb`, `suggestion`, `aspects jsonb`
- `sentiment_score double precision`
- `is_synthetic boolean`
- `created_at`, `updated_at`
- Unique `(idea_id, reviewer_id)`; self-review trigger; Reviewer-role trigger.
- RLS: authenticated read; Reviewer-only insert/update/delete of own reviews.

### review_ratings, saved_ideas, notifications, idea_evaluations
- `review_ratings` — helpful votes, PK `(review_id, user_id)`.
- `saved_ideas` — PK `(user_id, idea_id)`; owner gets one save notification.
- `notifications` — `type` (`review` | `save` | `system`), `idea_id`, `review_id`,
  `is_read`, `created_at`; owner-scoped RLS. Synthetic reviews do not notify.
- `idea_evaluations` — Entrepreneur-owned evaluator history with scores,
  confidence, stability, sensitivity, themes and recommendations.

## Storage
- Bucket `idea-images`, public read for authenticated users; writes/deletes are
  owner-folder scoped by RLS.

## Synthetic review contract
- Every synthetic idea has 100–150 synthetic reviews.
- Each review is authored by a distinct synthetic reviewer profile.
- Local seed: deterministic per-company volume, batch insert, `is_synthetic = 1`,
  idempotent repair for older six-review installs, `SeedData.verify` per company.
- Supabase seed: deterministic 25 founders / 25 ideas / 150 reviewers,
  idempotent inserts, verification SQL raises on any violation.

## Notes
- No plaintext passwords are stored by the app; Supabase Auth manages credentials.
- The local SQLite file is a cache and synthetic benchmark, not an auth backend.
