# VentureX Supabase setup

VentureX is Supabase-authoritative. Auth, ideas, reviews, saves, notifications,
analytics and evaluator history all live in Supabase. Without build-time
credentials the app shows a professional **setup required** state with retry —
it never writes to a fake local workspace.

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
3. `supabase/migrations/0003_profiles_roles_location.sql`
4. `supabase/migrations/0004_role_authorization.sql`
5. `supabase/migrations/0005_synthetic_data.sql`

Then run the taxonomy seed:

6. `supabase/seed.sql` (the seven category slugs used by the publish form)

Finally, optionally, the synthetic demonstration catalogue:

7. `supabase/seed_synthetic_catalogue.sql`
8. `supabase/verification/verify_synthetic_reviews.sql`

The migrations create:

- `profiles`, `startup_categories`, `startup_ideas`, `reviews`, `review_ratings`, `saved_ideas`, `notifications`, `idea_evaluations`
- owner/published RLS policies, one-review-per-user constraint and a self-review trigger
- `idea-images` Storage bucket with owner-scoped insert/delete
- notification triggers on new reviews and saves
- Realtime publication for ideas, reviews, saves and notifications

`0002_profile_lifecycle.sql` adds the profile lifecycle guarantees:

- a `profiles.updated_at` trigger so the “profile updated” timestamp is server-authored;
- an insert policy for the signed-in user's own row (fallback for accounts created before the trigger);
- a backfill for existing `auth.users` that have no profile row yet.

`0003_profiles_roles_location.sql` adds the registration contract:

- `profiles.role` (`entrepreneur` or `reviewer`, immutable after registration);
- `profiles.country`, `state_region`, `city` and `phone`;
- a profile-update guard and role-aware sign-up trigger.

`0004_role_authorization.sql` makes the database the final authority:

- `current_profile_role()`, `is_entrepreneur()` and `is_reviewer()`;
- entrepreneurs publish/manage their own ideas and evaluator history;
- reviewers submit/update/delete their own reviews;
- a reviewer-role trigger for privileged connections;
- save notifications that skip self-saves.

`0005_synthetic_data.sql` adds:

- `startup_ideas.country`, `state_region`, `city` used by the Flutter publish
  form and geographic analysis (this closes a schema gap in earlier migrations);
- `is_synthetic` flags on ideas, profiles and reviews;
- location and synthetic indexes;
- a review-notification trigger that ignores synthetic feedback.

### Synthetic catalogue (demo/staging only)

`supabase/seed_synthetic_catalogue.sql` creates deterministic data:

- 25 synthetic founders (Entrepreneur role) and 25 published ideas with
  country/state/city evidence;
- 150 synthetic reviewers (Reviewer role, no password);
- 100–150 synthetic reviews per idea, each by a distinct reviewer, labelled
  `is_synthetic = true`.

The accounts use the reserved `.invalid` email TLD and have a null password, so
they cannot sign in. Run this against demo or staging projects, never a
production project with real users. The seed is idempotent; re-running it
updates locations and inserts only missing reviews.

`supabase/verification/verify_synthetic_reviews.sql` raises an exception unless
every synthetic idea has 100–150 synthetic reviews, no duplicate
idea/reviewer pairs exist, and all synthetic ideas/reviews carry the correct
role and label. It writes nothing.

### Accounts, profiles and RLS

- Passwords are handled only by Supabase Auth. The Flutter client never stores a
  plaintext password or a service-role key; `app_metadata` and the `service_role`
  secret stay in the Supabase dashboard.
- `public.profiles` holds `id` (the `auth.users` UUID), `display_name`, role,
  location, optional `avatar_url` / `bio`, `created_at` and `updated_at`.
- Email, the account creation timestamp and the user id come from the recoverable
  Supabase session, so email is never copied into the publicly readable profile
  table. Signed-in users can read all profiles but update only their own row.
- Registration, login, logout, token refresh and password recovery all run
  through `AppState`, which mirrors the Supabase session into the existing UI.
  Sessions are persisted by `supabase_flutter` and restored on launch.

## 3. Build and run with credentials

Recommended local flow — a gitignored defines file:

```powershell
Copy-Item dart_defines.example.json dart_defines.local.json
# Edit dart_defines.local.json:
#   SUPABASE_URL        = https://<ref>.supabase.co
#   SUPABASE_ANON_KEY   = sb_publishable_...  (or the legacy eyJ... anon key)
flutter pub get
flutter run --dart-define-from-file=dart_defines.local.json
```

