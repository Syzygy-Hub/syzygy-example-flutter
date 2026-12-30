[![Flutter](https://img.shields.io/badge/Flutter-Dart-7F77DD?style=flat)](https://flutter.dev/) [![Dart](https://img.shields.io/badge/Dart-3.9-1D9E75?logo=dart&logoColor=white&style=flat)](https://dart.dev) [![CI](https://img.shields.io/github/actions/workflow/status/Syzygy-Hub/syzygy-example-flutter/ci.yml?label=ci&style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/actions/workflows/ci.yml) [![Version](https://img.shields.io/badge/version-3.5.7-D85A30?style=flat)](https://github.com/Syzygy-Hub/syzygy-example-flutter/releases) [![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-dark-1200.png">
  <img src="https://raw.githubusercontent.com/Syzygy-Hub/.github/main/brand/assets/banners/syzygy-banner-light-1200.png" alt="Syzygy" width="600">
</picture>

# syzygy-example-flutter

The [Syzygy Base](https://github.com/Syzygy-Hub/syzygy-base-flutter) skeleton grown into a full Flutter app: sign-in, a paged list, an AI assistant, settings, and a showcase of every library feature.

> This is an example application. It is **not published** to any package registry. Its only release artefact is a GitHub Release.

## What is inside

| Screen | What it does |
|---|---|
| Sign in | Email and password, checked by your server or by the demo backend |
| Home | A greeting from `GET /me`, and links to the other screens |
| Activity | `GET /items` page by page, with relative dates and pull to refresh |
| Assistant | A chat with a streamed reply and a tool that changes the theme |
| Showcase | Every public feature of the five libraries, live |
| Settings | Demo mode, Appearance, AI Settings, app details and **Sign out** |

## Demo mode

On by default, in debug and release builds. A **Demo** badge shows on every screen, and a backend inside the app answers every request, whatever server address is set. No request leaves the device.

| Field | Value |
|---|---|
| Email | `demo@syzygy.dev` |
| Password | `demo1234` |

These are demo values only, not secrets. **Use the demo account** on the sign-in screen fills them in.

Turn Demo mode off in **Settings**. That signs the demo user out, clears the demo data and switches to your server. With no address set, sign-in says "API base URL not configured". A real session is kept while Demo mode is on and comes back when it is turned off.

## Assistant and AI Settings

The assistant works without a key: it then uses the demo assistant, which runs on the device. Try "dark mode". To use a real service, turn Demo mode off and open **Settings > AI Settings**:

| Provider | Fields |
|---|---|
| OpenAI-style | Base URL, model, API key |
| Claude | Model, API key |
| Custom | URL, model, API key |

- While Demo mode is on, the demo assistant is always used, whatever is saved.
- The key is kept in the Keychain or Keystore, never shown or logged, and **Remove key** deletes it.
- A key stored on a device can still be extracted. A production app should call its own server.
- On iOS, Keychain items stay after the app is deleted, so use **Remove key** first.
- For another service, copy `lib/features/assistant/data/custom_service.dart` and change the request and the two readers.

## Showcase

Each entry has a control and a visible result. Everything runs on the device, against fakes or servers inside the app.

| Page | Entries |
|---|---|
| Together | Networking, token refresh, events, state, streaming, theme |
| Foundation | IDs, time, versions, errors, load state, paging, every contract, test fixtures |
| Core | Dependency injection, configuration, event bus, flags, navigation, scheduling, state, validation |
| Services | Networking, authentication, storage, files, WebSocket, push, redaction, online and offline |
| UI | Every component with its main states, plus themes and tokens |
| AI | Chat, errors, memory, search, the three connectors, agent |

`showcase-coverage.json` lists the few public names that are not shown, each with a reason.

## Project structure

```
config/                    Dev and prod values
lib/
├── main.dart, app.dart    Entry point, theme, lifecycle and the Demo badge
├── config/, core/, theme/ Settings, storage, crash reporting, API client
├── di/, navigation/       Composition root and routes
├── demo/                  Demo mode: the backend and the badge
├── features/              The app: auth, home, activity, assistant, settings
└── showcase/              One folder per page; only shows the libraries
test/                      Unit and widget tests
```

The app starts from Base: the same folders, start-up order, crash reporting and server address rules. The files listed under `sharedWithBase` in `showcase-coverage.json` are the same as in Base apart from the app's name. Nothing in `lib/features/` uses `lib/showcase/`, so you can delete that folder, its routes in `lib/navigation/`, its row on Home and the `flutter_localizations` dependency.

## Requirements

- Flutter 3.35.0+ (Dart 3.9+)
- iOS 15.0+ with Xcode 16+
- Android 7.0+ (API 24) with Android Studio and NDK 28.2.13676358

## Getting started

1. Clone the repository:
   ```sh
   git clone https://github.com/Syzygy-Hub/syzygy-example-flutter.git
   cd syzygy-example-flutter
   ```
2. This version needs the 3.5.7 libraries, and `pubspec.yaml` still pins 3.5.0. Until 3.5.7 is published, build against local clones of the five libraries with a `pubspec_overrides.yaml`, as the [Base README](https://github.com/Syzygy-Hub/syzygy-base-flutter#installation) describes. Git ignores it.
3. Run the app on a simulator or emulator, and choose **Use the demo account**:
   ```sh
   flutter pub get
   flutter run --dart-define-from-file=config/dev.json
   ```

## Connect your server

Set `API_BASE_URL` in `config/dev.json` and `config/prod.json`, pass the matching file with `--dart-define-from-file`, then turn Demo mode off. Release builds accept `https` only; debug builds also accept `http` to `localhost` and `127.0.0.1`. Any other `http` address counts as not configured, so nothing is sent to it. Tokens are only ever sent over `https`: with an `http` address, you can sign in, but token refresh is off, sign-out sends no token, and requests such as `/me` go out without one. To reach a server on your computer from an Android emulator or device, run `adb reverse tcp:8080 tcp:8080` and use `http://localhost:8080`. The server answers:

| Request | Answer |
|---|---|
| `POST /auth/login` with JSON `email`, `password` | `{"access_token","refresh_token","expires_in"}`; 400, 401 or 403 when refused |
| `POST /auth/refresh` with form fields `grant_type=refresh_token`, `refresh_token` | The same fields; 400 or 401 signs the user out |
| `POST /auth/logout` with JSON `refresh_token` | Any answer; the device is signed out either way |
| `GET /me` | `{"name","email"}` |
| `GET /items?page=1&page_size=20` | `{"items":[{"id","title","created_at"}],"page","page_size","total"}`, newest first |

`/me`, `/items` and `/auth/logout` get `Authorization: Bearer <access token>`, over `https` only. `id` is a string and `created_at` is ISO 8601, for example `2026-12-30T10:00:00Z`.

## Release

```sh
flutter build appbundle --dart-define-from-file=config/prod.json
```

- **Android signing:** copy `android/key.properties.example` to `android/key.properties` and fill it in. Without it, release builds are debug-signed and cannot be published.
- **iOS signing:** choose your team in Xcode; the project ships without one.
- Release builds add no log destination and accept only an `https` server address.
- **Crash reporting:** replace `NoOpCrashReporter` in `lib/di/app_module.dart`.
- **Icons:** replace the placeholder app icons.
- Demo mode is part of release builds. For a real app, remove `lib/demo/`, its use in `lib/di/app_module.dart` and `lib/app.dart`, and the switch in Settings.

## Checks

```sh
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

The tests open every showcase entry and use its controls. The [example check](https://github.com/Syzygy-Hub/.github/tree/main/engineering/tooling/example-check) reports a public feature that is not shown and a shared file that differs from Base.

## Library compatibility

Version 3.5.7 needs the 3.5.7 libraries; its row is added when it is released. The table format is in the [example apps standard](https://github.com/Syzygy-Hub/.github/blob/main/engineering/standards/example-apps-standard.md#4-compatibility-table).

| Example release | Foundation | Core | Services | AI | UI | Status |
|---|---|---|---|---|---|---|
| 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | 3.5.0 | Latest release |
| 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Earlier release |
| 1.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | 3.0.0 | Earlier release |

## Versioning and release

This example versions independently of the Syzygy libraries. Releases are tagged with bare strict semver, for example `3.5.0`, with no `v` prefix. The release workflow creates a GitHub Release from the matching CHANGELOG section. Nothing is published to a registry.

## Contributing

Follow the [Syzygy contribution guide](https://github.com/Syzygy-Hub/.github/blob/main/CONTRIBUTING.md). Open a pull request against `main`.

## Security

Report security issues through the [Syzygy security policy](https://github.com/Syzygy-Hub/.github/blob/main/SECURITY.md).

## License

MIT. Copyright (c) 2026 [Ayush Kumar Sethi](https://github.com/aks5686). See [LICENSE](LICENSE).
