# VentureX — Upgrade Plan

## 0. Audit of the current app

**Current reality:** this folder contains a **Flutter / Dart** application, not a Kotlin/Compose application.

| Area | Current state | Gap for a final-year showcase |
|---|---|---|
| State | `provider` + `ChangeNotifier` | No explicit immutable `UiState` / `UiEvent` / one-off effects |
| Navigation | `go_router` string paths | Not using typed route objects; no predictive-back handling or edge-to-edge |
| Persistence | Single `sqflite` DB, version 1 | No schema export, migrations, FTS, transactions, helpful votes, trend cache |
| Search | In-memory filtering | No FTS ranking |
| Paging | All rows loaded at once | No paged/lazy lists |
| Background work | None | No cached analytics / “last updated” |
| Security | SHA-256 + static-ish salt | No PBKDF2, Keystore session, biometric option |
| Settings | Raw `SharedPreferences` calls | No typed store for theme / dynamic color / onboarding |
| Theming | Single light `ThemeData` | No polished dark theme, dynamic color toggle, real design system |
| Charts | Basic custom canvas | No radar, heatmap, sparklines, animated gauge |
| Analytics | Lexicon sentiment, TF-IDF, weighted score | No VADER-style emphasis, BM25, clustering, Monte Carlo, sensitivity, what-if |
| Tests | 42 unit tests | No UI tests; <50 tests target |
| Export | Plain-text share | No PDF report |

The existing app **builds**, **passes 42 tests**, and its on-device demo result is verified as `StudyLoop → 61/100 → TWEAK`. All of that must keep working.

---

## 1. Non-negotiable constraints

- Package/application id stays `com.venturex.app`; label stays `VentureX`; minSdk stays 24.
- **100% offline**: no `INTERNET` permission, no network packages, no API keys, no `.env`, no cloud/AI/LLM calls.
- Existing features, validation messages, navigation routes, tests and docs must not be removed or broken.
- All “intelligence” remains classical, deterministic and explainable on-device.

---

## 2. Important deviations from the supplied Kotlin-centric brief

The brief names Android/Kotlin technologies that do not exist in a Flutter app. Porting back to Kotlin would break the existing Flutter tests, docs and the user’s earlier explicit Flutter requirement. Therefore the equivalent Flutter technologies will be used:

| Requested | Flutter equivalent used here | Why |
|---|---|---|
| Gradle version catalog (`libs.versions.toml`) | Pinned, grouped `pubspec.yaml` + `docs/DEPENDENCIES.md` | Dart dependencies are resolved by pub, not Gradle |
| KSP (not kapt) | Dart `build_runner` only where needed; no kapt/KSP in Flutter | Flutter has no kapt/KSP |
| Hilt | `get_it` constructor-based service locator in `lib/core/di.dart` | Same DI intent without Java/Kotlin annotation processing |
| Room + FTS4 + migrations | `sqflite` schema v2 with exported SQL, migrations, FTS4 virtual tables | Same SQLite engine |
| Paging 3 | `PagingController` with `LIMIT/OFFSET` Room-style queries | Same UX outcome |
| WorkManager | `workmanager` plugin writing to a local analytics cache table | Same scheduled-local-work outcome |
| DataStore | Typed `SettingsStore` over `shared_preferences` | Same local key/value purpose |
| Navigation Compose typed routes | Typed `VxRoute` classes + `go_router`, `PopScope`, edge-to-edge | Same navigation structure is preserved |
| SplashScreen API | Animated Flutter splash screen (native splash optional later) | Avoids risky native migration |
| Glance widget | **Skipped** | Explicitly optional; stability risk |

**Tooling note:** Git was installed during the upgrade, so per-phase commits are possible. `./gradlew testDebugUnitTest` is not meaningful for a Flutter/Dart project; each phase instead runs:

```powershell
C:\flutter\bin\flutter.bat test --no-pub
C:\flutter\bin\flutter.bat analyze --no-pub
C:\flutter\bin\flutter.bat build apk --debug --no-pub
.\android\gradlew.bat assembleDebug
```

Phase checkpoints are committed with the messages listed below (baseline commit: `chore: baseline Flutter app before showcase upgrade`).

---

## Phase 1 — Modern architecture and tech

**Commit message:** `refactor: modernize architecture, persistence and security`

- [x] Add pinned dependency groups in `pubspec.yaml`: `get_it`, `workmanager`, `flutter_secure_storage`, `encrypt`, `local_auth`, `dynamic_color`, `shared_preferences` wrapper.
- [x] Create `lib/core/di.dart` with constructor-injected repositories/controllers.
- [x] Create `lib/core/mvi.dart` with immutable `UiState`, `UiEvent`, `UiEffect` and effect streaming.
- [x] Migrate new/redesigned screens to MVI; keep existing `ChangeNotifier` screens working during transition (foundation landed; Phase 3 screens consume it).
- [x] Add typed route classes in `lib/core/routes.dart` and `PopScope` predictive-back handling.
- [x] Enable edge-to-edge system UI.
- [x] Upgrade SQLite to version 2 with:
  - exported schema SQL in `docs/schema/venturex_v2.sql`
  - `onUpgrade` migration from v1 with legacy SHA-256 hash upgrade
  - FTS4 tables for companies and reviews with LIKE fallback
  - extra indices and a transactional `helpful_votes` table
  - seed review timestamps spread over the last 12 months
