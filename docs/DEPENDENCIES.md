# VentureX — Dependencies

## Why a version catalog is not used

The supplied Android brief mentions Gradle version catalogs and KSP/kapt. This project is Flutter/Dart: dependencies are resolved by `pub`, not Gradle, and there is no annotation processor to configure. The Flutter equivalent is a grouped, explicit `pubspec.yaml` plus the committed `pubspec.lock`.

| Package | Resolved version used for validation | Purpose |
|---|---|---|
| `flutter`, `flutter_test` | SDK 3.50.1 / Dart 3.14.0 | UI and tests |
| `provider` | 6.1.5+1 | View models, inherited state, selectors |
| `sqflite` | 2.4.6 | Local SQLite v4 cache schema, FTS4, paged queries |
| `supabase_flutter` | 2.18.x | Auth, Postgres, Storage, Realtime |
| `cached_network_image` | 4.0.x | Remote idea-image cache |
| `image_picker` | 1.2.x | Optional idea cover selection |
| `path` | 1.9.x | Database path |
| `shared_preferences` | 2.5.3 | Typed settings and watchlist |
| `go_router` | 16.3.0 | Typed routes, shell, redirects |
| `share_plus` | 12.0.2 | OS share sheet for PDF/text |
| `intl` | 0.20.2 | Dates |
| `crypto` | 3.0.8 | PBKDF2/SHA-256 |
| `encrypt` | 5.0.3 | AES-GCM session |
| `flutter_secure_storage` | 10.3.4 | Keystore-backed material |
| `local_auth` | 3.0.2 | Optional biometric unlock |
| `dynamic_color` | 2.1.0 | Material You palette |
| `get_it` | 9.3.0 | Service locator |
| `workmanager` | 0.10.10 | Local analytics cache refresh |
| `pdf` | 3.13.1 | Offline PDF generation |
| `path_provider` | 2.1.x | Temporary PDF file location |
| `flutter_lints` | 6.0.0 | Analyzer rules |

The client uses `supabase_flutter` (Auth/Postgres/Storage/Realtime) and no external model or analytics SDK. The Flutter Android Gradle plugin may bring a Kotlin Gradle Plugin warning for `share_plus` and `workmanager_android`; builds still complete successfully.
