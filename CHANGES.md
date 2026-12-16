# VentureX offline scoring

## Scoring formula

The evaluator runs on-device using the submitted idea, bundled market data,
and any real published review evidence available to the workspace. Its weighted
score is:

| Factor | Weight |
| --- | ---: |
| Market demand | 25% |
| Problem match | 20% |
| Room to stand out | 20% |
| Area fit | 15% |
| Founder readiness | 20% |

The final score is the weighted sum of the five 0–100 factor scores, clamped
to 0–100. `Go` starts at 75, `Tweak` at 50, and lower scores are `Reconsider`.
These labels prioritize follow-up work; they do not predict a probability of
success.

### Factor calculations

- **Market demand:** `45% × category market-size index + 20% × growth score +
  35% × city demand + review bonus`. Growth is 85 for rising, 60 for stable,
  and 35 for falling. Real category reviews can add up to 5 points.
- **Problem match:** `90 × pain-keyword overlap + 10 × description clarity +
  complaint bonus`, clamped to 100. Overlap uses the category's bundled pain
  words; clarity is based on the number of distinct words in the idea name,
  problem, and target audience. Real matching complaint text can add up to 8.
- **Room to stand out:** `100 − 45% × competitor density − 25% × competitor
  maturity − 30% × closest-competitor similarity − local feedback pressure`.
  Density is based on the category competitor count, capped at 100. If no
  competitors are listed, the engine uses a neutral score of 50. Local feedback
  pressure is capped at 10.
- **Area fit:** `50% × category demand + 20% × audience fit + 15% × ecosystem
  + 10% × talent + 5% × competition room`. Competition room falls as listed
  competitors increase in that city and category. An unlisted city uses neutral
  estimates and is labeled as such.
- **Founder readiness:** `30% × budget + 20% × team + 25% × problem clarity +
  25% × monetization`. Budget and team scores use broad bands. Optional price
  and audience-segment inputs refine the monetization component.

### Confidence and score range

Each factor receives an evidence value from 0 to 1. Overall confidence is the
weighted sum of those values, using the same five factor weights. High is at
least 0.80, Medium at least 0.60, and Low below 0.60. Missing reviews lower
confidence rather than forcing a factor score to zero. The range is the score
plus or minus `8 + (1 − confidence) × 24`, clamped to 0–100. This is an
uncertainty guide, not a statistical confidence interval.

Evidence values are:

- Market demand: `0.80 + 0.02 × category review count`, capped at 1.
- Problem match: `0.25 + min(0.60, 1.2 × keyword overlap)`, plus 0.10 when
  real complaint text is available, capped at 1.
- Room to stand out: `0.45 + min(0.35, 0.07 × category competitor count) +
  min(0.20, 0.02 × matching local review count)`, capped at 1.
- Area fit: 0.85 for the automatic recommendation or a bundled city, and 0.45
  for a user-entered city without a bundled profile.
- Founder readiness: 0.45 base, plus 0.15 each for a supplied budget, team size,
  and problem with at least five distinct words; plus 0.10 for a revenue
  description with at least two distinct words, capped at 1.

## Bundled datasets and source notes

- `lib/data/market_data.dart` contains 13 categories, rounded addressable-user
  and monthly-spend bands, growth/maturity/funding labels, market-size indices,
  pain-point keywords, and 80+ competitor snapshots. Its source comments
  identify the category bands as approximate educational estimates informed
  by public IBEF sector summaries and broad industry outlooks. Competitor
  metadata is indicative, not a verified market census.
- `lib/data/city_market_data.dart` contains 30 Indian city profiles with
  population, adoption, income, ecosystem, talent, rural-reach, and category
  demand bands/indices. Its source comments identify Census of India 2011
  population classes and TRAI adoption reports as broad anchors; other city
  measures are rounded educational estimates informed by public DPIIT/Startup
  India and industry summaries, not official city-level statistics.
- Both datasets use version `2026.1`; initialization records their versions in
  local metadata.
- `lib/logic/area_fit.dart` ranks cities offline, estimates audience fit,
  counts listed competitors, and compares selected cities. No network request
  is made while scoring.

All market values are approximate educational estimates. They are not precise
TAM claims, investment advice, or forecasts.

## Persistence and file map

- `lib/logic/viability_engine.dart` — weighted local score, factor reasons,
  confidence, score range, recommendations, and competitor ranking.
- `lib/logic/area_fit.dart` — offline city ranking and city comparisons.
- `lib/data/market_data.dart` and `lib/data/city_market_data.dart` — versioned
  offline market and city snapshots.
- `lib/data/models.dart` — persisted evaluation and scoring evidence models.
- `lib/data/database.dart` and `docs/schema/venturex_v9.sql` — local schema and
  versioned SQLite upgrade path. Version 9 is retained so databases created by
  earlier builds are not downgraded; old unused columns are ignored.
- `lib/data/backend.dart`, `lib/data/repository.dart`, and
  `lib/state/app_state.dart` — cloud evaluation history, local cache, and
  synchronization.
- `lib/ui/screens/result.dart` and `lib/ui/screens/area_analysis.dart` — saved
  result display and city analysis.
- `test/viability_test.dart`, `test/area_idea_compare_test.dart`,
  `test/city_market_data_test.dart`, and `test/router_navigation_test.dart` —
  scoring, city-fit, dataset, and report navigation coverage.
