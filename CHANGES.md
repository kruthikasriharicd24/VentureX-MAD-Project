# VentureX scoring and validation notes

## What the app scores

The evaluator runs on-device from the founder's inputs and versioned market
snapshots. Scoring makes no network request. Available real review evidence may
add a small bonus; missing reviews never create a zero score.

The total is a weighted sum:

| Factor | Weight | Summary |
| --- | ---: | --- |
| Market demand | 25% | Category size index, category growth, the selected or best-fit city's demand, and a capped real-review bonus. |
| Problem match | 20% | Matching category pain words, description detail, and any matching real complaints. |
| Room to stand out | 20% | Category competitor density and maturity, similarity to the idea, and a small real-feedback pressure. |
| Area fit | 15% | City demand, audience fit, local ecosystem, talent, and listed competitor density. |
| Founder readiness | 20% | Budget fit, team size, problem clarity, monetization detail, and customer-validation yes-count. |

The total is `sum(factor score × factor weight)`, clamped to 0–100. A score of
75 or higher is `Go`, 50–74 is `Tweak`, and below 50 is `Reconsider`. These are
prioritization labels, not probabilities of success.

### Factor calculations

- **Market demand:** `(0.45 × category market-size index) + (0.20 × growth score) + (0.35 × city demand) + review bonus`, clamped to 0–100. Growth is mapped to 85 for rising, 60 for stable, and 35 for falling. Real feedback can add at most 5 points.
- **Problem match:** `90 × pain-keyword overlap + 10 × description clarity + complaint-match bonus`, clamped to 0–100. Text matching uses category pain keywords; any review complaints are real local records only.
- **Room to stand out:** `100 − 0.45 × competitor density − 0.25 × average competitor maturity − 0.30 × closest-competitor similarity − feedback pressure`, clamped to 0–100. Density is `min(100, category competitor count × 12)`. Feedback pressure is capped at 10.
- **Area fit:** `0.50 × city category demand + 0.20 × audience fit + 0.15 × ecosystem + 0.10 × talent + 0.05 × competition room`. Competition room falls by 20 for each listed competitor in that city and category. A city not in the bundled list receives neutral estimates and is identified as such.
- **Founder readiness:** Budget, team, problem clarity, and monetization scores are combined as `0.30 × budget + 0.20 × team + 0.25 × clarity + 0.25 × monetization`. A reported customer-validation yes adds 2 points, up to 10. The count is self-reported and is described as an early signal, not proof of demand.

### Confidence and score range

Each factor has an evidence value from 0 to 1. Confidence is the weighted sum
of those evidence values using the same five factor weights. High is at least
0.80, Medium is at least 0.60, and Low is below 0.60. Review evidence improves
the evidence values only when real records exist. A reported validation yes
adds up to 0.20 to founder-readiness evidence. The score range uses a margin of
`8 + (1 − confidence) × 24` around the score and is clamped to 0–100. It is an
uncertainty guide, not a statistical confidence interval or success probability.

Evidence values are calculated as follows:

- Market demand: `0.80 + 0.02 × category review count`, capped at 1.
- Problem match: `0.25 + min(0.60, 1.2 × pain-keyword overlap)`, plus 0.10 when
  real complaint text is available, capped at 1.
- Room to stand out: `0.45 + min(0.35, 0.07 × category competitor count) +
  min(0.20, 0.02 × matching local review count)`, capped at 1.
- Area fit: 0.85 when no custom city is entered or the selected city is in the
  bundled data; 0.45 for an entered city without a bundled profile.
- Founder readiness: 0.35 base, plus 0.10 each when budget is supplied, team
  size is supplied, the problem has at least five distinct tokens, and the
  revenue description has at least two tokens; add up to 0.20 from validation
  yes-count, then cap at 1.

Founder readiness's budget score starts at 45 when a positive budget meets the
category minimum and rises linearly toward 100 at the category target; the
minimum/target pair is ₹10,000/₹1,00,000 for low funding need,
₹30,000/₹3,00,000 for medium, and ₹75,000/₹7,50,000 for high. Team scores are
45 for one person, 65 for two, 85 for three to five, and 95 for six or more.
Problem clarity is five points per distinct problem token, capped at 100.
Monetization scores reward explicit payment terms and a described revenue
approach; optional price and segment what-if inputs refine that part.

