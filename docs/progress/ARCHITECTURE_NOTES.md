# Architecture Notes

## Stack
- Flutter/Dart, Provider, GoRouter, Material 3 design system.
- Supabase for auth, Postgres data, Storage, Realtime and notification triggers.
- Local SQLite (`venturex_flutter.db`) as an evaluator cache and synthetic
  benchmark only; `shared_preferences` for typed settings; secure session storage.
- No AI/LLM APIs. Scoring is deterministic and on-device.

## Backend boundary
- `lib/data/backend.dart` is Supabase-only. It requires a configured client and
  wraps failures in `BackendException`; there is no local fake success.
- Role checks (`_requireReviewer`, `_requireEntrepreneur`) mirror the database
  policies for friendlier errors, but RLS remains authoritative.
- `lib/state/app_state.dart` owns the Supabase session and profile; role getters
  drive route/UI gating.

## Roles
- Entrepreneur: publish/manage own ideas, evaluations, creator analytics.
- Reviewer: structured feedback, reviewer workspace.
- `0004_role_authorization.sql` provides helpers (`current_profile_role`,
  `is_entrepreneur`, `is_reviewer`), role-aware policies, a reviewer trigger and
  an immutable-role profile guard.

## Geographic analysis
- `lib/logic/area_analysis.dart` groups ideas by normalized
  country/state/city. Competition is published startup count; demand is review
  volume as a proxy; ratings/sentiment are weighted by review count.
- Missing evidence is represented as `null`/`Unavailable`, never zero.
- `lib/ui/screens/area_analysis.dart` exposes filters, distribution and
  two-area comparison at `/areas`.

## Synthetic review contract
- Local: `SeedData` deterministically assigns 100–150 reviews per company,
  unique reviewers per company, recomputes sentiment from the lexicon, inserts
  in chunks, repairs older installs, and verifies per company.
- Supabase: `seed_synthetic_catalogue.sql` creates 25 synthetic founders/ideas,
  150 synthetic reviewers and 100–150 reviews per idea; `is_synthetic` labels
  them and suppresses founder notifications.
- Verification SQL raises on volume, duplicate, role, label or location
  violations. Live execution is pending credentials.

## Local schema
- SQLite v4 adds `users.is_synthetic` and `reviews.is_synthetic`.
- Migration upgrades v1–v3 databases in place; FTS4 objects are retained with a
  LIKE fallback.

## Design system
- Tokens/components under `lib/core/designsystem/`, warm editorial light/dark
  themes, adaptive shell, finite motion, 48dp targets and semantic labels.
- Reference: `design_references/Give Everyday Money a Modern Home with Free Wallet App UI Kits.jpg`.

## Known limitations
- Live Supabase schema/auth/RLS/seed verification is blocked without project
  credentials.
- The synthetic catalogue is demo/staging data, not production content.
