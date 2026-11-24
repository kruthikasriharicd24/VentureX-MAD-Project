# VentureX — Presentation outline (Flutter build)

## 1. Problem
Founders judge ideas with intuition. Startup failure literature points to missing market need and competitive pressure. Existing "AI idea validators" usually require a cloud call, a key, or a subscription.

## 2. Solution
VentureX is an offline Android app that turns locally stored founder reviews into an explainable viability verdict: **Go**, **Tweak**, or **Reconsider**. Every number on screen has a visible source and formula.

## 3. Live demo script
1. Launch — branded splash, sign in with `demo@venturex.app` / `Demo1234` (or tap **Use demo account**).
2. Dashboard — 25 companies, 150 reviews, sentiment-by-category chart, latest feedback.
3. Companies — search, category chips, sorting; open a company to see rating, sentiment and aspect breakdown.
4. Reviews — edit or add a review; watch the live sentiment badge change as you type.
5. Evaluate — tap **Load demo idea** to fill `StudyLoop` (EdTech, ₹85,000, team of 3), then **Evaluate idea**.
6. Result — animated gauge, four score bars, recommendations, top competitors, unmet pain points, formula, **Share report**.
7. History — save multiple ideas, compare two side by side, delete.
8. Profile — **Run demo evaluation**, **Open sample idea in form**, **How it works**, logout.

## 4. How the score works
```
Viability = 0.30 × Market Demand
          + 0.30 × Pain-Point Gap
          + 0.20 × (100 − Competition Saturation)
          + 0.20 × Feasibility
```
- **Sentiment** — lexicon + negation + intensifiers, compressed to `[-1, 1]`.
- **Aspects** — price, UX, support, reliability, delivery, trust.
- **TF-IDF** — cosine similarity over idea text, company descriptions and negative reviews.
- **Verdicts** — `Go ≥ 70`, `Tweak ≥ 50`, else `Reconsider`.

## 5. Engineering highlights
- Flutter 3.50.1 / Dart 3.14.0, Material 3, `provider`, `go_router`, `sqflite`.
- Layered architecture: pure-Dart logic, repository with re-validation, view models, widgets.
- 41 deterministic unit tests; debug APK build verified.
- No network permission, no keys, no external services.

## 6. Closure
Explainable beats mysterious: the app is presentation-ready offline, and the same architecture could accept a better lexicon or corpus later without changing the UI contract.
