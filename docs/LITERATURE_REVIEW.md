# Literature Review — VentureX

## 1. Purpose and scope

VentureX is a Supabase-backed Android and web application that helps a founder judge a startup idea by grounding the judgement in crowdsourced company reviews instead of intuition. Supabase owns accounts and persistent data; the scoring engine makes no AI/LLM API calls, ships no keys and runs entirely on the device. Every "intelligent" output — sentiment polarity, aspect strengths, competitor similarity, unmet pain points, and the final viability verdict — is produced by classical, deterministic, on-device logic. This review surveys the academic and engineering foundations behind those techniques, states what was borrowed, and states plainly what was simplified for a demonstration build. It is organised around three questions: how free-text opinion becomes a score, how pieces of text are compared to discover competitors and gaps, and how those signals are combined into a decision.

## 2. From opinion text to sentiment scores

Sentiment analysis is the established task of detecting and summarising subjective polarity in text. Pang and Lee's influential survey [2] frames opinion mining as a pipeline of subjectivity detection, polarity classification, and summary generation, while Liu's monograph [3] formalises the distinction between *explicit* sentiment on a facet (an aspect) and *implicit* overall opinion. VentureX follows that separation: each review carries a star rating plus free text, and the text is scored independently of the stars so that the two can be compared rather than conflated.

For the polarity engine the project borrows the design philosophy of VADER, Hutto and Gilbert's rule-based lexicon model for short, informal text [1]. VADER demonstrated that a carefully tuned lexicon with a small number of heuristics — negation handling, intensifiers, and punctuation emphasis — can rival supervised classifiers on social-style text without any training corpus. `SentimentScorer` in the evaluator package adopts that trade-off: a curated word lexicon, negation flipping within a short window, and intensity modifiers produce a normalised score. What was borrowed is the *parsimonious, explainable, rule-driven* approach; what was replaced is the full VADER rule set and its social-media-specific vocabulary, which are unnecessary for product reviews and would have added a large static resource to the APK.

Aspect-based sentiment analysis (ABSA) refines polarity to specific attributes such as price, usability, or support. The survey by Schouten, Frasincar and Dekker [4] **— VERIFY BEFORE SUBMITTING (confirm exact venue, LNCS volume and page range) —** catalogues the standard extraction-then-classification formulation that VentureX mirrors: `AspectExtractor` first searches each review for a fixed vocabulary of six aspects — price, UX, support, reliability, delivery, trust — and `SentimentScorer` then scores the surrounding clause so that each aspect receives its own polarity. The simplification is deliberate: the aspect inventory is closed and hand-written rather than learned, and co-reference and sarcasm are out of scope. This keeps results reproducible and makes the company detail screen's "top positive aspect / top negative aspect" cards directly explainable to a user.

## 3. From text to similarity, competitors and gaps

Modern information retrieval treats documents as vectors in a term space, and the canonical textbook treatment by Manning, Raghavan and Schütze [5] supplies both the vector space model and the cosine-similarity measure used here. VentureX tokenises company descriptions and review bodies, then compares them with the cosine method on `TfidfSimilarity` to surface the three most similar companies in the competition-saturation calculation and to rank phrases for the pain-point gap.

The weighting scheme follows Salton and Buckley's classic study of term-weighting approaches [6], which established TF-IDF as a robust way to down-weight ubiquitous terms and up-weight discriminative ones. `TfidfSimilarity` computes inverse document frequency over the local corpus of roughly 25 seeded companies and their synthetic review catalogue (about 3,000 reviews), so a word such as "app" contributes little while a word such as "onboarding" contributes a great deal. This is a genuine retrieval technique, not a placeholder, but it is intentionally small: the corpus is fixed at seed time, there is no stemming beyond light normalisation, and no distributed or latent representation is learned.

It is worth stating what VentureX deliberately does *not* do. Recommender-system research offers far richer similarity machinery: Koren, Bell and Volinsky's matrix-factorisation work [7] and the broader handbook edited by Ricci, Rokach and Shapira [8] describe collaborative filtering, latent factors, and context-aware ranking. Those methods require interaction histories that a first-run offline demo does not possess, and they introduce cold-start and privacy problems. Classical TF-IDF over local text is therefore the appropriate substitute, and its output is used only for *comparison*, never for personalised recommendation.

## 4. From signals to a decision

