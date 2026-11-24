# VentureX — Flutter / Dart rebuild plan

## Objective
Rebuild the entire offline VentureX Android app in Flutter using Dart, preserving every
feature, the explainable classical algorithms, the seeded dataset, validation behaviour and
the polished branded UI of the Compose version.

## Constraints (unchanged from the Kotlin version)
- Package/application id: `com.venturex.app` (Android), app label and launcher name `VentureX`.
- Minimum Android SDK 24.
- **100% offline**: no AI/LLM APIs, no API keys, no `.env`, no cloud services, no INTERNET
  permission. All intelligence is classical, deterministic and explainable.
- 25 companies across 7 categories and 150 reviews seeded on first launch.
- Centralised validation with inline errors, plus repository-layer re-validation.
- ≥25 unit tests; `flutter test` and `flutter build apk --debug` must pass.

## Environ­ment / migration decisions
- Flutter **3.50.1** (Dart **3.14.0**) installed at `C:\flutter`.
- The previous Kotlin/Compose project is preserved at
  `C:\Users\Srihari\Documents\VentureX_Kotlin_Backup`; the active project folder
  (`C:\Users\Srihari\Documents\Default Project`) becomes the Flutter project.
- The existing Android SDK/emulator (`emulator-5554`) is reused for install and verification.

## Stack
| Concern | Choice |
| --- | --- |
| UI | Flutter widgets, Material 3, custom `CustomPainter` visuals |
| State | `provider` + `ChangeNotifier` (MVVM-style view models) |
| Navigation | `go_router` (auth redirect, bottom nav, nested detail routes) |
| Local DB | `sqflite` + `path` |
| Session / settings | `shared_preferences` (DataStore equivalent) |
| Share sheet | `share_plus` (offline platform share) |
| Dates | `intl` |
| Tests | `flutter_test` |

## Layered architecture
```
lib/
  main.dart                       app bootstrap, DB init, seeding, providers
  app.dart                        MaterialApp.router, theme, go_router config
  core/
    theme.dart                    brand colours, typography, spacing, component theme
    validator.dart                all form rules + error messages
    routes.dart                   route names/helpers
    util.dart                     dates, formatting, helpers
  data/
    models/{user,company,review,evaluation}.dart
    db/{database,seed}.dart        schema, DAO queries, deterministic seed generator
    repository/app_repository.dart writes + re-validation + all reads
  logic/
    sentiment.dart                lexicon sentiment scorer
    aspects.dart                  aspect extraction + labels
    tfidf.dart                    tokenisation, IDF, cosine similarity
    viability.dart                weighted scoring engine + recommendations
    report.dart                   shareable plain-text report
  state/
    auth_viewmodel.dart
    company_viewmodel.dart
    review_viewmodel.dart
    evaluator_viewmodel.dart
    history_viewmodel.dart
    dashboard_viewmodel.dart
  ui/
    widgets/                      design system (gradient cards, gauge, pills, fields)
    screens/{splash,auth,dashboard,companies,company_detail,add_company,
             review_editor,evaluate,result,history,compare,profile}.dart
```

## Database schema
- `users`: id (PK autoincrement), name, email UNIQUE, password_hash.
- `companies`: id (PK), name, category, description, rating, review_count, sentiment_score,
  negative_aspects, created_at.
- `reviews`: id (PK), company_id (FK), user_id (FK), title, text, rating, sentiment_score,
  aspects, created_at; UNIQUE(user_id, company_id).
- `idea_evaluations`: id (PK), user_id (FK), idea_name, category, problem_statement,
  target_audience, revenue_model, budget, team_size, market_demand, pain_point_gap,
  competition_saturation, opportunity, feasibility, viability_score, verdict,
  recommendations, competitors_json, pain_points_json, formula, created_at.

## Algorithm port (exact behaviour)
1. **Sentiment** — lexicon with positive/negative weights, intensity handling, negation and
   score normalisation; `label(score)` → Positive / Mixed / Negative at ±0.15 thresholds.
2. **Aspects** — canonical keys (price, UX, support, reliability, delivery, trust), phrase
   dictionaries, extraction from free text with deterministic first-match rules, stable labels.
3. **TF-IDF** — shared corpus across idea text, aspect phrases, negative reviews and company
   descriptions; tokenisation → term frequency → inverse document frequency → cosine
   similarity; zero-vector safe.
4. **Viability** — 30% market demand, 30% pain-point gap, 20% competition opportunity
   `(100 − saturation)`, 20% feasibility; verdict `Go ≥ 70`, `Tweak ≥ 50`, else
   `Reconsider`; explainable formula, verdict explanation and ≤6 ranked recommendations.
5. **Report** — deterministic plain-text report for the share sheet.

## Screens / routes (feature parity)
- Splash → auth gate.
- Login / Register with demo-account fill button.
- Dashboard (home tab): branded hero, 3 stat cards, Canvas-style sentiment chart, recent
  reviews, average viability card.
- Companies (tab): search, category filters, sort, rich cards, add-company FAB.
- Company detail: gradient header, aspects, reviews CRUD, write/edit review.
- Add company: validated form.
- Review editor: star rating, aspects, validation, save/delete.
- Evaluate (tab): 3 numbered steps, sample idea fill, live inline errors.
- Result: animated gauge, score breakdown, recommendations, competitors, pain points, share.
- History (tab): select two, compare, delete, detail.
- Compare: side-by-side cards with winner highlight.
- Profile (tab): account card, two demo-mode actions, 4-step explainability card, logout.

## UI design system
Indigo → violet → pink brand gradient, custom V logo mark, 20–24 dp rounded cards, category
colors, sentiment/verdict colors, tinted pills, avatars, rank badges, gradient progress bars
and an animated 270° score gauge — matching the polished Compose redesign.

## Validation
Single `Validator` with field-level messages, min/max lengths and regex rules; forms disable
submit until valid; `AppRepository` re-validates every write before persisting.

## Testing plan (≥25 tests)
- Validator: all rules and boundary values.
- Sentiment: positive/negative/neutral, negation, intensity, labels.
- Aspects: extraction and labels.
- TF-IDF: tokenisation, IDF, cosine bounds, empty vectors, identical texts.
- Viability: each sub-score, weights, verdict thresholds, formula, recommendations.
- Database/seed: counts, categories, uniqueness, re-validation.
- Report: required sections and values.

## Delivery checklist
- [x] Flutter SDK installed; Android build verified.
- [x] Project created in current folder with id `com.venturex.app`, minSdk 24, no INTERNET.
- [x] All layers, algorithms, DB, seed, validation and 12 screens implemented.
- [x] 42 unit tests passing (`flutter test`), including the exact 61 / Tweak demo result.
- [x] `flutter build apk --debug` succeeds.
- [x] APK installed on `emulator-5554`, launched, auth screen verified, no fatal app exceptions.
- [ ] README + PLAN + docs updated for Flutter/Dart.
