# VentureX — Architecture (Flutter)

## Layers

```text
UI (lib/ui)                screens + shared widgets; design system under lib/core/designsystem
State (lib/state)          ChangeNotifier view models; MVI primitives in lib/core/mvi.dart
Logic (lib/logic)          pure Dart algorithms; no Flutter imports
Data (lib/data)            entities, SQLite DAOs, seed, repository
Core (lib/core)            theme, design system, DI, settings, security, routes, PDF, WorkManager
```

Dependencies point inward: `ui → state → data → logic/core`. The algorithm layer has no Flutter dependency, which keeps it fast and deterministic under `flutter test`. `get_it` provides constructor-based service registration without annotation processing.

## Bootstrap

`main.dart` initialises edge-to-edge UI, loads `SharedPreferences` into `SettingsStore`, opens `venturex.db`, runs the idempotent seed, restores the encrypted session, starts the analytics coordinator, registers providers and installs the typed `go_router` configuration. A `ListenableBuilder` over `settings.settingsListenable` rebuilds light/dark/dynamic themes without an app restart.

## Persistence

SQLite schema v3 (exported in `docs/schema/venturex_v3.sql`):

| Table | Purpose |
|---|---|
| `users` | email, PBKDF2 hash/salt (legacy SHA-256 migrated on login), display name |
| `companies` | name, normalised name (unique), category, description, website |
| `reviews` | company/user foreign keys, rating, title, text, aspects, sentiment, timestamps, helpful count |
| `idea_evaluations` | inputs, four scores, verdict, serialised evidence, confidence interval, stability, sensitivity, themes |
| `companies_fts`, `reviews_fts` | FTS4 virtual tables with triggers and LIKE fallback |
| `review_helpful_votes` | transactional per-user helpful votes |
| `analytics_cache` | WorkManager-produced category/sentiment aggregates and "last updated" stamp |

`AppRepository` is the only writer. Every write runs through `Validator` again before persisting. Company and review reads expose paged SQL queries (`LIMIT/OFFSET`) for long lists. `SettingsStore` holds theme mode, dynamic colour, biometrics, onboarding flag, analytics stamp and the company watchlist.

## State flow

- `AppState` owns the repository, session, cached derived reads (`dashboard()`, `directory()`, `summaryFor()`) and all write actions.
- `DirectoryState` holds search text, category and sort.
- `EvaluationState` and `ReviewState` hold form fields, touched sets and inline errors.
- Dashboard uses `context.select` plus the identity-based `DashboardData` cache so demo/user changes do not recompute all analytics.
- Watchlist updates use a targeted `ValueListenableBuilder<List<int>>` instead of rebuilding the whole tree.

## Algorithms

See `LITERATURE_REVIEW.md`. All scoring is classical, local and explainable: VADER-style lexicon sentiment, eight-aspect stemmed extraction, from-scratch TF-IDF/BM25 with cosine similarity, k-means negative-review clustering, Monte Carlo confidence intervals, sensitivity analysis, weighted viability score and side-by-side radar normalisation in `logic/compare.dart`.

## Export and sharing

`core/pdf_report.dart` renders a styled multi-page PDF with the `pdf` package from the same deterministic evidence used on screen. `share_plus` hands the temporary file to the OS share sheet; the original plain-text report remains as a fallback. No file is uploaded.

## Performance

- Stable `ValueKey`s on watchlist, review and history list items.
- Selector-based rebuilds and cached derived dashboard data.
- Paged SQL queries and indices for directory/review reads.
- WorkManager computes analytics into a local cache instead of blocking UI.
- Every animation is finite; `pumpAndSettle` remains deterministic.

## Offline guarantee

No HTTP client, no `INTERNET` permission, no API keys, no analytics SDK. The transitive `ACCESS_NETWORK_STATE` permission comes from WorkManager and is not used to fetch data. See `OFFLINE_PROOF.md`.