Startup failure literature motivates the scoring dimensions. CB Insights' well-known analysis of why startups fail [9] **— VERIFY BEFORE SUBMITTING (the 2021 report is also circulated under the title "The Top 20 Reasons Startups Fail"; confirm the exact edition and title) —** repeatedly identifies no-market-need and competitive pressure as primary causes, which justifies the Market Demand and Competition Saturation metrics. Blank and Dorf's *The Startup Owner's Manual* [10] and Blank's *The Four Steps for the Experiment* [11] contribute the customer-development principle that a pain point must be validated against real users, which maps directly to Pain-Point Gap. Ries's *The Lean Startup* [12] contributes the build-measure-learn loop and the idea that a verdict is a hypothesis to be tested, not a prophecy — hence the "Tweak" middle outcome and the generated recommendations rather than a binary accept/reject.

`ViabilityEngine` combines the four dimensions with fixed weights (0.30 Market Demand, 0.30 Pain-Point Gap, 0.20 Competition Saturation credit, 0.20 Feasibility) into a 0–100 Viability Score and a Go / Tweak / Reconsider verdict. The weights are a transparent policy chosen from the literature above, not a fitted model. Competition Saturation is inverted into an opportunity credit before weighting, so that every term points in the same direction — a design choice that makes the arithmetic auditable on screen. `Validator` centralises input rules and is unit-tested alongside the algorithms.

## 5. Engineering foundations

The Flutter implementation rests on official guidance rather than on a single paper. Flutter's widget framework is the declarative UI toolkit; Material 3 supplies theming, colour roles and components; `go_router` provides the single router graph with an auth redirect and nested detail routes; `sqflite` is the SQLite layer; `shared_preferences` stores only the signed-in user id (`logged_in_user_id`) and an optional demo-mode flag; and `provider` with `ChangeNotifier` carries state changes to the UI. These are cited as living documentation in the reference list [13]–[18]. Their role is architectural rather than algorithmic, but they are what allow the classical logic to remain plain, platform-independent Dart that is directly unit-testable while the surrounding app stays reactive and offline.

## 6. Reference-to-implementation map

| # | Reference / tool | Concept borrowed | Exact application in VentureX | Simplification for the offline demo |
|---|---|---|---|---|
| [1] | Hutto & Gilbert (2014), VADER, ICWSM | Lexicon + rules for short informal text | `SentimentScorer` in the evaluator package; per-review and per-aspect polarity | Reduced lexicon; no emoticons, punctuation emphasis or social slang tuning |
| [2] | Pang & Lee (2008), *Foundations and Trends in IR* | Subjectivity vs polarity; opinion summarisation | Company detail sentiment breakdown; top positive/negative aspects | No trained classifier; rules replace supervised learning |
| [3] | Liu (2012), *Sentiment Analysis and Opinion Mining* | Aspect-level vs overall opinion | `AspectExtractor` + review body scoring; separate star rating | Six fixed aspects; no implicit opinion or sarcasm handling |
| [4] | Schouten, Frasincar & Dekker (2016), ABSA survey **[VERIFY]** | Extract-then-classify ABSA pipeline | Aspect extraction followed by clause-level scoring in `SentimentScorer` | Closed vocabulary; no SVM/neural classifier or co-reference |
| [5] | Manning, Raghavan & Schütze (2008), CUP | Vector space model; cosine similarity | Cosine method on `TfidfSimilarity`, used by `ViabilityEngine` for competitors and pain points | Local corpus only; no inverted index or query engine |
| [6] | Salton & Buckley (1988), *IP&M* | TF-IDF term weighting | `TfidfSimilarity` over seeded company/review text | Static corpus; light normalisation, no stemming or language models |
| [7] | Koren, Bell & Volinsky (2009), *IEEE Computer* | Latent-factor similarity (context only) | Informs why classical similarity was chosen *instead*; no direct code | Not implemented; insufficient interaction data offline |
| [8] | Ricci, Rokach & Shapira (2011), *Springer* | Recommender evaluation mindset | Verdicts framed as testable hypotheses with recommendations | No personalised ranking; no user-item matrix |
| [9] | CB Insights (2021), failure report **[VERIFY]** | Market need and competition as failure causes | Market Demand and Competition Saturation metrics; recommendation text | Fixed literature-derived weights, not fitted to outcome data |
| [10] | Blank & Dorf (2012), *The Startup Owner's Manual* | Customer development | Pain-Point Gap metric; unmet pain points from review text | No interviews or surveys in-app; reviews are the only evidence |
| [11] | Blank (2013), *The Four Steps for the Experiment* | Validate problem before solution | Evaluation flow asks about problem and customer before feasibility | Single-screen form instead of a staged discovery programme |
| [12] | Ries (2011), *The Lean Startup* | Build-measure-learn; validated learning | "Tweak" verdict, recommendations, evaluation saved at evaluate time and compare/share history loop | No analytics telemetry; learning is a local, private activity |
| [13] | Flutter Docs, widget framework | Declarative UI | All screens, `buildVxTheme`, reusable cards/gauge | min SDK 24 compatibility verified; Android target only |
| [14] | Flutter Docs / Material 3 | Theming and components | Indigo/purple brand palette, 16dp spacing grid | Custom brand tokens instead of full dynamic colour |
| [15] | sqflite / path | SQLite with a local file | `AppDatabase`, DAO methods, deterministic seed insertion | Single local database; no migration framework beyond version bump |
| [16] | go_router | Declarative routing and redirects | Bottom-nav shell plus all secondary screens | Dialogs kept local to screens rather than as routes |
| [17] | shared_preferences | Key-value storage | Session user id (`logged_in_user_id`) and demo-mode flag | No cloud sync; no remote configuration |
| [18] | provider / ChangeNotifier | Reactive state | `AppState`, `DirectoryState`, `EvaluationState`, `ReviewState` | No remote streams or background scheduling |

