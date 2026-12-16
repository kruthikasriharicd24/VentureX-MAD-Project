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
| `supabase_flutter` | Supabase Auth, Postgres, Storage and Realtime client |
| `cached_network_image` | Remote idea-image cache |
| `image_picker` | Optional idea cover selection |
| `provider` | `ChangeNotifier` state and selector-based rebuilds |
| `sqflite`, `path` | Local SQLite evaluator cache, schema v4, FTS4, migrations, paged queries |
| `shared_preferences` | Typed `SettingsStore` (theme, dynamic colour, biometrics, onboarding, watchlist, analytics stamp) |
| `go_router` | Declarative typed routes, shell, auth redirect, `PopScope` |
| `share_plus` | Native share sheet for the generated PDF and text fallback |
| `intl` | Report and review date formatting |
| `crypto` | PBKDF2-HMAC-SHA256 password hashing and legacy SHA-256 verification |
| `encrypt` | AES-GCM encrypted session token |
| `flutter_secure_storage` | Keystore-backed key material |
| `local_auth` | Optional biometric unlock |
| `dynamic_color` | Material You colour on Android 12+ |
| `get_it` | Service locator / constructor injection |
| `workmanager` | Local scheduled analytics cache refresh |
| `pdf`, `path_provider` | Styled offline PDF generation into the app temp directory |

Dev: `flutter_test`, `flutter_lints`.

Exact pins are in `pubspec.yaml`; rationale is in `DEPENDENCIES.md`.

## Architecture decisions

- Plain Dart algorithm layer with no Flutter imports → fast deterministic tests.
- Supabase is authoritative for auth/data; one SQLite database caches the
  evaluator benchmark and migrates v1 → v4.
- One repository with re-validation on every local write and transaction-protected auxiliary tables.
- Service locator provides dependencies without code generation or annotation processing.
- Hand-built Material 3 design system: no UI kit, no remote fonts, all charts are `CustomPainter`.
- Custom animations are finite and bounded so screenshots and widget tests settle deterministically.
- No cloud AI/LLM: all "intelligence" is inspectable classical code, computed on device.
