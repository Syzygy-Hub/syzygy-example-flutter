# Changelog

All notable changes to `syzygy-example-flutter` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.5.7] - 2026-12-30

The app now grows from the `syzygy-base-flutter` 3.5.7 skeleton. It needs the 3.5.7 Syzygy libraries.

### Added
- Demo mode, on by default in debug and release builds: a backend inside the app answers every request, and a badge shows on every screen. The switch is in Settings and is kept across restarts
- An Activity screen with paging, relative dates and pull to refresh, and a greeting with the user's name on Home
- An Assistant: streamed chat with the current AI provider, Stop, Retry, and a tool that changes the app's theme
- AI Settings: the built-in demo assistant, OpenAI-style, Claude, or a custom service from a template. Keys are kept in secure storage only. Demo mode always uses the demo assistant
- An Appearance setting (System, Light, Dark), kept across restarts, and Settings before sign-in
- A Showcase with a page for each layer, and a "Together" page with the earlier Features demos
- Every layer's registrations from Base: connectivity, analytics, Core's router, AI and its memory. The app lifecycle reaches Core
- `showcase-coverage.json` lists the files shared with Base

### Changed
- **Breaking:** Demo mode replaces the debug-only demo login, and uses `/me` and `/items` as well as the sign-in endpoints
- The Theme demo changes a preview panel only
- `shared_preferences` keeps the settings
- Android builds use NDK 28.2.13676358, the current Flutter default, instead of 29.0.13113456

### Removed
- **Breaking:** the Features screen and `ThemeController`

## [3.5.0] - 2026-12-26

The app is rebuilt from `syzygy-base-flutter` 3.5.0, plus a demo Features screen.

### Added
- Real login, token refresh and logout against a configurable API base URL, with the session kept in the Keychain / Keystore and restored at launch
- A Features screen with six offline demos: networking with a server error and retry, single-flight token refresh, the Core event bus, a Core state store, AI streaming with cancel, and theme switching with a second colour set
- A Settings screen, dark mode, `config/dev.json` and `config/prod.json`, a crash-reporting hook, Android R8 and release signing placeholders
- Tests for the demo logic and the Features screen

### Changed
- **Breaking:** requires Syzygy Foundation, Core, Services, AI and UI 3.5.0
- **Breaking:** the demo login is now `demo@syzygy.dev` / `demo1234` and works in debug builds only. Release builds need `API_BASE_URL`, and `--dart-define=SYZYGY_DEMO_LOGIN` is no longer read
- **Breaking:** `appContainer` is a `SyzygyContainer`; `initDI` restores the session
- **Breaking:** `AuthRepository` returns no user and throws `AuthFailure`; `LoginCubit` takes an `AuthRepository`
- **Breaking:** `createRouter(session)` replaces the previous router, and `App` is in `lib/app.dart`
- **Breaking:** the AI demo uses `OpenAICompatibleProvider` with an in-app transport
- go_router 17

### Removed
- **Breaking:** `AuthUseCase`, the in-memory demo auth repository, `OfflineLLMProvider`, the unused network, storage, theme and extension files, and `equatable`
- The empty `RunnerTests` target and the duplicate debug and profile manifests

## [3.0.0] - 2026-10-18

### Added
- Release workflow `.github/workflows/release.yml` from the Hub's app release template. It fires on strict bare-semver tags and calls `app-release.yml@main`.
- Library compatibility table in the README.
- The demo login is documented as shipping in all build types, including release builds.

### Changed
- CI caller aligned with the Hub's Flutter app CI template. Flutter 3.35.0 is pinned in CI. Build smoke jobs are off. Triggers are push-only with tags excluded.
- README analyze command matches what CI runs: `flutter analyze --fatal-warnings`.
- README rewritten to the v3.0.0 facts. The one-time rename steps are removed.
- `version` 3.0.0+1 in `pubspec.yaml`.

## [1.0.0] - 2026-10-16

### Added
- Home screen showing the signed-in state, with buttons to open Features and to sign out
- Features screen (`/features`) demonstrating each layer with public APIs and no keys: Foundation (`SyzygyID`), Core (`ConfigRegistry`, `FeatureFlag`), Services (`StorageProvider`), AI (`LLMProvider` with an offline provider written in the app) and UI (`PrimaryButton`, `CardView`, `ProgressBar`)
- Offline `LLMProvider` implementation in the app (`OfflineLLMProvider`)

### Changed
- Syzygy packages pinned to exactly 3.0.0 in `pubspec.yaml` (Foundation, Core, Services, AI, UI)
- App renamed from SyzygyBase to Syzygy Example (package `syzygy_example`, application ID `com.syzygyhub.example`)

