# Recovery Prompt

Use this prompt in a new OpenCode session to continue VentureX safely.

---

Continue work in `C:\Users\Srihari\Documents\Default Project` (existing VentureX
Flutter app, branch `main`). Do NOT create a new project. Do NOT run destructive
git commands.

1. Read these files first:
   - `docs/progress/PROJECT_STATUS.md`
   - `docs/progress/IMPLEMENTATION_LOG.md`
   - `docs/progress/NEXT_STEPS.md`
   - `docs/progress/ARCHITECTURE_NOTES.md`
   - `README.md`

2. Inspect actual state:
   - `git status --short`
   - `git log --oneline -n 10`
   - read relevant source files before editing.

3. Resume from `docs/progress/NEXT_STEPS.md`. The remaining work is primarily
   live verification:
   - the project URL is already in the gitignored `dart_defines.local.json`;
     add the publishable key there, then use
     `--dart-define-from-file=dart_defines.local.json`;
   - only after explicit approval, apply `supabase/migrations/0001`–`0005` and
     the seed/verification SQL (never apply migrations automatically);
   - run the Entrepreneur/Reviewer E2E flow (publish, review, notification, geo
     comparison, role guards);
   - confirm Auth redirects, Storage, Realtime and backups;
   - run device QA when a physical Android device is attached.

4. Constraints:
   - Flutter/Dart only; keep Provider + GoRouter.
   - Supabase is authoritative; never expose service_role in Flutter.
   - No user-facing demo/offline fallback; show setup/connection errors with retry.
   - Preserve existing working features, routes and scoring formulas unless
     explicitly approved.
   - Every seeded company must have 100–150 synthetic reviews, labelled and
     verified per company.
   - Keep the DB role policies as the final authorization authority.
   - Do not claim live Supabase/device verification without actual execution.

5. Quality gates (serialize the Flutter commands):
   - `dart format .`
   - `flutter analyze --no-pub`
   - `flutter test --no-pub`
   - `flutter build apk --debug --no-pub`
   - `flutter build web --no-pub`

6. After each meaningful stage, update `docs/progress/` with exact evidence,
   changed files and remaining blockers.
