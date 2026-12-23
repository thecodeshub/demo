# Customer Directory App

A SaaS-style Flutter customer directory application built with **Flutter**, **Riverpod**, and the public [DummyJSON Users API](https://dummyjson.com/users).

## Features

### Core Requirements
- **Customer List Screen**: Displays each customer's avatar photo (with initials fallback), full name, email address, and company name.
- **Infinite Scroll Pagination**: Loads 20 customers at a time as the user scrolls near the bottom of the list, deduplicating records by `id`.
- **Pull-to-Refresh**: Works across loaded, empty, and error states while preserving visible items if a refresh fails.
- **Debounced Search**: Filters customers via `GET /users/search?q=...` after the user pauses typing (400 ms debounce). Clearing the search immediately resets to the full directory, and out-of-order responses are ignored using request versioning.
- **Customer Detail Screen**: Tapping a customer fetches fresh details from `GET /users/{id}` and displays phone, email, company, job title, department, role badge, and mailing address.
- **Complete State Handling**: Dedicated loading, empty (distinct search vs. directory states), offline banner, pagination error footer, and full-screen error states with a **Retry** action.
- **Automated Tests**: Unit tests for JSON models, remote data source error mapping, and Riverpod notifier logic (pagination, debouncing, stale responses, offline fallback, retry), plus widget tests for list, search, error/retry, detail navigation, and tablet split-pane layout.

### Bonus Features
- **Dark Mode Support**: Material 3 light and dark themes with a toggle button in the app bar, persisted locally via `shared_preferences`.
- **Offline Caching**: Caches the last loaded customer list (and timestamp) in `shared_preferences`. When offline, the app displays the saved directory with a subtle banner and **Retry** button, and also falls back to cached details when viewing a previously loaded customer.
- **Responsive Layout**:
  - Narrow viewports (`< 840px`): Single-column list that pushes `CustomerDetailScreen` on tap.
  - Tablet / Web viewports (`>= 840px`): Split master-detail view showing the directory alongside the selected customer's details.

## Getting Started

### Prerequisites
- Flutter SDK `>= 3.47` (Dart `>= 3.13.5`)
- Android Studio / Xcode / Chrome (depending on target platform)

### Run the App
```bash
flutter pub get
flutter run
```

### Run Static Analysis & Tests
```bash
flutter analyze
flutter test
```

### Build a Release APK
```bash
flutter build apk --release
```
The output APK will be created at `build/app/outputs/flutter-apk/app-release.apk`.

## Architecture & Project Structure

UI, state management, repository boundaries, and data sources are separated into distinct layers:

```text
lib/
├── main.dart                                # App bootstrap & SharedPreferences initialization
├── app.dart                                 # MaterialApp with light/dark theme wiring
├── core/
│   ├── constants/api_constants.dart         # Base URL, endpoints, page size, debounce & timeout
│   ├── errors/app_exception.dart            # Typed error classification (offline, timeout, server, etc.)
│   ├── theme/app_theme.dart                 # Material 3 light and dark themes
│   └── utils/debouncer.dart                 # Reusable timer-based debouncer
├── data/
│   ├── datasources/
│   │   ├── customer_local_data_source.dart  # SharedPreferences JSON cache
│   │   └── customer_remote_data_source.dart # DummyJSON HTTP client (dart:io-free for web support)
│   ├── models/
│   │   ├── customer.dart                    # Customer, CustomerAddress, CustomerCompany
│   │   └── customer_page.dart               # Paginated API envelope
│   └── repositories/
│       └── customer_repository_impl.dart    # Coordinates remote API and local cache
├── domain/
│   └── repositories/
│       └── customer_repository.dart         # Abstract repository contract
└── presentation/
    ├── providers/
    │   ├── customer_providers.dart          # Dependency injection providers
    │   ├── customer_list_notifier.dart      # List state, pagination, search, debounce & retry
    │   ├── customer_detail_provider.dart    # Detail fetch with offline cache fallback
    │   └── theme_provider.dart              # Persisted light/dark theme mode
    ├── screens/
    │   ├── customer_list_screen.dart        # Responsive directory screen
    │   └── customer_detail_screen.dart      # Standalone detail screen (mobile)
    └── widgets/                             # Reusable UI components
```

## Why Riverpod?

I chose **Riverpod (`flutter_riverpod`)** for state management because:
1. **Compile-safe & BuildContext-free**: Providers don't depend on widget tree placement, making async logic and pagination easy to reason about outside the UI.
2. **Low Boilerplate**: `Notifier` and `FutureProvider.autoDispose.family` give clean, readable state management without the event/state class proliferation of Bloc for a focused two-screen app.
3. **Excellent Testability**: Overriding `customerRepositoryProvider` and `searchDebounceDurationProvider` in `ProviderContainer` / `ProviderScope` lets unit and widget tests run fast and deterministically without mocking HTTP internals or `BuildContext`.
4. **Built-in Lifecycle Management**: `ref.onDispose` automatically cancels pending debounce timers and closes the HTTP client, and `ref.mounted` guards against updating state after disposal.

## Assumptions, Shortcuts & Known Limitations

- **Search scope**: The DummyJSON `/users/search?q=` endpoint performs server-side matching across user fields (primarily name/username/email), rather than strict first/last-name-only filtering.
- **No `dart:io` dependency**: `CustomerRemoteDataSource` maps `http.ClientException` (which `IOClient` wraps around `SocketException` on mobile/desktop) and `TimeoutException` to typed network errors so the same code compiles cleanly for Android, iOS, and Web.
- **Offline cache scope**: Only the non-filtered directory list is cached in `shared_preferences`. Offline search against cached items is not implemented; when offline, clearing the search shows the cached directory with a Retry banner.
- **Image caching**: Avatars use `Image.network` with graceful initials fallback when offline or loading. Images themselves are not persisted to disk beyond Flutter's default memory cache.
- **Android package metadata**: Built inside the existing `demo` Flutter scaffold (`pubspec.yaml` package name kept as `demo` to avoid unnecessary churn). The Android manifest includes `<uses-permission android:name="android.permission.INTERNET" />` so release APKs can access DummyJSON.

## What I Would Improve With More Time

- **Persistent image & detail caching**: Use `cached_network_image` for offline avatars and Drift/SQLite (instead of `shared_preferences`) for structured caching, offline search, and caching full detail records individually.
- **Skeleton loaders**: Replace the centered spinner on initial load with subtle shimmer/skeleton cards matching the customer tile layout.
- **Richer SaaS features**: Add sorting (name/company), department/role filter chips, and tappable phone/email/map actions (`url_launcher`).
- **Declarative routing**: Adopt `go_router` so deep links (e.g., `/customers/42`) work seamlessly on web and mobile.
- **Connectivity listener**: Observe network recovery (`connectivity_plus`) to auto-refresh cached data when the device comes back online.
- **Accessibility & Golden tests**: Add semantic labels for screen readers and golden tests verifying light/dark and mobile/tablet layouts.
# demo
