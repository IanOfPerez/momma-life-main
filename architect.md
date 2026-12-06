# Mommolife - Project Architecture

## Overview

Single Flutter package (`mommolife`) serving both **patients (mobile)** and **admin (web)**, backed by **Firebase** (Auth, Firestore, Storage, Messaging) as the server-side platform. `lib/main.dart` initializes Firebase, wraps the app in `ProviderScope` (Riverpod), and selects the entry point via `kIsWeb` → `WebApp()` (admin) or `MobileApp()` (patients). Both surfaces share `lib/core/` (theme, models, di, services, utils) and keep their own feature code under `lib/mobile/` and `lib/web/`. Server-side logic that must run off-device (push, scheduled article publishing, role claims) lives in Firebase Cloud Functions (`firebase/functions/`, TypeScript).

```
lib/
├── main.dart          # Firebase.initializeApp + ProviderScope + kIsWeb ? WebApp() : MobileApp()
├── app/               # mobile_app.dart, web_app.dart (app roots)
├── core/              # shared: config, constants, models, di/, services, theme, utils
├── data/              # datasources/, repositories/ (Firestore/Firebase-backed)
├── domain/            # entities/, repositories/ (interfaces), usecases/  (scaffolded)
├── mobile/            # patient app: layouts, screens, widgets, models
└── web/               # admin app: layouts, screens, widgets

firebase/
└── functions/         # Cloud Functions (TypeScript) — controllers, services, models
```

Firebase access follows **Firestore Security Rules** (`firebase/firestore.rules`) — the app reads/writes Firestore directly and the rules enforce RBAC; Cloud Functions only handle logic that can't live in the client or in rules.

## Directory Structure & Purposes

### Root Files

| File | Purpose |
|---|---|
| `pubspec.yaml` | Project manifest — name, version, dependencies, assets |
| `pubspec.lock` | Pinned dependency versions for reproducible builds |
| `analysis_options.yaml` | Dart static analysis / linter config |
| `.metadata` | Flutter CLI tool metadata |
| `.gitignore` | Git ignore rules |
| `mommolife.iml` | IntelliJ/Android Studio module descriptor |
| `README.md` | Project overview & architecture summary |
| `architect.md` | This file — deep-dive architecture |
| `todo.md` | Build-order checklist |
| `firebase/` | Firebase project (rules, indexes, Cloud Functions) |

---

### Source (`lib/`)

| Path | Purpose |
|---|---|
| `lib/main.dart` | App entry point — Firebase init + `ProviderScope` + `kIsWeb ? WebApp() : MobileApp()` |
| `lib/app/mobile_app.dart` | Patient `MaterialApp` + named routes (`/splash`, `/login`, `/register`, `/app`) |
| `lib/app/web_app.dart` | Admin `MaterialApp.router` using go_router (`appRouter`) + web theme |
| `lib/core/config/` | `AppConfig`, `Environment` (dev/staging/prod) |
| `lib/core/constants/` | `ApiConstants`, `AppConstants`, `RouteConstants` |
| `lib/core/models/` | Cross-surface models: `UserModel`, `ProductModel`, `OrderModel`, `NotificationModel` |
| `lib/core/di/` | `providers.dart` — Riverpod providers (`authRepositoryProvider`, `currentUserProvider`) |
| `lib/core/services/` | `AuthService` (FirebaseAuth-backed), `NotificationService`, `StorageService` |
| `lib/core/theme/` | `AppColors` (mobile palette), `AdminColors`/`AdminTextStyles` (web), spacing, radius, text styles |
| `lib/core/utils/` | `Formatters`, `Helpers`, `Validators` |
| `lib/data/datasources/` | Firestore datasources: `FirestoreUsersDataSource` (watch/upsert user docs) |
| `lib/data/repositories/` | Firebase-backed: `FirebaseAuthRepository`, `FirestoreUsersRepository` (implements domain interfaces) |
| `lib/domain/entities/` | `AppUser` (+ `UserRole` enum) — extended as features land |
| `lib/domain/repositories/` | Abstract interfaces: `AuthRepository`, `UsersRepository` |
| `lib/domain/usecases/` | *(planned)* use cases / business logic — empty today |
| `lib/mobile/layouts/` | `MobileLayout` — 6-tab bottom-nav shell (Mother, Appointment, Home, Chat, Library, Planning) |
| `lib/mobile/routing/` | *(planned)* go_router cards/guards for mobile — empty today |
| `lib/mobile/screens/` | All patient screens (see Mobile Screens below) |
| `lib/mobile/models/` | `JournalEntry` |
| `lib/mobile/widgets/` | `MommoButton`, `MommoTextField`, `SectionHeader`, `StatusBadge`, `JournalEntryCard`, `JournalSection` |
| `lib/web/layouts/` | `DesktopLayout` — sidebar + header + content shell for admin |
| `lib/web/routing/` | *(planned)* admin routing helpers — empty today |
| `lib/web/screens/` | All admin screens (see Web Screens below) |
| `lib/web/widgets/` | `WebSidebar`, `WebHeader`, `MommoDataTable` (sort, pagination, density, filters) |

