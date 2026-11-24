# Visual QA capture list

Screenshots are captured locally from the Android emulator/device; no cloud service is used. If images are not committed, use this checklist before a demo.

## Capture commands

```bat
C:\flutter\bin\flutter.bat emulators --launch Pixel_9
C:\flutter\bin\flutter.bat build apk --debug --no-pub
C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe install -r build\app\outputs\flutter-apk\app-debug.apk
C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe shell monkey -p com.venturex.app -c android.intent.category.LAUNCHER 1
C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe exec-out screencap -p > docs\screenshots\01-onboarding.png
```

Sign in with `demo@venturex.app` / `Demo1234`, or use **Use demo account** on the login screen.

## Required views

1. `01-onboarding.png` — first-run story, page 1.
2. `02-login.png` — login with demo shortcut.
3. `03-dashboard.png` — dark or light hero, metrics and category chart.
4. `04-companies.png` — directory with filter bottom sheet open.
5. `05-company-detail.png` — reviews, aspects and sentiment.
6. `06-evaluator.png` — form plus live what-if lab.
7. `07-result.png` — animated gauge, radar, confidence and themes.
8. `08-history.png` — saved evaluations and compare selection.
9. `09-compare.png` — side-by-side comparison.
10. `10-profile.png` — demo actions, theme and Material You settings.
11. `11-dark-result.png` — same result view in dark theme.
12. `12-tablet-shell.png` — ≥840dp navigation rail and contextual workspace pane.

Capture at 1080p or higher where possible. Do not include real personal data; the app is seeded with synthetic demo data only.
