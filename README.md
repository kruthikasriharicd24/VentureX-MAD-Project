# VentureX

**VentureX** is a Supabase-backed startup intelligence app. Entrepreneurs publish
and manage ideas, Reviewers submit structured feedback, and a transparent
on-device engine turns that feedback into a **Go**, **Tweak** or **Reconsider**
verdict. Supabase owns accounts, profiles, ideas, reviews, saves, images,
notifications, analytics and realtime updates.

Idea evaluations use VentureX's explainable local scoring engine. No
`service_role` key ships in the client. The Supabase URL and publishable/anon
key are injected with `--dart-define`. Without credentials the app shows a
professional **setup required** screen with retry — it never writes to a fake
local workspace. See `docs/SUPABASE_SETUP.md`.

This folder contains the **Flutter / Dart** rebuild. The original Kotlin/Compose
implementation is preserved at `C:\Users\Srihari\Documents\VentureX_Kotlin_Backup`
for reference.

---

## 1. Setup

### Requirements
- Flutter **3.50.x** (Dart **3.14.x**) at `C:\flutter`
- Android SDK Platform 35+ / Build Tools
- Java 17 (bundled with Flutter's Android tooling)
- An emulator or device with min SDK 24
- A Supabase project for live auth and data

### Build and run

Copy the committed template and paste the publishable key locally. The local file
is gitignored, so the key never reaches source control:

```powershell
Copy-Item dart_defines.example.json dart_defines.local.json
# Edit dart_defines.local.json: SUPABASE_URL + SUPABASE_ANON_KEY
flutter pub get
flutter run --dart-define-from-file=dart_defines.local.json
```

Equivalent environment-variable flow:

```powershell
$env:SUPABASE_URL = "https://YOUR_REF.supabase.co"
$env:SUPABASE_ANON_KEY = "YOUR_PUBLISHABLE_OR_ANON_KEY"
flutter run --dart-define=SUPABASE_URL=$env:SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$env:SUPABASE_ANON_KEY
```

Configuration is validated before Supabase is initialized: a missing URL/key, a
non-project URL, an invalid key, or a secret/`service_role` key produces an
actionable setup-required screen instead of a failed request. Use the
**publishable** (or legacy **anon**) key only — never a secret key.

Debug APK:

```powershell
flutter build apk --debug --dart-define-from-file=dart_defines.local.json
```

Web:

```powershell
flutter build web --dart-define-from-file=dart_defines.local.json
```

### First launch
A three-page onboarding story explains Discover → Evaluate → Decide and is shown
only once. Register an account with a name, email, password, confirmation, role
(Entrepreneur or Reviewer) and country/state/city. The role is immutable after
registration and is enforced by RLS as well as the UI.

The local SQLite file is kept only as a cache for the on-device evaluator and the
bundled synthetic benchmark. It is not an auth or data fallback. Apply the
Supabase migrations, the category seed and (optionally) the synthetic catalogue
using `docs/SUPABASE_SETUP.md`.

---

## 2. Features

| Area | What it does |
|---|---|
| Cloud auth | Supabase email registration (name, email, password, confirmation, role, location), login, logout, password recovery and persisted sessions. Missing or malformed configuration produces a labelled setup-required screen, never a fake login. |
| Roles | Entrepreneurs publish/manage their own ideas, run evaluations and see creator analytics. Reviewers submit structured feedback and get a dedicated reviewer workspace. Route guards plus database policies enforce both roles. |
| Discovery | Editorial home with featured, trending and recent idea rails, debounced search, category chips and sort, all read from Supabase. |
| Publishing | Three-step idea form with category, problem, solution, audience, features, market area (country/state/city) and optional Supabase Storage cover upload. |
| Structured feedback | Rating, title, review text, strengths, weaknesses and suggestion. One review per reviewer per idea; founders cannot review their own idea. Synthetic seed feedback is clearly labelled. |
| Realtime workspace | Supabase Realtime refreshes ideas, reviews, saves and notifications; RLS controls every row. |
| Geographic analysis | Normalized country/state/city areas with competition (published startups), demand proxy (review volume), average rating, sentiment, top category and side-by-side comparison. Missing evidence is shown as unavailable, never invented. |
| Company directory | FTS4-backed local search, category chips, sort by rating / sentiment / review count / name, paged SQL queries. |
| Watchlist | Bookmark companies from detail view; pinned list on Home; survives restart via typed `SettingsStore`. |
| Company detail | Rating and sentiment averages, positive/negative aspects, heatmap, all reviews, write/edit/delete. |
| Idea Evaluator | Weighted 0–100 Viability Score from Market Demand, Pain-Point Gap, Competition Saturation and Feasibility, visible formula, verdicts `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`, live what-if lab. |
| Explainability | Confidence interval from 1,000 deterministic resamples, stability, sensitivity factors, clustered negative themes, BM25/TF-IDF competitor evidence. |
| Recommendations | Data-driven suggestions, top 3 similar competitors and top 3 unmet pain points. |
| History | Saved evaluations, full detail view, swipe-to-delete with undo, side-by-side comparison with overlaid radar. |
| Share report | Styled PDF generated on-device and shared through the OS share sheet; original plain-text report is kept as fallback. |
| Design system | Material 3 tokens, light/dark themes, adaptive phone/tablet shell, custom Canvas gauge/radar/heatmap/sparkline, finite motion, 48dp targets and TalkBack labels, applied consistently from `design_references/Give Everyday Money a Modern Home with Free Wallet App UI Kits.jpg`. |

---

## 3. Explainable engine

1. **VADER-style lexicon sentiment** — negation, boosters, diminutives, punctuation, CAPS, emoji and sentence-level aggregation compressed to `[-1, 1]`.
2. **Eight-aspect extraction** — price, UX, support, reliability, delivery, trust, features and performance with stemmed lexicons and per-sentence aspect sentiment. The original six-aspect API remains available for compatibility.
3. **TF-IDF + BM25** — from-scratch cosine similarity over idea text, aspect phrases, negative reviews and company descriptions, plus ranked keywords explaining each match.
4. **Weighted viability** — `0.30 × Demand + 0.30 × PainGap + 0.20 × (100 − Saturation) + 0.20 × Feasibility`; verdict `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`.
5. **Uncertainty and clustering** — deterministic Monte Carlo confidence interval, stability rating, sensitivity analysis, k-means themes over negative sentences, and live budget/team/price/segment projections.
6. **Report** — deterministic plain text and a styled on-device PDF. No generated prose, no model inference and no network call.

---

## 4. Synthetic review contract

Every seeded company has **100–150 reviews**, written by dedicated synthetic
reviewer accounts and flagged `is_synthetic` so the UI can label them.

- Local SQLite: `lib/data/seed.dart` deterministically assigns a 100–150 review
  volume per company, generates unique reviewers, recomputes sentiment from the
  current lexicon, writes in batches, repairs older six-review installs and
  verifies every company through `SeedData.verify`.
- Supabase: `supabase/seed_synthetic_catalogue.sql` creates 25 synthetic
  founders, 25 published ideas with location evidence, 150 synthetic reviewers
  and 100–150 reviews per idea. It is idempotent and refuses to run without the
  category taxonomy.
- Verification: `supabase/verification/verify_synthetic_reviews.sql` raises an
  exception for any idea outside the contract, duplicate reviewer assignment,
  missing location evidence or wrong synthetic role/label.

Synthetic accounts use the reserved `.invalid` email TLD and have no password,
so they cannot sign in.

---

## 5. Architecture

```text
lib/
  main.dart                    bootstrap, providers, dynamic color, router
  core/
    designsystem/              tokens, shapes, motion, cards, charts, feedback, inputs
    di.dart mvi.dart           service locator + immutable UI state/effect primitives
    settings_store.dart        typed settings, watchlist, theme, onboarding, analytics stamp
    analytics_cache.dart       WorkManager category/sentiment cache
    secure_session.dart        AES-GCM session
    biometric_service.dart     optional local unlock
    pdf_report.dart            styled offline PDF generation and native share
    theme.dart validator.dart  warm editorial light/dark themes + form rules
    config.dart                dart-define Supabase configuration
    supabase_service.dart      client lifecycle, never ships service_role
    routes.dart typed_routes.dart
  data/
    models.dart                local entities and derived view models
    cloud_models.dart          Supabase-facing idea/review/notification models
    backend.dart               Supabase-only gateway, role checks, typed errors
    database.dart              SQLite v4 cache schema, FTS4, migrations
    seed.dart                  deterministic 100-150 synthetic reviews per company
    repository.dart            local cache/evaluator gateway, re-validates writes
  logic/
    area_analysis.dart         normalized geographic aggregation + comparison
    sentiment.dart aspects.dart tfidf.dart viability.dart viability_v2.dart
    clustering.dart trends.dart compare.dart report.dart types.dart
  state/
    app_state.dart             Supabase session/profile/role source of truth
    discovery_state.dart       ideas, reviews, saves, notifications, analytics
    directory_state.dart evaluation_state.dart review_state.dart
  ui/
    widgets/design.dart        compatibility façade over the design system
    widgets/idea_card.dart     editorial idea card and rails
    widgets/chart.dart         sentiment bar chart
    screens/                   splash, onboarding, auth, shell, discovery, dashboard,
                               startup_detail, publish_idea, startup_review,
                               reviewer_dashboard, area_analysis,
                               feedback_analytics, creator_dashboard, notifications,
                               companies, add_company, company_detail, review_editor,
                               evaluate, result, history, compare, profile
test/
  unit + widget tests          rules, algorithms, settings, PDF, design system,
                               onboarding, role/config behaviour and seed contract
```

Persistence: Supabase for accounts and authoritative data; one local SQLite file
(`venturex_flutter.db`) as an evaluator cache and synthetic benchmark; typed
`shared_preferences` settings (including the watchlist); Keystore-backed
encrypted session storage. See `docs/ARCHITECTURE.md` and
`docs/DEPENDENCIES.md`.

---

## 6. Validation

`Validator` is the single source of truth for form rules (email, password,
display name, role, location, rating, review text/title, company name, website,
description, budget, team size, problem statement). Forms show inline errors
after a field is touched; `AppRepository` re-validates every local write before
persisting. See `docs/VALIDATION.md`.

---

## 7. Quality gates

```powershell
dart format .
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
flutter build web --no-pub
```

The bundled deterministic benchmark (25 companies, synthetic review catalogue)
evaluates the sample idea at **63 / 100 — Tweak**; the scoring formulas are
unchanged. Exact run evidence is recorded in
`docs/progress/IMPLEMENTATION_LOG.md`.

---

## 8. Documentation

- `docs/SUPABASE_SETUP.md` — migrations, synthetic catalogue, auth and storage.
- `docs/DATABASE_SCHEMA.md` — authoritative tables, columns and policies.
- `docs/SECURITY.md` — secrets, roles, RLS and operational controls.
- `docs/TESTING.md` — automated and manual verification.
- `docs/DEPLOYMENT.md` — build and release checklist.
- `docs/SHOWCASE_GUIDE.md` — guided demo flow.
- `docs/progress/` — current status, implementation log, next steps, recovery prompt.
- `docs/UI_DESIGN.md`, `docs/NAVIGATION_MAP.md`, `docs/LITERATURE_REVIEW.md`,
  `docs/PRESENTATION_OUTLINE.md`, `docs/screenshots/README.md`.
