# VentureX Supabase setup

VentureX is online-first but fails honest: without build-time credentials it opens a clearly labelled **Local demo workspace**. It never pretends that local writes reached Supabase.

Security rules:

- Use the **Project URL** and **publishable / anon key** in the Flutter client.
- **Never** put the `service_role` key in Dart, assets, `.env`, screenshots or CI logs.
- Every table has RLS. `service_role` is only for applying SQL outside the app.

## 1. Create the project

1. Create a Supabase project.
2. Go to **Authentication → Providers → Email** and enable email/password sign-in. Disable email confirmation only for quick local testing; if you leave it on, registration returns “check your email” and the user signs in after confirming.
3. Go to **Authentication → URL Configuration** and add:
   - **Site URL**: your web build origin (`http://localhost:PORT` while developing).
   - **Redirect URLs**: `com.venturex.app://auth-callback` (Android custom scheme) and your web origin if you build for the web.
4. Copy:
   - **Project URL**: `https://<ref>.supabase.co`
   - **Publishable key** (called `anon key` in older dashboards): `sb_publishable_...` or `eyJ...`

## 2. Apply the schema

In **SQL Editor**, paste and run the migrations in order:

1. `supabase/migrations/0001_initial.sql`
2. `supabase/migrations/0002_profile_lifecycle.sql`

Then optionally run `supabase/seed.sql`.

The migration creates:

- `profiles`, `startup_categories`, `startup_ideas`, `reviews`, `review_ratings`, `saved_ideas`, `notifications`, `idea_evaluations`
- owner/published RLS policies, one-review-per-user constraint and a self-review trigger
- `idea-images` Storage bucket with owner-scoped insert/delete
- notification trigger on new reviews
- Realtime publication for ideas, reviews, saves and notifications

`0002_profile_lifecycle.sql` adds the profile lifecycle guarantees:

- a `profiles.updated_at` trigger so the “profile updated” timestamp is server-authored;
- an insert policy for the signed-in user's own row (fallback for accounts created before the trigger);
- a backfill for existing `auth.users` that have no profile row yet.

`seed.sql` creates only the seven categories. Register the first account from the app or from **Authentication → Users**. It deliberately inserts no ideas, reviews or known demo password.

### Accounts, profiles and RLS

- Passwords are handled only by Supabase Auth. The Flutter client never stores a
  plaintext password or a service-role key; `app_metadata` and the `service_role`
  secret stay in the Supabase dashboard.
- `public.profiles` holds `id` (the `auth.users` UUID), `display_name` (the full
  name), optional `avatar_url` / `bio`, `created_at` and `updated_at`.
- Email, the account creation timestamp and the user id come from the recoverable
  Supabase session, so email is never copied into the publicly readable profile
  table. Signed-in founders can read all profiles but update only their own row.
- Registration, login, logout, token refresh and password recovery all run
  through `AppState`, which mirrors the Supabase session into the existing UI.
  Sessions are persisted by `supabase_flutter` and restored on launch.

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

## 7. Auth verification

1. **Register**: open the app, choose **Create account**, enter a full name, email,
   password and the same password again. A mismatch is rejected inline before any
   request is sent.
2. **Confirm the profile**: in **Table Editor → profiles**, the new row uses the
   `auth.users` id and the full name supplied at registration.
3. **Session persistence**: close and reopen the app. The dashboard opens directly
   while the Supabase session is valid; token refresh happens automatically.
4. **Profile edit**: open **Profile → Account → Edit**, change the full name and
   save. The `profiles` row and `auth.users.raw_user_meta_data.display_name` both
   update, and **Profile updated** shows the server timestamp.
5. **Logout**: **Profile → Log out** clears the Supabase session and returns to
   the sign-in screen.
6. **Password recovery**: choose **Forgot password?**, submit the account email,
   open the link on the same device, and set a new password on the recovery
   screen. The link only works when `com.venturex.app://auth-callback` is listed in
   **Authentication → URL Configuration**.
