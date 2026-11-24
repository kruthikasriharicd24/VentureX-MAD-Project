# VentureX — Architecture (Flutter)

## Layers

```
UI (lib/ui)                screens + reusable widgets; no business logic
State (lib/state)          ChangeNotifier view models; form state and UI actions
Logic (lib/logic)          pure Dart algorithms; no Flutter imports
Data (lib/data)            entities, SQLite DAOs, seed, repository
Core (lib/core)            theme, validator, hashing, routes
```

Dependencies point inward: `ui → state → data → logic/core`. The algorithm layer has no Flutter dependency, which keeps it fast and deterministic under `flutter test`.

## Bootstrap

`main.dart` initialises the binding, opens `venturex.db`, runs the idempotent seed, restores the session from `shared_preferences`, then installs four providers and the `go_router` configuration.

## Persistence

| Table | Purpose |
|---|---|
| `users` | email, salt, SHA-256 password hash, display name |
| `companies` | name, normalised name (unique), category, description, website |
| `reviews` | company/user foreign keys, rating, title, text, aspects, sentiment; unique per (company,user) |
| `idea_evaluations` | inputs, four sub-scores, viability, verdict, serialised recommendations/competitors/pain points |

`AppRepository` is the only writer. Every write runs through `Validator` again before persisting, so bypassing a form cannot inject invalid data. `shared_preferences` holds the signed-in user id and the demo-mode flag.

## State flow

- `AppState` owns the repository, session, derived reads (`directory()`, `dashboard()`, `summaryFor()`) and all write actions.
- `DirectoryState` holds search text, category and sort.
- `EvaluationState` and `ReviewState` hold form fields, touched sets and inline errors.
- Screens read with `context.watch` and act with `context.read`.

## Algorithms

See `LITERATURE_REVIEW.md`. All scoring is classical, local and explainable: lexicon sentiment, fixed-aspect extraction, from-scratch TF-IDF with cosine similarity, and a transparent weighted sum.

## Offline guarantee

No HTTP client, no `INTERNET` permission, no API keys, no analytics. Share uses the OS share sheet with generated plain text only.
