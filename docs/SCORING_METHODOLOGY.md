# VentureX scoring methodology

VentureX calculates startup scores entirely on-device from the founder's
inputs and versioned, bundled market and city estimates. Real, published review
evidence may add a small signal when available. Seeded records are excluded.
Missing reviews lower confidence; they do not force a score to zero.

The score is the weighted sum of five 0–100 factors:

| Factor | Weight |
| --- | ---: |
| Market demand | 25% |
| Problem match | 20% |
| Room to stand out | 20% |
| Area fit | 15% |
| Founder readiness | 20% |

Market demand uses the category size index, growth, a best-fit or selected
city's demand, and a capped review bonus. Problem match compares the idea with
bundled category pain points and, when available, real complaint text.
Competition uses category competitor count, maturity, similarity, and a small
local-feedback signal. Area fit combines city demand, audience fit, ecosystem,
talent, and listed competitor density. Founder readiness uses budget, team
size, problem clarity, and monetization detail.

City suggestions are ranked from the bundled city dataset and work without
reviews. User-entered cities outside that dataset receive neutral estimates
and are labeled accordingly. All market and city figures are approximate
educational estimates, not official statistics or forecasts.

Confidence is the weighted average of each factor's evidence value. High is
0.80 or above, Medium is 0.60–0.79, and Low is below 0.60. The displayed score
range widens as confidence falls; it is an uncertainty guide, not a statistical
confidence interval. "Go", "Tweak", and "Reconsider" are prioritization labels,
not probabilities or guarantees of business success.

See [CHANGES.md](../CHANGES.md) for calculation details, source notes, and the
file map.