### Tests

| Directory | Purpose |
|---|---|
| `test/` | **Automated tests** |
| `test/widget_test.dart` | Default widget smoke test |

### Assets

| Directory | Purpose |
|---|---|
| `assets/` | **App assets root** — images, fonts, data files bundled with the app |
| `assets/images/` | Image files (SVG, PNG, etc.) |
| `assets/images/logo.svg` | Project logo (rendered via `flutter_svg`) |
| `assets/images/logo.png` | Raster logo (used by `flutter_launcher_icons`) |

---

### Platform-Specific Directories

#### `android/` — Android Native Project (Gradle + Kotlin)
| Path | Purpose |
|---|---|
| `android/app/build.gradle.kts` | App-level Gradle build (namespace, SDK versions, signing) |
| `android/build.gradle.kts` | Root Gradle build script |
| `android/settings.gradle.kts` | Gradle settings, plugin loader |
| `android/gradle.properties` | Gradle JVM & Android properties |
| `android/local.properties` | Local SDK paths (git-ignored) |
| `android/gradlew` / `gradlew.bat` | Gradle wrapper scripts |
| `android/gradle/wrapper/` | Gradle wrapper JAR + version config |
| `android/app/src/main/kotlin/` | Kotlin source (`MainActivity`) |
| `android/app/src/main/res/` | Android resources (icons, drawables, styles) |
| `android/app/src/main/AndroidManifest.xml` | App manifest (activities, permissions) |
| `android/app/src/debug/` | Debug-mode manifest overrides |
| `android/app/src/profile/` | Profile-mode manifest overrides |

#### `ios/` — iOS Native Project (Xcode + Swift)
| Path | Purpose |
|---|---|
| `ios/Runner/AppDelegate.swift` | iOS app entry point |
| `ios/Runner/SceneDelegate.swift` | Scene lifecycle handler |
| `ios/Runner/Info.plist` | iOS app configuration |
| `ios/Runner/Assets.xcassets/` | App icons (15 PNGs) + launch images |
| `ios/Runner/Base.lproj/` | Storyboards (launch screen, main UI) |
| `ios/Flutter/` | Flutter iOS build configs (xcconfig files) |
| `ios/Runner.xcodeproj/` | Xcode project definition |
| `ios/Runner.xcworkspace/` | Xcode workspace |
| `ios/RunnerTests/` | iOS XCTest unit tests |

#### `web/` — Flutter Web Target
| Path | Purpose |
|---|---|
| `web/index.html` | HTML shell (loads Flutter web engine) |
| `web/favicon.png` | Browser tab icon |
| `web/manifest.json` | PWA manifest (name, colors, icons) |
| `web/icons/` | PWA icons (192px, 512px, standard + maskable) |

#### `windows/` — Windows Desktop (CMake + Win32)
| Path | Purpose |
|---|---|
| `windows/CMakeLists.txt` | Top-level CMake build |
| `windows/flutter/` | Flutter engine CMake + plugin registrant |
| `windows/runner/main.cpp` | WinMain entry point |
| `windows/runner/flutter_window.*` | Flutter view embedding in Win32 |
| `windows/runner/win32_window.*` | Generic Win32 window class |
| `windows/runner/utils.*` | String/DPI utility functions |
| `windows/runner/resources/app_icon.ico` | Windows executable icon |

#### `linux/` — Linux Desktop (CMake + GTK)
| Path | Purpose |
|---|---|
| `linux/CMakeLists.txt` | Top-level CMake build |
| `linux/flutter/` | Flutter engine CMake + plugin registrant |
| `linux/runner/main.cc` | Linux entry point (GTK init) |
| `linux/runner/my_application.*` | GTK application (window, events) |

