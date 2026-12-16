# VentureX — Navigation map (Flutter / go_router)

## Route graph

| Path | Screen | Notes |
|---|---|---|
| `/splash` | `SplashScreen` | Branded reveal held until initialization succeeds, then a finite ~1.1 s timer routes to `/`, `/onboarding` or `/login`; failed opens show **Retry** |
| `/onboarding` | `OnboardingScreen` | Three-page first-run story; completes once then opens `/login` |
| `/login` | `AuthScreen(false)` | Email/password sign-in; missing Supabase configuration shows a setup-required state |
| `/register` | `AuthScreen(true)` | Supabase account creation with role, location and password confirmation |
| `/` | `DashboardScreen` | Home tab inside `MainShell`; metrics, charts, watchlist, latest feedback |
| `/discover` | `DiscoveryScreen` | Cloud discovery with search, categories and idea rails |
| `/startups/:id` | `StartupDetailScreen` | Idea detail, reviews and role-gated feedback action |
| `/startups/:id/review` | `StartupReviewScreen` | Reviewer-only structured feedback form |
| `/publish` | `PublishIdeaScreen` | Entrepreneur-only three-step publish form with market area |
| `/creator` | `CreatorDashboardScreen` | Entrepreneur-only published ideas and feedback |
| `/reviewer` | `ReviewerDashboardScreen` | Reviewer-only submitted feedback workspace |
| `/areas` | `AreaAnalysisScreen` | Normalized geographic filters, distribution and two-area comparison |
| `/companies` | `CompaniesScreen` | Directory tab; FAB → `/add-company`; filter sheet and FTS search |
| `/companies/:companyId` | `CompanyDetailScreen` | Reviews, aspects, bookmark toggle, write/edit review |
| `/companies/:companyId/reviews/:reviewId` | `ReviewEditorScreen` | `reviewId = 0` means create |
| `/add-company` | `AddCompanyScreen` | Validated form inside the shell |
| `/evaluate` | `EvaluateScreen` | Idea form, sample benchmark, live what-if lab |
| `/result/:evaluationId` | `ResultScreen` | Gauge, radar, confidence, themes, PDF/text share |
| `/idea/:evaluationId` | `IdeaDetailScreen` | Full saved inputs and scores |
| `/history` | `HistoryScreen` | List, delete/undo, compare selection |
| `/compare/:firstId/:secondId` | `CompareScreen` | Side-by-side cards, overlaid radar, factor bars |
| `/profile` | `ProfileScreen` | Role-aware workspace menu, theme, dynamic colour, biometrics, logout |

Paths are exposed as typed route objects in `lib/core/typed_routes.dart` and mirrored as `VxRoutes` string constants for compatibility.

## Auth redirect

`buildRouter(AppState, settings: SettingsStore)` merges `app` and `settings.settingsListenable` into `refreshListenable`, so signing in and finishing onboarding both re-evaluate redirects immediately. The redirect:

1. keeps uninitialised sessions on `/splash`;
2. allows `/onboarding` for first-run signed-out users;
3. sends signed-out users to `/login`;
4. sends signed-in users away from `/login`, `/register` and `/onboarding` to `/`;
5. redirects Reviewers away from entrepreneur-only routes (`/publish`, `/creator`,
   `/evaluate`, `/dashboard`, `/add-company`, `/feedback`) and redirects
   Entrepreneurs away from `/reviewer` and review forms;
6. leaves `/splash` in place until `app.initialized` is true; the splash starts its own finite hold then, and never routes from the error latch.

## Adaptive shell

`MainShell` hosts five destinations: Home, Companies, Evaluate, History, Profile. Phones get a persistent workspace app bar plus a floating rounded bottom bar. Widths ≥840dp get a navigation rail, a constrained content column and a contextual workspace pane. Nested detail screens reuse the selected tab where appropriate; result/compare screens keep History highlighted. `PopScope` centralises predictive-back behaviour with `canPop: true`, so detail screens pop to their parent instead of teleporting to Home.
