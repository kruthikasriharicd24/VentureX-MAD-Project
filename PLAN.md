# VentureX — implementation plan (Flutter edition)

This plan tracks the Flutter/Dart rebuild. The original Kotlin/Compose plan and source are preserved in `C:\Users\Srihari\Documents\VentureX_Kotlin_Backup`.

## Phase 1 — Foundation ✅
- [x] Flutter 3.50.1 / Dart 3.14.0 toolchain at `C:\flutter`
- [x] Application id `com.venturex.app`, label `VentureX`, min SDK 24
- [x] Dependencies: provider, sqflite, path, shared_preferences, go_router, share_plus, intl, crypto
- [x] Offline guarantee: no INTERNET permission, no network packages, no secrets

## Phase 2 — Core logic ✅
- [x] `Validator` with all field rules and exact inline messages
- [x] `Hash` (random 16-byte salt + SHA-256)
- [x] `SentimentScorer` (lexicon, negation, intensifiers, diminutives, tanh)
- [x] `AspectExtractor` (six aspects, dictionaries, labels)
- [x] `TfidfSimilarity` (tokenise, stem, IDF, cosine)
- [x] `ViabilityEngine` (30/30/20/20 weights, verdicts, recommendations)
- [x] `ReportFormatter` (deterministic share text)

## Phase 3 — Data layer ✅
- [x] SQLite schema: users, companies, reviews, idea_evaluations
- [x] DAO queries and unique indexes
- [x] Deterministic seed: 6 users, 25 companies, 150 reviews
- [x] `AppRepository` with repository-level re-validation and session persistence

## Phase 4 — State and navigation ✅
- [x] `AppState`, `DirectoryState`, `EvaluationState`, `ReviewState`
- [x] `go_router` graph with auth redirect, bottom-nav shell and nested detail routes
- [x] Provider setup in `main.dart`

## Phase 5 — UI ✅
- [x] Branded design system (gradient cards, V mark, gauge, pills, avatars, buttons, fields)
- [x] Splash, Login/Register, Dashboard with sentiment chart
- [x] Companies directory, Add company, Company detail, Review editor
- [x] Idea Evaluator, Result, History, Compare, Profile/Demo Mode
- [x] Share report via platform share sheet

## Phase 6 — Verification
- [x] 42 unit tests written (Validator 16, Sentiment 9, TF-IDF 7, Viability 9, Demo result 1)
- [x] `flutter test` passes
- [x] `flutter build apk --debug` passes
- [x] APK installed on `emulator-5554`, launched, auth screen verified, no fatal app exceptions
- [x] Docs aligned with Flutter

See `PLAN_FLUTTER.md` for the original migration checklist and detailed constraints.
