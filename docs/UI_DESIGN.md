# VentureX — UI design system

VentureX uses a hand-built Material 3 design system in `lib/core/designsystem/`. It is deliberately dependency-free: every component is Flutter/Dart, every chart is `CustomPainter`, and no font, image or network asset is downloaded.

## Foundations

- **Tokens** (`tokens.dart`) — spacing, touch targets, content width, semantic colors, verdict/sentiment color mapping, and a type scale that respects the user's 200% font setting.
- **Shapes** (`shapes.dart`) — shared radius language, soft/lifted shadows, tonal/outlined/accent surfaces.
- **Motion** (`motion.dart`) — short durations, bounded entrances, staggered cards, animated page switches, and one-shot haptic verdict reveals. Stagger delays are baked into a single finite `Interval`, so no timers can outlive a screen and screenshots/widget tests settle deterministically.
- **Typography** — Roboto with platform fallbacks; no bundled font because no offline-licensed asset is available in the project. The default scale is tuned for dense evidence without clamping text scaling.

## Components

| Component | Purpose |
|---|---|
| `VxHero` | Gradient hero/banner for dashboard, auth, evaluate, result and profile |
| `VxTonalCard` | Tonal/glassy card with optional tap target |
| `VxSectionHeader`, `VxMetricTile` | Consistent section rhythm and headline metrics |
| `VxAnimatedCounter`, `VxScoreBar` | Bounded score reveals and weighted component bars |
| `VxSparkline`, `VxRadarChart`, `VxAspectHeatmap` | Offline `CustomPainter` charts for trends, comparisons and aspect signals |
| `VxSentimentPill`, `VxAspectChip`, `VxRatingBar` | Sentiment/aspect/rating language |
| `VxShimmer`, `VxEmptyState`, `VxErrorState` | Finite loading and illustrated feedback states |
| `VxFilterSheet`, `VxSwipeToDelete`, `VxRefreshable` | Filtering, destructive actions with undo, pull-to-refresh |
| `VxPrimaryButton`, `VxSearchField`, `VxSegmented`, `VxStepProgress` | Accessible inputs with 48dp targets |

The older `lib/ui/widgets/design.dart` API is retained as a compatibility façade so existing screens and widget tests keep their exact labels and constructors. Internally it delegates to the new components.

## Adaptive shell

`MainShell` uses bottom navigation on phones. At widths ≥840dp it switches to a navigation rail, constrains content to a readable maximum width, and shows a contextual workspace pane with live local counts. Predictive back is handled once by `PopScope`.

## First run

A three-page animated onboarding story (`/onboarding`) explains Discover → Evaluate → Decide, then saves `settings.onboarding_complete` and opens `/login`. Returning users skip it. The splash uses a finite reveal line instead of a looping spinner.

## Themes and accessibility

- Light and dark themes are generated from one `ColorScheme`; Material You dynamic color is available from Profile on Android 12+.
- Semantic colors distinguish positive/mixed/negative signals in both themes.
- All primary actions and icon buttons have at least 48dp touch targets.
- `Semantics` labels are attached to charts, scores, progress and state illustrations for TalkBack.
- Text uses relative theme styles and no fixed-height text containers, so 200% font scaling remains usable.

## Phase 4 additions

- Result screens now share a styled on-device PDF (hero verdict, score bars, formula, inputs, recommendations, competitors, themes, sensitivity and pain points) with the original text report as fallback.
- Compare renders both ideas on one radar; `VxCompare` inverts competition saturation so a larger polygon always means a stronger opportunity.
- Company detail has a bookmark action and Home has a Watchlist section with stable keys and quick removal.
- Dashboard uses `context.select` over a cached `DashboardData`; watchlist changes rebuild only the affected list, not the whole app.

## Input and navigation hardening

- Every form field exposes `onSubmitted` and advances focus with `TextInputAction.next`; the last field submits. No form traps the keyboard on a dead action.
- Auth, add-company, review, profile and evaluator submissions show inline errors, disable the submit button while awaited, and always clear the loading latch in a `try/catch`.
- Sample benchmark hydration prefills the evaluator fields from persisted settings, and the what-if panel labels its live projection separately from the saved baseline.
- `MainShell` keeps a persistent workspace app bar and a floating rounded navigation bar; `PopScope` is transparent so system back pops detail screens instead of teleporting to Home.
- First-launch work runs in SQLite transactions with multi-row/chunked inserts; all reads inside them use the transaction executor, so the outer connection never reports a lock. Seed password hashes and review sentiment are pre-computed at build time; the synthetic catalogue writes 100–150 labelled reviews per company in batches.
- The branded splash paints first, then holds routing until `AppState.initialize()` finishes. A failed local open shows an inline message with **Retry**, and concurrent retries share one future.
- WorkManager is registered only after initialization completes and checks a workspace-ready flag; queued tasks from older installs cannot open SQLite during startup.

## Roles, cloud and market signals

- `VxHero`, `VxTonalCard`, `VxMetricTile`, `VxSectionHeader`, `VxEmptyState` and `VxErrorState` carry the same rhythm on Home, the reviewer workspace (`/reviewer`), startup detail and geographic analysis (`/areas`), so role-specific screens do not fork the visual language.
- Cloud screens use the shared setup-required and error states; missing Supabase configuration never renders a fake workspace.
- Synthetic reviews are labelled inline with `VxSentimentPill` on both the local company detail and the cloud startup detail.
- Geographic filters use the standard outlined dropdown field with 48dp targets and truncation-safe labels; comparisons explicitly render **Unavailable** instead of `0` when evidence is missing.
- The design reference (`design_references/Give Everyday Money a Modern Home with Free Wallet App UI Kits.jpg`) informs the pill language, rounded tonal surfaces, metric tiles and single-accent palette; the light/dark editorial themes remain the approved VentureX palette.