- [x] Add paged/lazy company and review queries.
- [x] Add `analytics_cache` table and a `workmanager` task that recomputes category stats and sentiment trends; show “last updated” on Home/Profile.
- [x] Replace password hashing with PBKDF2-HMAC-SHA256 (60 000 iterations, per-user salt) and migrate legacy users on next successful login.
- [x] Encrypt the session token with AES-GCM using Keystore-backed keys via `flutter_secure_storage`.
- [x] Add optional biometric unlock in Profile using `local_auth`.
- [x] Add typed `SettingsStore` for theme mode, dynamic color, onboarding-complete and biometric toggle.
- [x] Add Material You dynamic color with branded fallback.
- [x] Add responsive shell: bottom bar on phones, rail on tablets/foldables, contextual pane on wide screens.

---

## Phase 2 — Smarter on-device analytics

**Commit message:** `feat: explainable analytics v2 with uncertainty and clustering`

- [x] Extend `sentiment.dart` into a VADER-style engine: negation, boosters, punctuation, CAPS, emoji, sentence-level aggregation. All 9 existing sentiment tests remain green.
- [x] Extend `aspects.dart` to price, UX, support, reliability, delivery, trust, features, performance with stemmed lexicons and per-sentence aspect sentiment.
- [x] Add BM25 to `tfidf.dart`; expose hybrid TF-IDF/BM25 ranking and “why this matched” keywords.
- [x] Add `logic/clustering.dart` with k-means over negative-sentence vectors; surface themes, representative sentences and share of negatives.
- [x] Add `logic/viability_v2.dart` preserving the four component scores and adding:
  - deterministic 1000-run Monte Carlo confidence interval
  - stability rating
  - sensitivity analysis
  - live what-if recomputation for budget/team/price/segment
- [x] Upgrade pivot recommender to always show supporting numbers.
- [x] Add monthly sentiment trend aggregation and momentum calculation.
- [x] Add unit tests for every new algorithm; 91 tests now pass.
- [x] Add widget tests for login, add-review validation and the evaluator wizard.

Validation: `flutter analyze --no-pub` clean; `flutter test --no-pub` 91/91; `flutter build apk --debug --no-pub` and `gradlew assembleDebug` successful. The legacy scorer still returns `StudyLoop` at `61 / 100` and `Tweak`; v2 metadata is stored in SQLite schema v3 (`docs/schema/venturex_v3.sql`).

---

## Phase 3 — Premium UI/UX redesign

**Commit message:** `design: premium adaptive design system and screen redesign`

- [x] Create `lib/core/designsystem/` with tokens, typography, shapes, motion and reusable components.
- [x] Bundle a better font if obtainable offline-licensed; otherwise tune the default type scale. No suitable offline-licensed asset is present, so the Roboto/platform fallback scale was tuned and respects 200% text scaling.
- [x] Polished light **and** dark themes; dynamic color toggle in Profile.
- [x] Components: gradient hero, tonal/glassy cards, animated Canvas gauge, radar chart, aspect heatmap, sparklines, animated counters, aspect chips, rating bars, sentiment pills, shimmer loaders, illustrated empty/error states, filter bottom sheets, swipe-to-delete with undo, pull-to-refresh.
- [x] Motion: container transitions, animated tabs, verdict reveal with haptics, staggered entrances, evaluator progress. All animations are finite so widget tests settle deterministically.
- [x] 3-page animated onboarding shown once, then login; animated splash.
- [x] Redesign Login/Register, Home, Companies, Company detail, Add/Edit review, Evaluator wizard, Result, History/Compare, Profile/Settings.
- [x] Accessibility: 48dp targets, content descriptions, TalkBack ordering, 200% font scaling.

Validation: `flutter analyze --no-pub` clean; `flutter test --no-pub` 94/94; `flutter build apk --debug --no-pub` and `gradlew assembleDebug` successful. Design notes are in `docs/UI_DESIGN.md` and the local capture checklist is in `docs/screenshots/README.md`.

---

## Phase 4 — Extras that impress

**Commit message:** `feat: pdf export, watchlist and performance polish`

- [x] Styled PDF report via the `pdf` package, shared with `share_plus`. Plain-text share is kept as a fallback.
- [x] Side-by-side compare with overlaid radar. Normalisation lives in `logic/compare.dart` and is unit-tested.
- [x] Company watchlist with home section. IDs persist in `SettingsStore` and the detail screen has a bookmark toggle.
- [x] Performance pass: stable keys, `context.select` + cached `DashboardData`, targeted `ValueListenableBuilder` for watchlist, paged SQL and WorkManager cache for DB work off the UI hot path.
- [x] Skip Glance widget to protect stability.

Validation: `flutter analyze --no-pub` clean; `flutter test --no-pub` 97/97; `flutter build apk --debug --no-pub` and `gradlew assembleDebug` successful. Offline evidence is in `docs/OFFLINE_PROOF.md`; the demo/rubric walkthrough is in `docs/VALIDATION.md`.

---

## Final acceptance checklist

- [x] `flutter test` and widget tests pass (>50 tests) — 97/97
- [x] `flutter analyze` clean
- [x] `flutter build apk --debug` and `android/gradlew assembleDebug` pass
- [x] No `INTERNET` permission, no API keys, no network packages (grep proof in `docs/OFFLINE_PROOF.md`)
- [x] Literature review, UI design, navigation, validation, presentation docs and Demo Mode still satisfied
- [x] README lists new technologies and algorithms
- [x] `docs/ARCHITECTURE.md`, `docs/TECH_STACK.md`, `docs/NAVIGATION_MAP.md` updated
- [x] Visual QA checklist saved to `docs/screenshots/README.md`; no stable emulator was kept attached, so capture commands and required views are documented instead
- [x] Phase commits made with Git at `C:\Program Files\Git\bin\git.exe` (local only)
