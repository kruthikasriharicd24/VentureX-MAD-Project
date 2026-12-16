# Testing

## Automated checks
Run from the project root:

```powershell
dart format .
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
flutter build web --no-pub
```

## Focused suites
- Auth/config/roles: `test/widget_auth_test.dart`, `test/validator_test.dart`,
  `test/config_validation_test.dart`
- Evaluator/scoring: `test/viability_test.dart`, `test/viability_v2_test.dart`,
  `test/demo_evaluation_test.dart`
- Seed contract: `test/seed_sentiment_compat_test.dart`,
  `test/seed_hash_compat_test.dart`
- Reviews/sentiment: `test/sentiment_test.dart`,
  `test/widget_review_validation_test.dart`
- UI/regression: `test/ui_interaction_regression_test.dart`, `test/widget_test.dart`

## Synthetic review contract
Local checks:
- `SeedData.verifyPreview()` must report every company within 100–150 reviews,
  unique reviewers and zero sentiment/label mismatches.
- `SeedData.seed`/`SeedData.verify` must do the same against SQLite and repair an
  older six-review install without touching user-authored rows.

Supabase checks:
```sql
-- per-idea volume (expect 100-150 for every synthetic idea)
select i.title, count(r.id) as synthetic_reviews
from public.startup_ideas i
left join public.reviews r on r.idea_id = i.id and r.is_synthetic
where i.is_synthetic
group by i.id, i.title
order by synthetic_reviews asc;
```
Then run `supabase/verification/verify_synthetic_reviews.sql`; it raises an
exception on any violation and writes nothing.

## Manual end-to-end (Supabase configured)
1. Register an Entrepreneur with role, country, state and city; confirm email if enabled; sign in.
2. Register a Reviewer in a second session; confirm reviewer routes and
   entrepreneur-only routes behave correctly.
3. Entrepreneur publishes an idea with market area and optional image.
4. Reviewer submits structured feedback; rating/review count updates.
5. Save the idea; the owner receives a notification.
6. Open **Market areas**, filter by country/state/city and compare two areas.
7. Restart the app; session persists; sign out works.
8. Remove the configuration or simulate a network failure; confirm a professional
   error/setup state with retry and no fake success.

## Current session status
- Exact command output is recorded in `docs/progress/IMPLEMENTATION_LOG.md`.
- Live Supabase E2E and SQL verification are blocked until a project URL,
  publishable key and Auth settings are provided.
