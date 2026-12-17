# Backup and Recovery

## What must be backed up
- Supabase Postgres database (schema + data): profiles, startup_ideas, reviews, categories, saved_ideas, notifications, evaluations.
- Supabase Storage bucket: `idea-images`.
- App source/config: git repo, migrations (`supabase/migrations`), seed scripts, docs.

## Supabase backup (production)
1. Enable automated daily backups / PITR in Supabase project settings (plan-dependent).
2. Before schema changes, export a manual backup:
   - Dashboard: Database backups / PITR restore point.
   - CLI (admin env): `supabase db dump --linked -f backup.sql` (requires Supabase CLI + project access).
3. Keep migration files in git; migrations are the reproducible schema source.

## Restore / recovery
### Database
1. Create/choose restore point in Supabase backups.
2. Restore database to point-in-time or snapshot per Supabase dashboard.
3. Re-apply any migrations not included in snapshot (only if needed): `0001_initial.sql`, `0002_profile_lifecycle.sql`, `0003_profiles_roles_location.sql`, `0004_role_authorization.sql`, `0005_synthetic_data.sql`; then `supabase/seed.sql` for categories.
4. Verify with row counts and integrity checks (see below).

### Storage
- Re-upload `idea-images` objects from backup if bucket objects were lost.
- Verify image URLs resolve for published ideas.

## Verification after restore
- Auth: sign in existing user.
- Profiles: role/location fields present.
- Data counts:
  - `select count(*) from startup_ideas;`
  - `select idea_id,count(*) from reviews group by idea_id;` (target 100-150 per synthetic idea)
- Synthetic catalogue (demo/staging only): re-run
  `supabase/seed_synthetic_catalogue.sql` if it was part of the backup, then
  `supabase/verification/verify_synthetic_reviews.sql`.
- Role smoke test with two accounts: an Entrepreneur cannot submit a review and a
  Reviewer cannot publish or update an idea, even via a crafted request.
- RLS smoke test: user cannot modify another user's profile/idea/review.

## Local app recovery
- Flutter local cache is disposable; authoritative data is Supabase.
- If local cache is corrupted, clear app storage and sign in again.

## Responsibility / limits
- Automated Supabase backup features depend on Supabase plan and project configuration.
- This repo cannot enable dashboard-only backup settings; document and verify in deployment environment.
