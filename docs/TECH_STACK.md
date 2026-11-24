# VentureX — Technical stack

## Runtime

| Concern | Choice | Version |
|---|---|---|
| SDK | Flutter (stable) | 3.50.1 |
| Language | Dart | 3.14.0 |
| Target | Android, min SDK 24 | — |
| Application id | `com.venturex.app` | — |
| Label | VentureX | — |

## Packages

| Package | Purpose |
|---|---|
| `provider` | `ChangeNotifier` dependency injection and rebuilds |
| `sqflite` | Local SQLite database |
| `path` | Platform database path |
| `shared_preferences` | Session and demo-mode flags |
| `go_router` | Declarative routes, shell, auth redirect |
| `share_plus` | Native share sheet for generated reports |
| `intl` | Date formatting |
| `crypto` | SHA-256 password hashing |

Dev: `flutter_test`, `flutter_lints`.

## Architecture decisions

- Plain Dart algorithm layer with no Flutter imports → fast deterministic tests.
- One SQLite database, seeded idempotently on first launch.
- One repository with re-validation on every write.
- Custom design system built from Flutter primitives and `CustomPainter`, no heavy UI packages.
- No networking packages and no `INTERNET` permission.

## Verification commands

```bat
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

`RUN_VENTUREX.bat` builds, installs and launches the APK on a connected device.
