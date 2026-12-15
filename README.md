# VentureX

**VentureX** is a cloud-connected Android app for discovering startup ideas, publishing your own, giving structured feedback and judging whether an idea is likely to work. Supabase owns accounts, ideas, reviews, saves, images, notifications and realtime updates; VentureX aggregates those reviews and uses transparent, on-device algorithms to recommend **Go**, **Tweak**, or **Reconsider**.

No AI/LLM APIs and no service-role key in the client. Supabase URL and publishable/anon key are injected with `--dart-define`. Without credentials the app opens a clearly labelled local demo workspace and never pretends writes reached the cloud. See `docs/SUPABASE_SETUP.md`.

This folder contains the **Flutter / Dart** rebuild. The original Kotlin/Compose implementation is preserved at `C:\Users\Srihari\Documents\VentureX_Kotlin_Backup` for reference.

---

## 1. Setup

### Requirements
- Flutter **3.50.1** (Dart **3.14.0**) at `C:\flutter`
- Android SDK Platform 35+ / Build Tools (Android Gradle Plugin handled by Flutter)
- Java 17 (bundled with Flutter's Android tooling)
- An emulator or device with min SDK 24

### Build and run

```bat
REM Windows - build, install and launch on a connected device
RUN_VENTUREX.bat
```

Or manually:

```bat
flutter pub get
flutter test
flutter analyze
flutter build apk --debug --dart-define=SUPABASE_URL=https://YOUR_REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
adb install -r build\app\outputs\flutter-apk\app-debug.apk
adb shell monkey -p com.venturex.app -c android.intent.category.LAUNCHER 1
```

`adb` lives at `C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe` on this machine.

### First launch
A three-page onboarding story explains Discover → Evaluate → Decide and is shown only once.

With Supabase credentials, register a cloud account in the app (or create one in Supabase **Authentication → Users**). `supabase/seed.sql` only adds the category taxonomy; it contains no password.

Without credentials, the app uses the labelled local demo workspace with **25 companies**, **7 categories** and **150 reviews**. Profile → **Run demo evaluation** still loads `StudyLoop`, runs the evaluator instantly and opens the result.

---

## 2. Features

| Area | What it does |
|---|---|
| Cloud auth | Supabase Email register (name, email, password, confirmation), login with password visibility, logout, password recovery and persisted sessions. Profile screen shows user id, email, account-created and profile-updated timestamps; full name is editable. Without credentials, the preserved local PBKDF2 + AES-GCM demo login remains available. |
| Onboarding | First-run story, animated finite splash, typed `go_router` routes, predictive-back `PopScope`, edge-to-edge UI. |
| Discovery | Editorial home with featured, trending and recent idea rails, debounced search, category chips and sort. Cloud-backed when configured; clearly labelled local demo otherwise. |
| Publishing | Three-step idea form with category, problem, solution, audience, features and optional Supabase Storage cover upload. |
| Structured feedback | Rating, title, review text, strengths, weaknesses and suggestion. One review per user per idea; founders cannot review their own idea. |
| Realtime workspace | Supabase Realtime refreshes ideas, reviews, saves and notifications; RLS controls every row. |
| Company directory | FTS4-backed search, category chips, sort by rating / sentiment / review count / name, paged SQL queries. |
| Watchlist | Bookmark companies from detail view; pinned list on Home; survives restart via typed `SettingsStore`. |
| Company detail | Rating and sentiment averages, positive/negative aspects, heatmap, all reviews, write/edit/delete. |
| Reviews | Add, edit and delete your own review (rating 1–5, title, text, aspect tags). Sentiment is recomputed on save. One review per user per company. |
| Add company | Create a company with name, category, description and optional website; duplicates are blocked. |
| Idea Evaluator | Weighted 0–100 Viability Score from Market Demand, Pain-Point Gap, Competition Saturation and Feasibility, visible formula, verdicts `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`, live what-if lab. |
| Explainability | Confidence interval from 1,000 deterministic resamples, stability, sensitivity factors, clustered negative themes, BM25/TF-IDF competitor evidence. |
| Recommendations | Data-driven suggestions, top 3 similar competitors and top 3 unmet pain points. |
| History | Saved evaluations, full detail view, swipe-to-delete with undo, side-by-side comparison with overlaid radar. |
| Share report | Styled PDF generated on-device and shared through the OS share sheet; original plain-text report is kept as fallback. |
| Profile / Demo Mode | One-tap demo evaluation, sample-idea form fill, theme/light/dark/system, Material You toggle, biometrics, logout. |
| Design system | Material 3 tokens, light/dark themes, adaptive phone/tablet shell, custom Canvas gauge/radar/heatmap/sparkline, finite motion, 48dp targets and TalkBack labels. |

---

## 3. Explainable engine (no AI)

1. **VADER-style lexicon sentiment** — negation, boosters, diminutives, punctuation, CAPS, emoji and sentence-level aggregation compressed to `[-1, 1]`.
2. **Eight-aspect extraction** — price, UX, support, reliability, delivery, trust, features and performance with stemmed lexicons and per-sentence aspect sentiment. The original six-aspect API remains available for compatibility.
3. **TF-IDF + BM25** — from-scratch cosine similarity over idea text, aspect phrases, negative reviews and company descriptions, plus ranked keywords explaining each match.
4. **Weighted viability** — `0.30·Demand + 0.30·PainGap + 0.20·(100−Saturation) + 0.20·Feasibility`; verdict `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`.
5. **Uncertainty and clustering** — deterministic Monte Carlo confidence interval, stability rating, sensitivity analysis, k-means themes over negative sentences, and live budget/team/price/segment projections.
6. **Report** — deterministic plain text and a styled on-device PDF. No generated prose, no model inference and no network call.

---

## 4. Architecture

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
    backend.dart               cloud-first gateway with labelled demo fallback
    database.dart              SQLite v3 cache/demo schema, FTS4, migrations
    seed.dart                  25 companies / 150 reviews / 6 users (demo only)
    repository.dart            local write gateway, re-validates every write
  logic/
    sentiment.dart aspects.dart tfidf.dart viability.dart viability_v2.dart
    clustering.dart trends.dart compare.dart report.dart types.dart
  state/
    app_state.dart             cloud/local session and preserved evaluator writes
    discovery_state.dart       ideas, reviews, saves, notifications, realtime
    directory_state.dart evaluation_state.dart review_state.dart
  ui/
    widgets/design.dart        compatibility façade over the design system
    widgets/idea_card.dart     editorial idea card and rails
    widgets/chart.dart         sentiment bar chart
    screens/                   splash, onboarding, auth, shell, discovery, dashboard,
                               startup_detail, publish_idea, startup_review,
                               feedback_analytics, creator_dashboard, notifications,
                               companies, add_company, company_detail, review_editor,
                               evaluate, result, history, compare, profile
test/
  unit + widget tests          97 tests covering rules, algorithms, settings, PDF,
                               design system, onboarding and form UX
```

Persistence: one local SQLite file (`venturex.db`), typed `shared_preferences` settings (including the watchlist), and Keystore-backed encrypted session storage. See `docs/ARCHITECTURE.md` and `docs/DEPENDENCIES.md`.

---

## 5. Validation

`Validator` is the single source of truth for all form rules (email, password, display name, rating, review text/title, company name, website, description, budget, team size, problem statement). Forms show inline errors after a field is touched; `AppRepository` re-validates every write before persisting. See `docs/VALIDATION.md` for the end-to-end demo and rubric walkthrough.

---

## 6. Tests

```bat
flutter test
flutter analyze
flutter build apk --debug
cd android
gradlew assembleDebug
```

97 tests pass, `flutter analyze` is clean, and both debug build paths succeed. The exact `StudyLoop` demo contract remains `61 / 100` and `Tweak`.

---

## 7. Offline guarantee

- No networking package in `pubspec.yaml`; no `INTERNET` permission in source or in the built APK.
- No API keys, `.env`, LLM calls, analytics or crash reporting.
- The transitive `ACCESS_NETWORK_STATE` permission is contributed by WorkManager and is not used to fetch data; no code opens a socket or URL connection.
- All scoring, PDF generation and sharing preparation happen on the device. Evidence commands are in `docs/OFFLINE_PROOF.md`.

More docs: `UPGRADE_PLAN.md`, `docs/UI_DESIGN.md`, `docs/NAVIGATION_MAP.md`, `docs/LITERATURE_REVIEW.md`, `docs/PRESENTATION_OUTLINE.md`, `docs/screenshots/README.md`.
