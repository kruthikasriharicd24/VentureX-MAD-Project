# VentureX

**VentureX** is a fully offline Android app that helps founders judge whether a startup idea is likely to work. Users write and read reviews of real companies; VentureX aggregates those reviews per market category and uses transparent, on-device algorithms to score an idea and recommend **Go**, **Tweak**, or **Reconsider**.

No AI/LLM APIs. No API keys. No `.env` secrets. No cloud services. No `INTERNET` permission. Everything runs locally on the phone.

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
flutter build apk --debug
adb install -r build\app\outputs\flutter-apk\app-debug.apk
adb shell monkey -p com.venturex.app -c android.intent.category.LAUNCHER 1
```

`adb` lives at `C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe` on this machine.

### First launch
The local SQLite database is seeded automatically with **25 companies** across 7 categories and **150 reviews** (6 per company). Sign in with the seeded demo account:

```
Email:    demo@venturex.app
Password: Demo1234
```

You can also register a new local account. Profile → **Run demo evaluation** loads a complete sample idea (`StudyLoop`), runs the evaluator instantly and opens the result.

---

## 2. Features

| Area | What it does |
|---|---|
| Local auth | Register / login / logout, SHA-256 + per-user salt, session persisted in `shared_preferences`. |
| Company directory | Search, category chips, sort by rating / sentiment / review count / name. |
| Company detail | Rating and sentiment averages, positive/negative aspects, all reviews, write/edit/delete. |
| Reviews | Add, edit and delete your own review (rating 1–5, title, text, aspect tags). Sentiment is recomputed on save. One review per user per company. |
| Add company | Create a company with name, category, description and optional website; duplicates are blocked. |
| Idea Evaluator | Weighted 0–100 Viability Score from Market Demand, Pain-Point Gap, Competition Saturation and Feasibility, with a visible formula and Go / Tweak / Reconsider verdict. |
| Recommendations | Data-driven suggestions, top 3 similar competitors and top 3 unmet pain points. |
| History | Saved evaluations, full detail view, delete, and side-by-side comparison of two ideas. |
| Share report | Plain-text, deterministic report via the platform share sheet. |
| Profile / Demo Mode | Account card, one-tap demo evaluation, sample-idea form fill, explainability walkthrough, logout. |

---

## 3. Explainable engine (no AI)

1. **Lexicon sentiment** — weighted positive/negative terms, negation window, intensifiers and diminutives, `tanh` compression into `[-1, 1]`. Labels: `> 0.15` Positive, `< -0.15` Negative, otherwise Mixed.
2. **Aspect extraction** — six canonical aspects (`price`, `ux`, `support`, `reliability`, `delivery`, `trust`) with phrase dictionaries and local aspect sentiment.
3. **TF-IDF + cosine similarity** — built from scratch over idea text, aspect phrases, negative reviews and company descriptions; light stemmer and stop-word list.
4. **Weighted viability** — `0.30·Demand + 0.30·PainGap + 0.20·(100−Saturation) + 0.20·Feasibility`; `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`.
5. **Report** — deterministic plain text for sharing.

---

## 4. Architecture

```
lib/
  main.dart                  bootstrap: DB open, seed, providers, router
  core/
    theme.dart               brand palette, typography, component themes
    validator.dart           all field rules and inline error messages
    routes.dart              go_router graph and auth redirect
    hash.dart                offline salt + SHA-256
  data/
    models.dart              entities and view models (CompanySummary, DashboardData…)
    database.dart            SQLite schema and DAO queries
    seed.dart                25 companies / 150 reviews / 6 users
    repository.dart          single read/write gateway, re-validates every write
  logic/
    sentiment.dart  aspects.dart  tfidf.dart  viability.dart  report.dart  types.dart
  state/
    app_state.dart           session, derived reads, all write actions
    directory_state.dart     search / filter / sort
    evaluation_state.dart    evaluator form + inline validation
    review_state.dart        review form + inline validation
  ui/
    widgets/design.dart      gradient cards, pills, gauge, fields, buttons, states
    widgets/chart.dart       sentiment bar chart
    screens/                 splash, auth, shell, dashboard, companies, add_company,
                             company_detail, review_editor, evaluate, result,
                             history, compare, profile
test/
  validator_test.dart  sentiment_test.dart  tfidf_test.dart  viability_test.dart
```

Persistence: one local SQLite file (`venturex.db`) plus two `shared_preferences` keys (session user id, demo mode).

---

## 5. Validation

`Validator` is the single source of truth for all form rules (email, password, display name, rating, review text/title, company name, website, description, budget, team size, problem statement). Forms show inline errors after a field is touched; `AppRepository` re-validates every write before persisting.

---

## 6. Tests

```bat
flutter test
```

42 unit tests cover Validator (16), Sentiment/Aspects (9), TF-IDF (7), Viability (9) and the exact Profile demo result (1). `flutter build apk --debug` is also verified.

---

## 7. Offline guarantee

- No networking packages, no `INTERNET` permission in `AndroidManifest.xml`.
- No API keys, `.env`, analytics or crash reporting.
- All scoring is deterministic Dart code running on the device.
