# VentureX — Presentation outline (Flutter build)

## 1. Problem
Founders judge ideas with intuition. Startup failure literature points to missing market need and competitive pressure. Existing "AI idea validators" usually require a cloud call, a key, or a subscription.

## 2. Solution
VentureX is an offline Android app that turns locally stored founder reviews into an explainable viability verdict: **Go**, **Tweak**, or **Reconsider**. Every number on screen has a visible source and formula.

## 3. Live demo script
1. Launch — branded splash, sign in with `demo@venturex.app` / `Demo1234` (or tap **Use demo account**).
2. Dashboard — 25 companies, 150 reviews, sentiment-by-category chart, sparkline, watchlist and latest feedback.
3. Companies — search, category chips, filter sheet, sorting; open a company to see rating, sentiment and aspect heatmap.
4. Watchlist — bookmark a company from its detail page and show the pinned card on Home.
5. Reviews — edit or add a review; watch the live sentiment badge change as you type.
6. Evaluate — tap **Load demo idea** to fill `StudyLoop` (EdTech, ₹85,000, team of 3), drag the what-if sliders, then **Evaluate idea**.
7. Result — animated gauge, radar, four score bars, confidence interval, clustered themes, recommendations, top competitors, unmet pain points, formula, **Share report** (styled PDF with text fallback).
8. History — save multiple ideas, swipe-to-delete with undo, compare two side by side with an overlaid radar.
9. Profile — **Run demo evaluation**, **Open sample idea in form**, theme / Material You / biometrics, logout.

## 4. How the score works
```
Viability = 0.30 × Market Demand
          + 0.30 × Pain-Point Gap
          + 0.20 × (100 − Competition Saturation)
          + 0.20 × Feasibility
```
- **Sentiment** — VADER-style lexicon, negation, boosters, punctuation, CAPS and emoji, compressed to `[-1, 1]`.
- **Aspects** — price, UX, support, reliability, delivery, trust, features and performance (stemmed).
- **Evidence** — TF-IDF + BM25 cosine similarity, "why matched" terms, k-means negative themes.
- **Uncertainty** — 1,000 deterministic resamples, confidence interval, stability and sensitivity levers.
- **Verdicts** — `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`.

## 5. Engineering highlights
- Flutter 3.50.1 / Dart 3.14.0, Material 3 design system, typed `go_router`, `provider`, `sqflite` v3 with FTS4/paging, WorkManager cache, PBKDF2 + AES-GCM + optional biometrics.
- Layered architecture: pure-Dart logic, repository with re-validation, view models, widgets, `get_it` service locator.
- 97 tests (unit + widget), clean analyzer, debug APK and Gradle builds verified.
- Styled PDF via `pdf` and native share via `share_plus`; no `INTERNET` permission, no keys, no external services.

## 6. Closure
Explainable beats mysterious: the app is presentation-ready offline, and the same architecture could accept a better lexicon or corpus later without changing the UI contract.