#### `macos/` — macOS Desktop (Xcode + Swift)
| Path | Purpose |
|---|---|
| `macos/Runner/AppDelegate.swift` | macOS app entry point |
| `macos/Runner/MainFlutterWindow.swift` | NSWindow + Flutter view |
| `macos/Runner/Info.plist` | macOS app configuration |
| `macos/Runner/DebugProfile.entitlements` | Debug entitlements (network, JIT) |
| `macos/Runner/Release.entitlements` | Release entitlements (sandbox) |
| `macos/Runner/Assets.xcassets/` | App icons (7 PNGs) |
| `macos/Runner/Configs/` | Xcode xcconfig files |
| `macos/Flutter/` | Flutter macOS build configs |
| `macos/RunnerTests/` | macOS XCTest unit tests |

---

### Build & Tooling (Auto-Generated)

| Directory | Purpose |
|---|---|
| `build/` | **Build output** — compiled artifacts, assembled assets (git-ignored) |
| `build/flutter_assets/` | Assembled asset bundle (icons, fonts, shaders, manifests) |
| `.dart_tool/` | Dart SDK internal tooling (package resolution, caches) |
| `.idea/` | JetBrains IDE settings (run configs, workspace state) |

---

## Mobile Screens (`lib/mobile/screens/`)

| Path | Purpose |
|---|---|
| `splash/splash_screen.dart` | App splash / entry |
| `auth/login/login_screen.dart` | Patient login |
| `auth/register/register_screen.dart` | Patient registration |
| `home/home_screen.dart` | Home — mood tracker, appointments mini-calendar, My Health card, symptoms |
| `mother/mother_screen.dart` | Mother / vitals — risk banner, vitals form, recent logs, insights |
| `appointments/appointment_screen.dart` | Appointments — month calendar, book/upcoming/past lists |
| `chat/chat_screen.dart`, `chat_list_screen.dart`, `chat_room_screen.dart` | Chat (UI scaffold) |
| `library/library_screen.dart` | Education — featured article, milestones, nutrition |
| `planning/planning_screen.dart` | Family planning — referrals, seminars, checklist |
| `journal/add_journal_sheet.dart`, `view_all_journals_screen.dart` | Journal |
| `notifications/notification_screen.dart` | Notification center |
| `profile/profile_screen.dart` | Profile |

## Web Screens (`lib/web/screens/`)

| Path | Purpose |
|---|---|
| `auth/login/admin_login_screen.dart` | Admin login (`/admin/login`) |
| `auth/register/admin_register_screen.dart` | Admin register (`/admin/register`) |
| `dashboard/admin_dashboard_screen.dart` | KPIs, charts, calendar (`/admin/dashboard`) |
| `patients/patients_screen.dart` | Patient list / search (`/admin/patients`) |
| `patients/patient_detail_screen.dart` | Patient profile (`/admin/patients/:id`) |
| `patients/appointment_detail_screen.dart` | Appointment detail (`/admin/patients/:id/appointment/:appointmentId`) |
| `patients/appointment_edit_screen.dart` | Appointment edit (`.../appointment/:appointmentId/edit`) |
| `appointments/admin_appointments_screen.dart` | Admin appointments calendar (`/admin/appointments`) |
| `staff/staff_screen.dart` | Staff management — stats, list, invite, roles/access panel (`/admin/staff`) |
| `articles/article_data.dart` | Article schema + mock data (status, visibility, featured, pinned) |
| `articles/articles_screen.dart` | Article list w/ status tabs + visibility filters (`/admin/articles`) |
| `articles/article_detail_screen.dart` | Article view (`/admin/articles/:id`) |
| `articles/article_edit_screen.dart` | Article create/edit (`/admin/articles/new`, `/admin/articles/:id/edit`) |
| `services/services_screen.dart` | Service catalog (`/admin/services`) |
| `packages/packages_screen.dart` | Packages (cards + add/edit/archive) (`/admin/packages`) |
| `messages/messages_screen.dart` | Messages (`/admin/messages`) |
| `users/users_screen.dart` | Users / roles (`/admin/users`) |
| `reports/reports_screen.dart` | Reports (`/admin/reports`) |

## Dependencies

