# VentureX — Navigation map (Flutter / go_router)

## Route graph

| Path | Screen | Notes |
|---|---|---|
| `/splash` | `SplashScreen` | Branded splash; after ~1.1 s goes to `/` or `/login` |
| `/login` | `AuthScreen(false)` | Demo-account fill button |
| `/register` | `AuthScreen(true)` | Local account creation |
| `/` | `DashboardScreen` | Home tab inside `MainShell` |
| `/companies` | `CompaniesScreen` | Directory tab; FAB → `/add-company` |
| `/companies/:companyId` | `CompanyDetailScreen` | Reviews, aspects, write/edit review |
| `/companies/:companyId/reviews/:reviewId` | `ReviewEditorScreen` | `reviewId = 0` means create |
| `/add-company` | `AddCompanyScreen` | Validated form |
| `/evaluate` | `EvaluateScreen` | Idea form + demo fill |
| `/result/:evaluationId` | `ResultScreen` | Gauge, breakdown, share |
| `/idea/:evaluationId` | `IdeaDetailScreen` | Full saved inputs and scores |
| `/history` | `HistoryScreen` | List, delete, compare selection |
| `/compare/:firstId/:secondId` | `CompareScreen` | Side-by-side comparison |
| `/profile` | `ProfileScreen` | Demo actions, explainability, logout |

## Auth redirect

`buildRouter(AppState)` sets `refreshListenable: app`. The redirect:

1. keeps uninitialised sessions on `/splash`;
2. sends signed-out users to `/login`;
3. sends signed-in users away from `/login` and `/register` to `/`;
4. leaves `/splash` to its own timer so the splash is always visible briefly.

## Bottom navigation

`MainShell` hosts five destinations: Home, Companies, Evaluate, History, Profile. Nested detail screens reuse the shell's selected tab where appropriate; result/compare screens keep History highlighted.