`dart_defines.local.json` and `*.local.json` are excluded by `.gitignore`, so the
key never reaches source control. `dart_defines.example.json` is the committed,
credential-free template.

The existing project URL can therefore stay in the file and only the key changes.
A helper stores the key with hidden input (it never echoes the value and refuses
secret/`service_role` keys):

```powershell
.\tool\set_supabase_key.ps1
# paste the publishable key at the hidden prompt
```

Then launch with the command above. `--dart-define` values are compile-time
constants, so a full restart is required after changing the file (hot reload is
not enough).

Equivalent environment-variable flow:

```powershell
$env:SUPABASE_URL = "https://YOUR_REF.supabase.co"
$env:SUPABASE_ANON_KEY = "YOUR_PUBLISHABLE_OR_ANON_KEY"
flutter run --dart-define=SUPABASE_URL=$env:SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$env:SUPABASE_ANON_KEY
```

Debug APK / web:

```powershell
flutter build apk --debug --dart-define-from-file=dart_defines.local.json
flutter build web --dart-define-from-file=dart_defines.local.json
```

### Configuration validation

`VxConfig` validates the values before `SupabaseService` calls
`Supabase.initialize`:

- `SUPABASE_URL` must be an `https://<ref>.supabase.co` project URL
  (`http://localhost` / `http://127.0.0.1` is allowed for local Supabase).
- `SUPABASE_ANON_KEY` must be a publishable key (`sb_publishable_...`) or a
  legacy anon JWT (`eyJ...`).
- `sb_secret_...` keys and JWTs whose `role` is `service_role` are rejected
  outright.

Any problem opens a **setup required** screen naming the exact issue, with no
silent offline fallback. Cloud-backed screens show the eyebrow **Supabase
connected** only when validation passes; otherwise they show **Supabase setup
required**.

## 4. First cloud verification

1. Register an Entrepreneur account with a country, state and city.
2. Open **Publish your idea**, complete the three steps and publish. The market
   area step writes country/state/city to `startup_ideas`.
3. Confirm the idea appears in Home → Recently published.
4. Register a second account as a **Reviewer**, open the idea and submit
   structured feedback. Founder-only routes redirect away from reviewer
   sessions, and the database rejects the action even if the UI is bypassed.
5. Confirm the founder receives a `review` notification and the creator
   dashboard metrics change.
6. Save the idea from the reviewer account and confirm the save count changes.
7. Open **Market areas** and confirm the published location appears, filters
   work, and two-area comparison shows `Unavailable` for metrics with no
   evidence.

## 5. Storage

The publish form uploads optional images to `idea-images/<user-id>/<uuid>`. Reads are public to authenticated users; writes and deletes are restricted to the owner folder by RLS. Remote images are cached locally by `cached_network_image`.

## 6. Realtime

The discovery state subscribes to `startup_ideas`, `reviews`, `saved_ideas` and `notifications`. Because the client uses the anon key, Realtime still applies the same RLS policies as REST. No row becomes visible just because a channel is open.

## 7. Auth verification

1. **Register**: open the app, choose **Create account**, enter a full name, email,
   password, confirm the password, choose a role and a location. A mismatch is
   rejected inline before any request is sent.
2. **Confirm the profile**: in **Table Editor → profiles**, the new row uses the
   `auth.users` id, the selected role and the supplied location.
3. **Session persistence**: close and reopen the app. The dashboard opens directly
   while the Supabase session is valid; token refresh happens automatically.
4. **Profile edit**: open **Profile → Account → Edit**, change the full name and
   location, then save. The `profiles` row and
   `auth.users.raw_user_meta_data.display_name` both update, and **Profile
   updated** shows the server timestamp.
5. **Role immutability**: changing `role` fails in the app and is rejected by the
   `guard_profile_update` trigger even for a crafted REST request.
6. **Logout**: **Profile → Log out** clears the Supabase session and returns to
   the sign-in screen.
7. **Password recovery**: choose **Forgot password?**, submit the account email,
   open the link on the same device, and set a new password on the recovery
   screen. The link only works when `com.venturex.app://auth-callback` is listed in
   **Authentication → URL Configuration**.
