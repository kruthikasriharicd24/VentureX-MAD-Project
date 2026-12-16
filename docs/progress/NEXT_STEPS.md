# Next Steps

## Immediate
1. Add the publishable key to the gitignored `dart_defines.local.json`
   (`SUPABASE_URL` is already set to `https://jhrnlwxkpgbclnnwdobx.supabase.co`),
   then run with `--dart-define-from-file=dart_defines.local.json`.
2. Only after explicit approval, apply the schema (not applied automatically):
   - `0001` → `0005` migrations;
   - `supabase/seed.sql`;
   - optionally `supabase/seed_synthetic_catalogue.sql`;
   - run `supabase/verification/verify_synthetic_reviews.sql` and record output.
3. Run live E2E with one Entrepreneur and one Reviewer account:
   - registration role/location, route guards, publish with market area;
   - review submission, save notification, creator analytics;
   - geographic filters and two-area comparison;
   - missing-configuration and network-failure states.
4. Confirm project Auth settings: email confirmation, recovery redirect
   (`com.venturex.app://auth-callback`), Site URL/redirect URLs.
5. Confirm Storage bucket, Realtime publication and backup/PITR settings.

## Follow-up
6. Device QA on a physical Android device (no device attached in this session).
7. Consider pagination/virtualization for very large review lists in the reviewer
   workspace and startup detail once real data volume grows.
8. If the synthetic catalogue is used for demos, keep it out of production
   projects or clearly separate demo/staging from production.
9. Optional: add reporter-style screenshots for the new reviewer workspace and
   geographic analysis to `docs/screenshots/`.

## Constraints to preserve
- Supabase remains authoritative; no local auth/data fallback.
- No service-role key in Flutter; no plaintext passwords.
- Keep the 100–150 synthetic review contract verified per company.
- Keep role policies in the database as the final authority.
- Keep scoring formulas/thresholds unchanged.
