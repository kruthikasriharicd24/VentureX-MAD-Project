# VentureX Supabase setup

VentureX is online-first but fails honest: without build-time credentials it opens a clearly labelled **Local demo workspace**. It never pretends that local writes reached Supabase.

Security rules:

- Use the **Project URL** and **publishable / anon key** in the Flutter client.
- **Never** put the `service_role` key in Dart, assets, `.env`, screenshots or CI logs.
- Every table has RLS. `service_role` is only for applying SQL outside the app.

## 1. Create the project

1. Create a Supabase project.
2. Go to **Authentication → Providers → Email** and enable email/password sign-in. Disable email confirmation only for quick local testing; if you leave it on, registration returns “check your email” and the user signs in after confirming.
3. Copy:
   - **Project URL**: `https://<ref>.supabase.co`
   - **Publishable key** (called `anon key` in older dashboards): `sb_publishable_...` or `eyJ...`

## 2. Apply the schema

In **SQL Editor**, paste and run `supabase/migrations/0001_initial.sql`. Then optionally run `supabase/seed.sql`.

The migration creates:

- `profiles`, `startup_categories`, `startup_ideas`, `reviews`, `review_ratings`, `saved_ideas`, `notifications`, `idea_evaluations`
- owner/published RLS policies, one-review-per-user constraint and a self-review trigger
- `idea-images` Storage bucket with owner-scoped insert/delete
- notification trigger on new reviews
- Realtime publication for ideas, reviews, saves and notifications

`seed.sql` creates only the seven categories. Register the first account from the app or from **Authentication → Users**. It deliberately inserts no ideas, reviews or known demo password.

## 3. Build and run with credentials

PowerShell example:

```powershell
$env:SUPABASE_URL = "https://YOUR_REF.supabase.co"
$env:SUPABASE_ANON_KEY = "YOUR_PUBLISHABLE_OR_ANON_KEY"

flutter pub get
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=$env:SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$env:SUPABASE_ANON_KEY
```

Release/debug APK:

```powershell
flutter build apk --debug `
  --dart-define=SUPABASE_URL=$env:SUPABASE_URL `
  --dart-define=SUPABASE_ANON_KEY=$env:SUPABASE_ANON_KEY
```

If either value is missing or malformed, the app stays in labelled demo mode. Check the Home hero eyebrow: it reads **Cloud workspace** only when both values were injected successfully.

## 4. First cloud verification

1. Register a new account (or create one in Supabase Authentication first).
2. Open **Publish your idea**, complete the three steps and publish.
3. Confirm the idea appears in Home → Recently published.
4. Sign in with a second account and submit structured feedback.
5. Confirm the founder receives a `review` notification and the creator dashboard metrics change.
6. Save the idea from the second account and confirm the save count changes.

## 5. Storage

The publish form uploads optional images to `idea-images/<user-id>/<uuid>`. Reads are public to authenticated users; writes and deletes are restricted to the owner folder by RLS. Remote images are cached locally by `cached_network_image`.

## 6. Realtime

The discovery state subscribes to `startup_ideas`, `reviews`, `saved_ideas` and `notifications`. Because the client uses the anon key, Realtime still applies the same RLS policies as REST. No row becomes visible just because a channel is open.