## Bundled datasets and source notes

- `lib/data/market_data.dart` contains 13 categories, rounded addressable-user
  and monthly-spend bands, growth/maturity/funding labels, market-size indices,
  12 pain-point keywords per category,   and 82 competitor snapshots. Its source
  comments describe the market bands as approximate educational estimates
  informed by public IBEF sector summaries and broad industry outlooks. The
  competitor names are intended to be recognizable real Indian companies;
  city, founding-year, stage, and generic description fields are snapshot
  metadata and have not each been independently re-verified against a primary
  source. Treat those fields as indicative, not authoritative.
- `lib/data/city_market_data.dart` contains 30 Indian cities with population,
  adoption, income, ecosystem, talent, rural-reach, and 13 per-category demand
  indices. Its source comments identify Census of India 2011 urban
  agglomeration classes as a broad population anchor, TRAI reports as an
  adoption reference, and public DPIIT/Startup India and industry summaries as
  context for rounded ecosystem, talent, income, and demand estimates. City
  demand and socioeconomic indices are educational proxies, not official
  city-level measurements.
- `lib/logic/area_fit.dart` ranks cities offline, compares the category and
  audience signals, counts listed competitors, and assigns a disclosed neutral
  baseline to a user-entered city not in the bundled set.
- Both datasets use version `2026.1`; initialization records the bundled
  versions in local metadata. A future dataset update should increment the
  version and retain a migration or release note.

All market figures and scores are approximate educational estimates. The
bundled sources provide context, not precise TAM claims, investment advice, or
verified forecasts.

## Validation tools

- **Market sizing:** `TAM = potential users × annual price/user`;
  `SAM = TAM × serviceable-market percentage`;
  `SOM = SAM × target-adoption percentage`.
- **Break-even:** `ceil(monthly fixed costs ÷ (monthly price − variable cost
  per customer − acquisition cost per customer))`. It is unavailable when
  contribution per customer is not positive; zero fixed cost requires zero
  customers.
- **Monthly burn:** `fixed costs − (monthly price − variable cost − acquisition
  cost) × new customers per month`. A negative result is shown as estimated
  surplus. This simple estimate assumes each new customer pays for one month
  and excludes churn and payment timing.
- The five-question customer survey can be copied to the clipboard. The founder
  records the number of people who answered yes. This increases founder
  readiness by up to 10 points and founder evidence by up to 0.20, both
  capped; the report labels this count as self-reported.

These are user-entered assumptions and persist with each evaluation. Empty
fields are treated as zero for calculations, never filled with demo values.

## File map

- `lib/logic/viability_engine.dart` — offline weighted score, factor reasons,
  evidence levels, score range, recommendations, and city/competitor ranking.
- `lib/logic/validation_tools.dart` — validation assumptions, formulas,
  calculations, survey prompts, and capped readiness/evidence bonuses.
- `lib/logic/area_fit.dart` — offline city and audience-fit calculations.
- `lib/data/market_data.dart` and `lib/data/city_market_data.dart` — bundled
  market and city snapshots.
- `lib/data/models.dart` — evaluation persistence model, including validation
  assumptions.
- `lib/data/database.dart` and `docs/schema/venturex_v9.sql` — local SQLite
  schema version 9 and its existing-install migration.
- `lib/data/backend.dart` — cloud evaluation serialization and owner-scoped
  updates for validation assumptions and recalculated scores.
- `lib/data/repository.dart` and `lib/state/app_state.dart` — local-cache
  persistence, cloud synchronization, and score recalculation after a
  validation update.
- `lib/ui/widgets/validation_tools_card.dart` — editable report tools, input
  checks, and copy-survey action; `lib/ui/screens/result.dart` places the card
  in the existing report screen.
- `lib/logic/report.dart` and `lib/core/pdf_report.dart` — text and PDF exports
  with assumptions, formulas, calculations, survey count, and questions.
- `test/viability_test.dart` and `test/validation_tools_test.dart` — score,
  formula, persistence mapping, and visible calculator coverage.
