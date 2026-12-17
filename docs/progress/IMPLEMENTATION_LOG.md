# Implementation Log

## 2026-12-15 — Session audit / recovery setup
- Inspected git status/branch/log, existing migrations and data flows.
- Confirmed the design reference and existing design system.
- Created the initial progress/recovery documents.

## 2026-12-15 — Phase 1 auth/profile foundation
- Registration: role, country, state, city, phone, confirm password.
- Supabase-only login/register/password reset; removed the demo login shortcut.
- Profile role/location display and edit; setup-required messaging.

## 2026-12-15 — Supabase-only gateway and RLS
- `lib/data/backend.dart`: removed local demo fallback; added role checks,
  connection-error wrapping and location-aware publishing.
- `lib/state/app_state.dart`: removed SQLite session restoration when Supabase is
  not ready; added role getters.
- Added `0003_profiles_roles_location.sql` and
  `0004_role_authorization.sql` (role helpers, policies, reviewer trigger, save
  notifications, guarded profile updates).

## 2026-12-16 — Role-aware UI and reviewer workspace
- Added `/reviewer` dashboard and navigation; reviewer menu hides founder tools.
- Route redirects guard founder-only routes for reviewers and reviewer routes for
  entrepreneurs; startup detail/review screens gate the review action.
- Publishing accepts/hydrates country, state and city; reviewer session sees a
  clear explanation instead of a publish form.

## 2026-12-16 — Geographic analysis
- Added `lib/logic/area_analysis.dart` and `lib/ui/screens/area_analysis.dart`.
- Added `/areas`, discovery entry point and shell title.
- Comparison shows "Unavailable" when evidence is missing.

## 2026-12-16 — Synthetic review contract
- `lib/data/seed.dart` rewritten:
  - deterministic 100–150 reviews per company (3,034 total; min 103, max 150);
  - 150 synthetic reviewer accounts with unique email per review author;
  - sentiment recomputed from the current lexicon;
  - chunked multi-row inserts, idempotent repair, legacy six-review cleanup;
  - `SeedData.verify` / `verifyPreview` per-company verification.
- SQLite schema v4 adds `users.is_synthetic` and `reviews.is_synthetic` with a
  migration; `docs/schema/venturex_v4.sql` exported.
- Review UIs label synthetic feedback locally and in Supabase-backed screens.
- Evaluation benchmark changed from 61 to 63 / Tweak because the review sample
  changed; scoring formulas and thresholds are unchanged.

## 2026-12-16 — Supabase catalogue SQL
- Added `0005_synthetic_data.sql`:
  - idea `country`/`state_region`/`city` columns (schema gap fix);
  - synthetic flags and indexes;
  - notification trigger skips synthetic reviews.
- Added `seed_synthetic_catalogue.sql` (25 founders, 25 ideas, 150 reviewers,
  100–150 reviews per idea, idempotent).
- Added `verification/verify_synthetic_reviews.sql` (raises on violations).

## 2026-12-16 — Tests and docs
- Updated `demo_evaluation_test`, `viability_v2_test`,
  `seed_sentiment_compat_test`, `widget_evaluator_test` and evaluator copy.
- Added `test/area_analysis_test.dart`.
- Rewrote README and the Supabase/schema/security/testing/deployment/showcase docs.
- Focused tests passed:
  `flutter test --no-pub test/demo_evaluation_test.dart test/seed_sentiment_compat_test.dart test/viability_v2_test.dart test/widget_evaluator_test.dart`
  → 11 passed.
- `flutter analyze --no-pub` passed before the seed rewrite; after the rewrite it
  reported 4 style issues that were fixed, then re-run.

## 2026-12-16 — Final quality gates
Executed from `C:\Users\Srihari\Documents\Default Project`:

| Command | Result |
|---|---|
| `dart format .` / targeted `dart format` | 8 files formatted (3 changed), 0 errors |
| `flutter analyze --no-pub` | **No issues found!** |
| `flutter test --no-pub` | **All tests passed! (113 tests)** |
| `flutter build apk --debug --no-pub` | **Built** `build\app\outputs\flutter-apk\app-debug.apk` (65.7 s) |
| `flutter build web --no-pub` | **Built** `build\web` (118.7 s); Wasm dry run succeeded |

Non-fatal advisories: the APK build warns that `share_plus` and
`workmanager_android` still apply the Kotlin Gradle Plugin; the web build
suggests an optional `--wasm` build. Neither affects the produced artifacts.

