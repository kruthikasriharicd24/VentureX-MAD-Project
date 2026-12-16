# Project Status

## Current checkpoint (2026-12-16)
- Branch `main`, HEAD `24f6055`. All session work is uncommitted; no destructive
  git commands were used.
- Supabase is the authoritative auth/data backend. Local SQLite remains only a
  cache for the explainable evaluator and the bundled synthetic benchmark.
- Role workflows, geographic analysis, the 100–150 review seed contract, the
  Supabase synthetic catalogue and the documentation set are implemented.
- Final quality gates pass locally: `dart format`, `flutter analyze --no-pub`
  (no issues), `flutter test --no-pub` (121/121), debug APK build and web build.
  Exact output is in `docs/progress/IMPLEMENTATION_LOG.md`.
- Supabase connection configuration is wired to project
  `https://jhrnlwxkpgbclnnwdobx.supabase.co` through the gitignored
  `dart_defines.local.json`. The publishable key is still blank locally, so the
  app correctly renders the setup-required state; no migration or schema change
  was applied.
- Live Supabase verification remains blocked until the publishable key is placed
  locally and the schema/seed SQL is applied.

## Completed in this session
1. Phase 1 auth/profile foundation (role, location, phone, confirm password,
   Supabase-only login/register/reset, profile role/location display/edit).
2. `lib/data/backend.dart` rewritten as a Supabase-only gateway with typed
   configuration/connection errors and `is_entrepreneur`/`is_reviewer` helpers.
3. `lib/state/discovery_state.dart` hardened: setup-required state, `myReviews`,
   location-aware publishing, no demo mode.
4. Role-aware UI and routing:
   - entrepreneurial publish/creator/feedback/evaluation routes;
   - reviewer workspace (`/reviewer`) with submitted feedback;
   - route redirects plus database policies for both roles;
   - startup detail/review screens gate the review action by role.
5. Geographic analysis:
   - `lib/logic/area_analysis.dart` normalizes country/state/city, aggregates
     competition, review volume, weighted rating/sentiment, top category and
     saved count, and compares two areas without inventing missing evidence;
   - `/areas` screen with filters, distribution list and two-area comparison;
   - discovery entry point added.
6. Synthetic review contract:
   - `lib/data/seed.dart` now generates 25 companies × deterministic 100–150
     reviews (3,034 reviews, min 103, max 150), unique reviewers per company,
     lexicon-computed sentiment, batch inserts, idempotent repair of older
     six-review installs, and per-company verification;
   - SQLite schema v4 (`is_synthetic` on users/reviews) with migration;
   - synthetic badges in local and cloud review UIs.
7. Supabase SQL:
   - `0005_synthetic_data.sql` adds idea location columns (previously written by
     the client but missing from the schema), synthetic flags/indexes and a
     notification trigger that skips synthetic feedback;
   - `seed_synthetic_catalogue.sql` creates 25 founders, 25 located ideas,
     150 reviewers and 100–150 reviews per idea, idempotently;
   - `verification/verify_synthetic_reviews.sql` raises on any contract breach.
8. Tests updated for the new seed (benchmark score is now 63 / Tweak; formulas
   unchanged) plus a new `test/area_analysis_test.dart`.
9. Documentation aligned: `README.md`, `docs/SUPABASE_SETUP.md`,
   `docs/DATABASE_SCHEMA.md`, `docs/SECURITY.md`, `docs/TESTING.md`,
   `docs/DEPLOYMENT.md`, `docs/SHOWCASE_GUIDE.md`, `docs/schema/venturex_v4.sql`.

## Known blockers
- No Supabase URL/publishable key was supplied, so live migrations, auth, RLS,
  Realtime, Storage and the SQL seed/verification could not be executed against a
  remote project.
- No physical Android device is attached; live device QA is unavailable.
- Email confirmation/reset and backup/PITR behaviour depend on project settings.

## Working tree notes
Modified Dart/docs plus untracked new migrations, seed/verification SQL, tests,
screens, logic, and `docs/progress/`. Nothing was deleted except the obsolete
demo-shortcut test replaced earlier in the session.
