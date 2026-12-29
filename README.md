[![Flutter](https://img.shields.io/badge/Flutter-Dart-7F77DD?style=flat)](https://flutter.dev/) [![Dart](https://img.shields.io/badge/Dart-3.9-1D9E75?logo=dart&logoColor=white&style=flat)](https://dart.dev) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-example-flutter/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.7-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-example-flutter

A Flutter example app (Dart): the [Syzygy Base](https://github.com/Syzygy-Hub/syzygy-base-flutter) skeleton grown into an app, with sign-in, activity, settings and a Demo mode, plus a showcase that tries the libraries out. It is 3.5.7 and needs the 3.5.7 libraries.

> This is an example application. It is **not published** to any package registry. Its only release artefact is a GitHub Release.

## Requirements

- Flutter 3.35.0+ (Dart 3.9+)
- iOS 15.0+ with Xcode 16+
- Android 7.0+ (API 24) with Android Studio

## How to run

```sh
git clone https://github.com/Syzygy-Hub/syzygy-example-flutter.git
cd syzygy-example-flutter
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

### Demo mode

Demo mode is on until you turn it off in Settings, in debug and release builds. While it is on, a backend inside the app answers every request, whatever server address is set, and a "Demo" badge shows on every screen. "Use the demo account" fills in `demo@syzygy.dev` / `demo1234`. These are demo values, not secrets. Turning it off signs the demo user out and clears the demo data; a real session is kept while Demo mode is on.

### Assistant and AI Settings

**Assistant** chats with the provider chosen under Settings, **AI Settings**: "Demo", "OpenAI-style", "Claude" or "Custom". Ask for "dark mode" to see a tool call change the theme. The demo assistant runs inside the app; it is used in Demo mode and whenever no key is saved. Keys are kept in the Keychain or Keystore only, but a key stored on a device can be extracted: a production app should call its own server. For another service, copy `lib/features/assistant/data/custom_service.dart`.

## Showcase

Sign in, then open **Showcase** from the home screen: one page for each layer, and **Together** for the demos below. Everything runs inside the app, with no network and no API keys.

| Demo | What it shows | Libraries |
|---|---|---|
| Networking | A request, a server error and a retry | Services `HttpNetworkClient` |
| Token refresh | Expire a sample token, send five requests, see one refresh | Services `TokenAuthProvider`, `AuthenticatedNetworkClient` |
| Events | Publish an event and see what the subscriber received | Core `EventBus` |
| State | A counter | Core `StateStore` |
| Streaming | A reply arriving word by word, with Cancel | AI `OpenAICompatibleProvider`, `AICancellationToken` |
| Theme | System, light or dark, in two colour sets | UI `SyzygyTheme`, `SyzygyThemeProvider` |

The fake servers are in `lib/showcase/together/`. The token refresh demo has its own sample token in memory and does not touch your session. The theme demo changes a preview panel only.

## Point it at your server

Set `API_BASE_URL` in `config/dev.json` and `config/prod.json`, pass the matching file, and turn Demo mode off in Settings:

```sh
flutter run --dart-define-from-file=config/dev.json
flutter build appbundle --dart-define-from-file=config/prod.json
```

The URL must use `https` (debug builds also accept `http` for a local server). With no usable URL, sign-in is refused with "API base URL not configured".

| Request | Body | Response |
|---|---|---|
| `POST {base}/auth/login` | JSON `{"email", "password"}` | `{"access_token", "refresh_token", "expires_in"}` |
| `POST {base}/auth/refresh` | form `grant_type=refresh_token&refresh_token=...` | same as login |
| `POST {base}/auth/logout` | JSON `{"refresh_token"}`, bearer access token | ignored |
| `GET {base}/me` | bearer access token | `{"name", "email"}` |
| `GET {base}/items?page=1&page_size=20` | bearer access token | `{"items": [{"id", "title", "created_at"}], "page", "page_size", "total"}` |

Pages start at 1 and are newest first. `id` is a string and `created_at` is ISO 8601, such as `2026-03-05T11:55:00Z`. The access token is only ever attached over `https`.

## Before you release

- **Android signing:** copy `android/key.properties.example` to `android/key.properties` and fill it in. Without it, release builds are debug-signed and cannot be published.
- **iOS signing:** choose your team in Xcode (none is set).
- **Crash reporting:** replace `NoOpCrashReporter` in `lib/di/app_module.dart`.
- **Icons:** replace the placeholder app icons.

## Checks

```sh
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Library compatibility

The five layers are pinned to exact versions in `pubspec.yaml`. See the compatibility table in [example-apps-standard.md](https://github.com/Syzygy-Hub/.github/blob/main/engineering/standards/example-apps-standard.md#4-compatibility-table).

| Example release | Foundation | Core | Services | AI | UI | Status |
|---|---|---|---|---|---|---|
| 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | Current |
| 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Previous release |
| 1.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Older release |

## Versioning and release

This example versions independently of the Syzygy libraries. Releases are tagged with bare strict semver, for example `3.0.0`, with no `v` prefix. The release workflow creates a GitHub Release from the matching CHANGELOG section. Nothing is published to a registry.

## Contributing

Follow the [Syzygy contribution guide](https://github.com/Syzygy-Hub/.github/blob/main/CONTRIBUTING.md). Open a pull request against `main`.

## Security

Report security issues through the [Syzygy security policy](https://github.com/Syzygy-Hub/.github/blob/main/SECURITY.md).

## License

MIT. Copyright (c) 2026 [Ayush Kumar Sethi](https://github.com/aks5686). See [LICENSE](LICENSE).
