# Deployment

## Prerequisites
- Flutter SDK (project tested with Flutter 3.50.x / Dart 3.14.x)
- Supabase project (URL + publishable/anon key)
- Android SDK for APK; Chrome for web

## Supabase setup
1. Create the Supabase project and enable the Email provider.
2. Apply migrations in order:
   - `supabase/migrations/0001_initial.sql`
   - `supabase/migrations/0002_profile_lifecycle.sql`
   - `supabase/migrations/0003_profiles_roles_location.sql`
   - `supabase/migrations/0004_role_authorization.sql`
   - `supabase/migrations/0005_synthetic_data.sql`
3. Run `supabase/seed.sql` for the category taxonomy.
4. Optional demo/staging data:
   - `supabase/seed_synthetic_catalogue.sql`
   - `supabase/verification/verify_synthetic_reviews.sql`
5. Auth settings:
   - Configure confirmation/reset redirect URLs (`com.venturex.app://auth-callback`
     for mobile, the web origin for web).
6. Storage: confirm the `idea-images` bucket and policies exist.
7. Realtime: confirm the published tables are in the `supabase_realtime`
   publication.

## Run
Recommended: copy the template, fill the values locally, then build with the
gitignored file.
```powershell
Copy-Item dart_defines.example.json dart_defines.local.json
# edit SUPABASE_URL + SUPABASE_ANON_KEY locally
flutter pub get
flutter run --dart-define-from-file=dart_defines.local.json
```

Equivalent explicit form:
```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

## Build
```powershell
flutter build apk --debug --dart-define-from-file=dart_defines.local.json
flutter build web --dart-define-from-file=dart_defines.local.json
```

## Quality gates
```powershell
dart format .
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
flutter build web --no-pub
```

## Production notes
- Do not ship the service-role key.
- Enable backups/PITR in Supabase.
- Verify RLS with two real accounts (Entrepreneur + Reviewer).
- Run the synthetic review verification SQL before any demo.
- Do not seed the synthetic catalogue into a production project that contains
  real users unless the demo data is explicitly desired.