| Package | Version | Purpose |
|---|---|---|
| `flutter` (SDK) | ^3.13.1 | Core Flutter framework |
| `cupertino_icons` | ^1.0.8 | iOS-style icons |
| `flutter_svg` | ^2.0.10+1 | SVG image rendering (`assets/images/logo.svg`) |
| `google_fonts` | ^6.2.1 | Inter + serif/rounded typography (mobile & admin) |
| `fl_chart` | ^0.69.2 | Admin dashboard/reports charts |
| `intl` | ^0.19.0 | Date/number formatting |
| `go_router` | ^14.8.1 | Web admin navigation (`/admin/**`) |
| `firebase_core` | ^4.14.0 | Firebase init (mobile + web) |
| `firebase_auth` | ^6.6.1 | Patient + admin authentication |
| `cloud_firestore` | ^6.9.0 | Primary database (patients, appointments, articles, ...) |
| `firebase_storage` | ^13.5.0 | Image/document uploads |
| `firebase_messaging` | ^16.6.0 | Push notifications (patients) |
| `flutter_riverpod` | ^2.6.1 | State management + DI (providers in `lib/core/di/`) |
| `flutter_lints` (dev) | ^6.0.0 | Recommended lint rules |
| `flutter_launcher_icons` (dev) | ^0.14.3 | Generates app icons from `assets/images/logo.png` |

---

## Firebase (`firebase/`)

| Path | Purpose |
|---|---|
| `firebase/firebase.json` | Project config (rules + functions deploy hooks) |
| `firebase/firestore.rules` | **RBAC middleware** — patient vs staff vs admin access per collection |
| `firebase/firestore.indexes.json` | Composite indexes for Firestore queries |
| `firebase/storage.rules` | Storage access (public images, private patient docs) |
| `firebase/functions/` | Cloud Functions (TypeScript, Node 20) |
| `firebase/functions/src/admin.ts` | firebase-admin init + export of auth/firestore/storage |
| `firebase/functions/src/controllers/auth.ts` | Role claims (`patient`/`staff`/`admin`) on sign-up/sign-in; the unauthenticated `setUserRole` endpoint was removed |
| `firebase/functions/src/controllers/articles.ts` | Scheduled `draft→published` promotion |
| `firebase/functions/src/controllers/appointments.ts` | Push notification to patient when appointment created |
| `firebase/functions/src/models/` | TS interfaces (`RoleClaims`, `StaffInvitation`) |
| `firebase/functions/src/index.ts` | Function exports entry |

Firestore collections used by the client and rules: `users`, `patients` (+`vitals`, `appointments` subcollections), `articles`, `article_categories`, `staff`, `staff_invitations`, `services`, `packages`, `conversations`, `notification_log`, `audit_log`.

---

## How It All Fits Together

Mommolife is a **multi-platform Flutter app** targeting Android, iOS, Web, Windows, Linux, and macOS from a single Dart codebase, backed by a **serverless Firebase stack**.

1. **Entry** — `lib/main.dart` runs `Firebase.initializeApp()` (guarded — falls back to mock-data mode when the project isn't linked yet), wraps the app in `ProviderScope`, then runs `kIsWeb ? const WebApp() : const MobileApp()`.
2. **Data flow** — screens read/write through `domain/repositories` interfaces → `data/repositories` implementations → `datasources` (Firestore) → Firebase. Security is enforced by **`firestore.rules`** (RBAC via custom role claims), not by the client.
3. **Web (admin)** — `WebApp` mounts `MaterialApp.router` with `appRouter` (go_router). Routes inside the `ShellRoute` render inside `DesktopLayout` (sidebar + header + content). Pages use `MommoDataTable`, `AdminColors`, and custom article/staff/… screen widgets.
4. **Mobile (patients)** — `MobileApp` mounts a `MaterialApp` with named routes (`/splash`, `/login`, `/register`, `/app`) wrapping `MobileLayout` (6-tab bottom nav). Screens use `AppColors` and shared `Mommo…` primitive widgets.
5. **Shared core** — both surfaces consume `lib/core` (theme tokens, DI providers, services, utils). `lib/data` and `lib/domain` are the layered bridge to Firebase; as features are ported from mock data, each one gets entities → datasource → repository → Riverpod notifier.
6. **Server-side logic** — Cloud Functions (TypeScript) handle what can't live client-side: custom claims on user creation, scheduled article publishing, push on appointment creation. Admin utilities (role promotion) are exposed as HTTP endpoints.
7. **Platforms** — each platform directory (`android/`, `ios/`, etc.) provides only the native host that bootstraps the Flutter engine. Linking a Firebase project requires `flutterfire configure` to generate `firebase_options.dart` (and platform config files).

All platform directories are scaffolding from `flutter create` and will grow as platform-specific customizations are needed.
