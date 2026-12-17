# Visual QA capture list

All 12 views below are committed as PNGs in this folder. They were captured from `emulator-5554` on the earlier local SQLite build and are kept as design references. They predate the Supabase migration: current captures must use a configured Supabase project (auth, ideas, reviews, saves) plus the synthetic catalogue, or the labelled setup-required screen.

## Capture commands

```bat
C:\flutter\bin\flutter.bat build apk --debug --no-pub
set ADB=C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe
%ADB% shell am force-stop com.venturex.app
%ADB% push build\app\outputs\flutter-apk\app-debug.apk /data/local/tmp/vx.apk
%ADB% shell pm install -r /data/local/tmp/vx.apk
%ADB% shell pm clear com.venturex.app
%ADB% shell am start -n com.venturex.app/.MainActivity
%ADB% shell screencap -p /sdcard/vx.png
%ADB% pull /sdcard/vx.png docs\screenshots\01-onboarding.png
```

`adb install -r` can hang on a busy emulator; pushing the APK to `/data/local/tmp` and installing from there is reliable. Always `am force-stop` before `pm clear`, otherwise the old Flutter process can survive. If Android shows a `System UI isn't responding` / `Pixel Launcher isn't responding` dialog, tap **Wait** before capturing.

Register two real accounts in the app — an Entrepreneur (with country, state and city) and a Reviewer — so no password is stored in the repo. Optionally apply `supabase/seed_synthetic_catalogue.sql` to a demo/staging project first. For the tablet shell, run `%ADB% shell wm density 160` before relaunching, then restore `%ADB% shell wm density 420`.

## Captured views

1. `01-onboarding.png` — first-run story, page 1.
2. `02-login.png` — login screen (captured before the Supabase-only change).
3. `03-dashboard.png` — hero, metrics and category chart.
4. `04-companies.png` — directory with filter bottom sheet open.
5. `05-company-detail.png` — reviews, aspects and sentiment.
6. `06-evaluator.png` — form plus live what-if lab.
7. `07-result.png` — animated gauge, radar, confidence and themes.
8. `08-history.png` — saved evaluations and compare selection.
9. `09-compare.png` — side-by-side comparison with overlaid radar.
10. `10-profile.png` — workspace menu, theme and Material You settings.
11. `11-dark-result.png` — same result view in dark theme.
12. `12-tablet-shell.png` — ≥840dp navigation rail and contextual workspace pane.

Capture at 1080p or higher where possible. Do not include real personal data; demo
captures should use the synthetic catalogue only. New captures still needed:
reviewer workspace (`/reviewer`), geographic analysis (`/areas`) and the
setup-required screen. A physical device was not attached in the latest session.
