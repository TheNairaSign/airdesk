# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

AirDesk is a Flutter app (Android/iOS/macOS/Windows/Linux/web) for quickly sharing text and files via a short code or QR code, without accounts. It talks to a backend at `https://airdeskserver-production.up.railway.app/api` (see [lib/api/api_config.dart](lib/api/api_config.dart)).

Two sharing modes, distinguished by code format:
- **One-off share/view**: a random 6-character alphanumeric code (e.g. `A1B2C3`) identifies a single ephemeral desk of text/files, optionally editable via a separate `editCode`.
- **My Desk**: a persistent, named desk whose code starts with `@` (e.g. `@myteam`). Created and managed from [lib/pages/main_page/my_desk/](lib/pages/main_page/my_desk/), with a separate admin code used for management vs. the public code others submit to. The admin code is cached locally via `SharedPreferences` (`accessCode`) so returning to "My Desk" skips re-entering it.

## Commands

Run all commands from the repository root.

```bash
flutter pub get                 # install dependencies
flutter analyze                 # lint (uses analysis_options.yaml + flutter_lints)
flutter test                    # run all tests
flutter test test/widget_test.dart   # run a single test file
flutter run                     # run on a connected device/simulator
flutter build apk               # Android build
flutter build ios               # iOS build
flutter build macos             # macOS build
```

There is no CI config in this repo; `flutter analyze` and `flutter test` are the standard pre-commit checks.

## Architecture

Layered, feature-grouped structure under [lib/](lib/):

- **`model/`** — plain Dart data classes with `fromJson`/`toJson` (e.g. [desk_data.dart](lib/model/desk_data.dart), [my_desk.dart](lib/model/my_desk.dart), [create_desk.dart](lib/model/create_desk.dart)). No behavior beyond (de)serialization.
- **`repositories/`** — the only layer that talks to `http`/`SharedPreferences`/`FilePicker` directly. One repository per feature (`share_repository.dart`, `my_desk_repository.dart`, `view_repository.dart`, `history_repository.dart`, `payment_repository.dart`, `download_repository.dart`, `receive_file_repository.dart`). Endpoints are built from `ApiConfig.baseUrl` inline in each method rather than centralized.
- **`providers/`** — Riverpod `StateNotifier`/`StateNotifierProvider` per feature, mirroring the repositories. Each holds an immutable `*State` class with a `copyWith`, injects its repository via `ref.watch`/`ref.read`, and exposes async methods that mutate `state`. This is the layer UI widgets talk to — widgets should not call repositories directly.
- **`core/failures/`** — `Failure`/`ServerFailure` exception types. Newer repository/provider code (see [share_repository.dart](lib/repositories/share_repository.dart), [share_provider.dart](lib/providers/share_provider.dart), `view_repository.dart`, `payment_repository.dart`) returns `Either<Failure, T>` from `package:dartz` and is consumed with `.fold(...)`/`.map(...)`. Older code (e.g. [my_desk_repository.dart](lib/repositories/my_desk_repository.dart)) instead `throw`s `Exception` and is consumed with try/catch. When touching a repository/provider pair, follow whichever pattern that file already uses rather than mixing both.
- **`pages/`** — screens, grouped by feature area (`main_page/`, `main_page/my_desk/`, `data_page/`, `navigation/`). Each feature directory commonly has its own `widgets/` and `dialogs/` subfolders for screen-local components; cross-feature reusable widgets live in top-level [lib/widgets/](lib/widgets/).
- **`services/`** — singletons for cross-cutting concerns not tied to one feature's state: [desk_cache_service.dart](lib/services/desk_cache_service.dart) (remembers `@`-prefixed My Desk codes visited locally), `firebase_notification.dart`, `ad_service.dart` (Google Mobile Ads), `url_launcher_service.dart`.
- **`utils/`** — stateless helpers (dialogs, snackbars, date/file formatting, device info, colors). Prefer these over ad hoc `showDialog`/`SnackBar` calls for consistency with the rest of the app.
- **`themes/`** — `light_theme.dart`/`dark_theme.dart`; `main.dart` switches on `ThemeMode.system`.

### State management

The app mixes two approaches:
- `flutter_riverpod` (`ProviderScope` wraps the app in [main.dart](lib/main.dart)) is the primary state layer — used for all feature state via `StateNotifierProvider`.
- `package:provider`'s `ChangeNotifierProvider` wraps just `DownloadProvider` around the `ProviderScope`, as a legacy holdover.

Note some providers are declared twice under different names with different disposal semantics (e.g. `deskNotifierProvider` vs. `myDeskProvider.autoDispose` in [my_desk_provider.dart](lib/providers/my_desk_provider.dart)); check which one a given widget actually watches before assuming they're interchangeable.

### App entry flow

`main()` → `StartUpPage` (splash, auto-navigates after a delay) → `NavigationPage` (bottom nav: `MainPage` for share/create, `HistoryPage` for the last 24h of shares) → feature pages push on top via `Navigator`.

### Firebase / ads

Firebase initialization is commented out in `main()` — treat Firebase-dependent code as inactive unless re-enabling it is part of the task. Google Mobile Ads is initialized at startup; `AdService.loadBannerAd()` currently uses a placeholder `adUnitId` (`'YOUR_REAL_AD_UNIT_ID'`).
