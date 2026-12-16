# Security

## Secrets / credentials
- Flutter uses only `SUPABASE_URL` and the publishable/anon key, injected with
  `--dart-define` or `--dart-define-from-file=dart_defines.local.json`.
- `dart_defines.local.json` and `*.local.json` are gitignored;
  `dart_defines.example.json` is the only committed template and contains no
  credential.
- `VxConfig` rejects `sb_secret_...` keys and JWTs whose `role` is
  `service_role` before `Supabase.initialize` runs, so a secret key cannot be
  shipped by mistake.
- Never commit service-role keys, private keys or user passwords.
- `.gitignore` excludes `.env*` and sensitive key/cert files.
- Synthetic demo identities have no password and use the reserved `.invalid`
  email TLD; they are for demo/staging only.

## Auth
- Supabase Auth handles password hashing, confirmation, recovery and tokens.
- Sessions persist through `supabase_flutter`; no plaintext password is stored.
- Registration requires name, email, password confirmation, role and location.
- Email confirmation and reset links depend on project Auth settings and the
  configured redirect URLs.

## Authorization
- RLS is enabled on every public table.
- `current_profile_role()`, `is_entrepreneur()` and `is_reviewer()` are
  `security definer` helpers with execute granted only to `authenticated`.
- Entrepreneurs: publish/update/delete own ideas, own evaluator history.
- Reviewers: submit/update/delete own reviews only.
- Idea and evaluator writes are rejected for reviewers at the policy layer; review
  writes are rejected for entrepreneurs; the app also guards routes, but the
  database remains the authority.
- `guard_profile_update` blocks role/id changes; registration trigger upserts are
  allowed when `auth.uid()` is null.
- Self-reviews and duplicate reviews per reviewer/idea are blocked.
- Synthetic reviews are flagged and excluded from founder notifications.

## Data protection
- HTTPS Supabase endpoints only.
- Input validated client-side and constrained in the database.
- Images restricted to `idea-images/<user-id>/...` by RLS.
- Geographic analysis only reports values derived from stored ideas/reviews; it
  never fabricates external market size.

## Operational controls
- Rotate anon keys only through the Supabase dashboard.
- Use least-privilege keys in the client; service-role stays server-side.
- Review RLS with two real accounts (Entrepreneur + Reviewer) before release.
- Keep backups/PITR enabled for persistent project data.