### Test failure fixed during the gate
`test/ui_interaction_regression_test.dart` still asserted the old
"Demo mode is on — the sample idea is loaded." copy. The screen now says
"Sample benchmark loaded — the bundled idea is prefilled."; the test was updated
to the current copy (behaviour unchanged).

### Documentation sync completed
- README, SUPABASE_SETUP, DATABASE_SCHEMA, SECURITY, TESTING, DEPLOYMENT,
  SHOWCASE_GUIDE, BACKUP_AND_RECOVERY, VALIDATION, ARCHITECTURE, NAVIGATION_MAP,
  TECH_STACK, DEPENDENCIES, UI_DESIGN, OFFLINE_PROOF, LITERATURE_REVIEW,
  PRESENTATION_OUTLINE and `docs/screenshots/README.md`.
- Added `docs/schema/venturex_v4.sql` and the full `docs/progress/` set.
- Corrected stale demo-credential guidance and "offline-only" claims; the
  screenshots README now marks the committed PNGs as pre-Supabase captures.

### Design consistency review
- Reviewer workspace, geographic analysis and startup detail use the shared
  `VxHero`/`VxTonalCard`/`VxMetricTile`/`VxSectionHeader`/`VxEmptyState`/
  `VxErrorState` components, token spacing and 48dp controls.
- Synthetic reviews are labelled on both local and cloud detail screens.
- Comparison renders **Unavailable** (never `0`) when evidence is missing.

### Seed SQL hardening
- `supabase/seed_synthetic_catalogue.sql` inserts the auth token columns Supabase
  requires, gives synthetic identities a null password, and **drops**
  `public.seed_synthetic_identity` at the end so no privileged RPC remains
  callable through PostgREST.

## 2026-12-16 — Supabase project connection configuration
- Inspected the existing single initialization path before editing:
  `lib/core/config.dart` (`String.fromEnvironment`) → `SupabaseService.initialize`
  (`Supabase.initialize`) → `main.dart`. No duplicate client or service was
  created; auth/profile/role/backend code is untouched.
- `VxConfig` now validates configuration with a pure, testable `issues()` API:
  - project URL must be `https://<ref>.supabase.co` (localhost HTTP allowed);
  - key must be `sb_publishable_...` or a legacy `eyJ...` anon JWT;
  - `sb_secret_...` and `service_role` JWTs are rejected before initialization;
  - `configErrorMessage` names the exact problem and the local defines file.
- `SupabaseService.initialize` now surfaces that exact validation message.
- Added `.gitignore` entries for `dart_defines.local.json` / `*.local.json`.
- Added committed `dart_defines.example.json` (no credentials) and a local,
  gitignored `dart_defines.local.json` containing only the project URL
  `https://jhrnlwxkpgbclnnwdobx.supabase.co` (key intentionally blank).
- Added `test/config_validation_test.dart` (8 tests).
- Docs updated: README, SUPABASE_SETUP, SECURITY, DEPLOYMENT.
- No migrations applied; no schema changed.
- Project endpoint reachability check (no key sent):
  `GET https://jhrnlwxkpgbclnnwdobx.supabase.co/auth/v1/health` returned
  **HTTP 401**, confirming the host is live and protected; no credential was
  transmitted.
- `SupabaseService.initialize` trims trailing slashes from the URL and the key
  before calling `Supabase.initialize`; validation remains the gate.
- Gates: `flutter analyze --no-pub` → **No issues found** (3.0 s);
  `flutter test --no-pub` → **121/121 passed** (113 existing + 8 config tests).
- Remaining blocker: the publishable key has not been supplied locally, so the
  app shows setup-required and no live Supabase request can succeed yet.

## 2026-12-16 — Presentation-day key handling
- Kept the existing URL `https://jhrnlwxkpgbclnnwdobx.supabase.co` in the
  gitignored `dart_defines.local.json`; only `SUPABASE_ANON_KEY` changes.
- Added `tool/set_supabase_key.ps1`: prompts with hidden input (key never echoed
  or logged), rejects `sb_secret_`/`service_role` values, preserves the URL, and
  rewrites only the gitignored file. Verified with a throwaway key, then cleared
  it back to empty.
- Confirmed `git check-ignore` reports `dart_defines.local.json` via
  `.gitignore:34 (*.local.json)` and `git ls-files` shows it is untracked.
- `flutter analyze --no-pub` → **No issues found** (5.3 s);
  `flutter test --no-pub` → **121/121 passed**.
- Started a Pixel_9 emulator (API 37) and launched
  `flutter run -d emulator-5554 --dart-define-from-file=dart_defines.local.json`
  to verify the launch path while the key is still blank.
- No migration applied; the ordered list is reported to the user instead.
