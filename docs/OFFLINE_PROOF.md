# Network and data boundary

VentureX is online-first and Supabase-authoritative. The old “offline-only”
guarantee no longer applies: the app requires a configured Supabase project for
accounts and persistent data.

## What is local
- The explainable evaluator runs entirely on the device.
- Sentiment, aspects, TF-IDF/BM25, clustering, scoring, projections and PDF
  generation make no network call.
- SQLite (`venturex_flutter.db`) caches the bundled synthetic benchmark and
  evaluator data. It is not an auth or authoritative-data backend.
- `shared_preferences` stores typed settings and the watchlist.
- Secure session storage keeps the persisted Supabase session token.

## What is remote
- Supabase Auth, Postgres (profiles, ideas, reviews, saves, notifications,
  evaluations), Storage and Realtime.
- Only the project URL and publishable/anon key are injected at build time.
- The `service_role` key is never present in Dart, assets or CI logs.

## Failure behaviour
- Missing/malformed configuration: labelled setup-required screen with retry.
- Network or PostgREST failure: typed error with retry; no fake local success.
- RLS rejection: the cloud call fails and the UI shows the server error.

## Evidence
- `lib/core/supabase_service.dart` builds the single client from `--dart-define`
  values and never reads a service key.
- `lib/data/backend.dart` requires a configured client for every data operation.
- `docs/SECURITY.md` and `docs/SUPABASE_SETUP.md` describe the credential and RLS
  contract.
- `flutter analyze --no-pub` / `flutter test --no-pub` results are recorded in
  `docs/progress/IMPLEMENTATION_LOG.md`.