## 7. Synthesis

The literature points to a coherent design: use transparent, rule-based sentiment and aspect extraction because explanations matter more than marginal accuracy in a demo; use TF-IDF and cosine similarity because they are honest retrieval techniques that work on a tiny local corpus; and use entrepreneurship research to choose and justify the scoring dimensions rather than pretending to have learned them. VentureX implements exactly that stack, and its 41 unit tests for `Validator`, `SentimentScorer`, `AspectExtractor`, `TfidfSimilarity` and `ViabilityEngine` exist to keep those classical components deterministic as the UI evolves.

## References

[1] Hutto, C. J., & Gilbert, E. (2014). VADER: A Parsimonious Rule-based Model for Sentiment Analysis of Social Media Text. *Proceedings of the International AAAI Conference on Web and Social Media (ICWSM)*, 8(1), 216–225.

[2] Pang, B., & Lee, L. (2008). Opinion Mining and Sentiment Analysis. *Foundations and Trends in Information Retrieval*, 2(1–2), 1–135.

[3] Liu, B. (2012). *Sentiment Analysis and Opinion Mining*. Synthesis Lectures on Human Language Technologies. Morgan & Claypool Publishers.

[4] Schouten, K., Frasincar, F., & Dekker, R. (2016). A survey of aspect-based sentiment analysis classification. In *Web Information Systems Engineering – WISE 2016*, Lecture Notes in Computer Science. Springer. **VERIFY BEFORE SUBMITTING** — confirm volume, pages and exact title.

[5] Manning, C. D., Raghavan, P., & Schütze, H. (2008). *Introduction to Information Retrieval*. Cambridge University Press.

[6] Salton, G., & Buckley, C. (1988). Term-weighting approaches in automatic text retrieval. *Information Processing & Management*, 24(5), 513–523.

[7] Koren, Y., Bell, R., & Volinsky, C. (2009). Matrix Factorization Techniques for Recommender Systems. *IEEE Computer*, 42(8), 30–37.

[8] Ricci, F., Rokach, L., & Shapira, B. (Eds.) (2011). *Recommender Systems Handbook*. Springer.

[9] CB Insights (2021). *The Top 12 Reasons Startups Fail* [Research report]. **VERIFY BEFORE SUBMITTING** — the 2021 edition is also titled *The Top 20 Reasons Startups Fail*; confirm the intended edition. https://www.cbinsights.com/research/

[10] Blank, S., & Dorf, B. (2012). *The Startup Owner's Manual: The Step-by-Step Guide for Building a Great Company*. K&S Ranch.

[11] Blank, S. (2013). *The Four Steps for the Experiment: How to Build a Successful Startup* (2nd ed.). K&S Ranch.

[12] Ries, E. (2011). *The Lean Startup: How Today's Entrepreneurs Use Continuous Innovation to Create Radically Successful Businesses*. Crown Publishing.

[13] Android Developers. *Jetpack Compose*. https://developer.android.com/jetpack/compose

[14] Android Developers. *Material 3 in Compose*. https://developer.android.com/jetpack/compose/designsystems/material3

[15] Android Developers. *Room persistence library*. https://developer.android.com/training/data-storage/room

[16] Android Developers. *Navigation Compose*. https://developer.android.com/jetpack/compose/navigation

[17] Android Developers. *DataStore*. https://developer.android.com/topic/libraries/architecture/datastore

[18] Android Developers. *Kotlin flows on Android*. https://developer.android.com/kotlin/flow
