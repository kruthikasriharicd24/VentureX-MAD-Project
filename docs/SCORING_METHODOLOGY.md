# VentureX scoring methodology

VentureX calculates scores on the device. It uses the submitted idea, real
published startup records, and real published reviews available to the signed-in
workspace. Seeded synthetic records are excluded. If evidence is unavailable,
the report says so; it does not fill the gap with sample feedback.

## Idea evaluation

The overall score combines four signals:

- Market demand: 30%
- Problem match: 30%
- Room to stand out: 20%
- Build readiness: 20%

Market demand uses the volume and average rating of published reviews for
startups in the selected category. Problem match checks whether the submitted
problem resembles recurring complaints in those reviews. Room to stand out
decreases as available published startup descriptions look more similar.
Build readiness uses the submitted budget, team size, audience, and revenue
plan. If no real workspace evidence is available, the evidence-based signals
remain low or unavailable rather than being populated with synthetic records.

The report's "Go", "Tweak", and "Reconsider" labels are directional guidance
from this scoring method. A score is not a probability or guarantee of business
success.

## City comparison

After evaluation, VentureX automatically suggests up to three Indian cities;
the user does not need to provide a city or region. The city signal compares
published ideas in the same category and city in India.
It combines local review activity (45%), average review rating (25%), and
difference from similar published ideas (30%). Review activity is scaled
logarithmically and capped at 100 reviews; rating is scaled from 1–5. Idea
difference is based on the average text similarity of up to five closest
published ideas. Suggestions are ranked by this signal and are based only on
the published records currently available to the workspace.

Cities with no same-category published ideas or no reviews are shown as
unavailable, not assigned an invented score. These workspace signals are not
official market-size estimates and are not probabilities of success.

Recommendations in the report are written as practical next steps. Where
published review evidence is limited, the app recommends customer validation
instead of claiming that a complaint or market trend exists.
