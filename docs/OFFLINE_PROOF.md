# VentureX — Offline proof

These checks were run from the project root on Windows/PowerShell after the final debug build.

## 1. Manifest sources

```powershell
Select-String -Path 'android\app\src\main\AndroidManifest.xml','android\app\src\debug\AndroidManifest.xml','android\app\src\profile\AndroidManifest.xml' -Pattern '<uses-permission[^>]*INTERNET'
```

Result: **no output**. No manifest declares `android.permission.INTERNET`; the only textual mentions are offline-assurance comments in the debug/profile manifests.

## 2. Built APK permissions

```powershell
& 'C:\Users\Srihari\AppData\Local\Android\Sdk\build-tools\36.0.0\aapt.exe' dump permissions 'build\app\outputs\flutter-apk\app-debug.apk'
```

Result includes `USE_BIOMETRIC`/`USE_FINGERPRINT`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`/`FOREGROUND_SERVICE_SHORT_SERVICE`, `WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`, the WorkManager receiver permission and the WorkManager-contributed `ACCESS_NETWORK_STATE`, but **no `android.permission.INTERNET`**. `ACCESS_NETWORK_STATE` is observed only for WorkManager scheduling; no VentureX Dart or Kotlin code opens a socket, URL connection or HTTP client.

## 3. Package manifest

```powershell
Select-String -Path 'pubspec.yaml' -Pattern '^\s{2}(http|dio|supabase|firebase|firebase_core|connectivity|web_socket_channel|graphql|amqp|openai|google_generative_ai):' -CaseSensitive:$false
```

Result: **no output**. No networking, cloud or LLM package is declared. `share_plus`, `workmanager` and `path_provider` are local platform channels, not network clients.

## 4. Keys, secrets and environment files

```powershell
Get-ChildItem -Path lib -Recurse -File | Select-String -Pattern 'apiKey|api_key|API_KEY|AIza|sk-[A-Za-z0-9]|OPENAI|GEMINI|\.env\b'
```

Result: **no output**. There is no API key literal, provider token, `.env` reference or remote endpoint configuration in application code. The only `https://` strings are synthetic company website labels in `lib/data/seed.dart`; they are displayed as text and never requested.

## 5. Runtime behaviour

- Sentiment, aspects, TF-IDF/BM25, clustering, Monte Carlo, sensitivity, what-if and PDF generation are pure Dart functions in `lib/logic/` and `lib/core/pdf_report.dart`.
- `AppRepository` talks only to SQLite. `SettingsStore` talks only to `SharedPreferences`. `SecureSession` talks only to the platform keystore.
- Report sharing uses the OS share sheet; it writes a local temporary PDF and never uploads it.

Conclusion: the shipped app has no Internet permission, no keys and no code path that performs a network request.
