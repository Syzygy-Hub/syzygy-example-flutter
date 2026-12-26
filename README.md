[![Flutter](https://img.shields.io/badge/Flutter-Dart-7F77DD?style=flat)](https://flutter.dev/) [![Dart](https://img.shields.io/badge/Dart-3.9-1D9E75?logo=dart&logoColor=white&style=flat)](https://dart.dev) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-example-flutter/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.0-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-example-flutter

A Flutter example app (Dart): the [Syzygy Base](https://github.com/Syzygy-Hub/syzygy-base-flutter) 3.5.0 app, with login, session handling, navigation and theming, plus a Features screen that tries the libraries out.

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

### Demo login

In a debug build with no API base URL, the login screen says "Demo mode" and accepts `demo@syzygy.dev` / `demo1234`. No server is contacted. These are demo values, not secrets. Release builds do not have a demo login.

## Features screen

Sign in, then open **Features** from the home screen. Everything runs inside the app, with no network and no API keys.

| Demo | What it shows | Libraries |
|---|---|---|
| Networking | A request, a server error and a retry | Services `HttpNetworkClient` |
| Token refresh | Expire a sample token, send five requests, see one refresh | Services `TokenAuthProvider`, `AuthenticatedNetworkClient` |
| Events | Publish an event and see what the subscriber received | Core `EventBus` |
| State | A counter | Core `StateStore` |
| Streaming | A reply arriving word by word, with Cancel | AI `OpenAICompatibleProvider`, `AICancellationToken` |
| Theme | System, light or dark, in two colour sets | UI `SyzygyTheme`, `SyzygyThemeProvider` |

The fake servers are in `lib/features/features/data/`. The token refresh demo has its own sample token in memory and does not touch your session. The theme choice is not saved.

## Point it at your server

Set `API_BASE_URL` in `config/dev.json` and `config/prod.json`, then pass the matching file:

```sh
flutter run --dart-define-from-file=config/dev.json
flutter build appbundle --dart-define-from-file=config/prod.json
```

The URL must use `https` (debug builds also accept `http` for a local server). A release build with no usable URL refuses login with "API base URL not configured".

| Request | Body | Response |
|---|---|---|
| `POST {base}/auth/login` | JSON `{"email", "password"}` | `{"access_token", "refresh_token", "expires_in"}` |
| `POST {base}/auth/refresh` | form `grant_type=refresh_token&refresh_token=...` | same as login |
| `POST {base}/auth/logout` | JSON `{"refresh_token"}`, bearer access token | ignored |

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
