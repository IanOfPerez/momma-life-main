# mommolife

**MommaLife** — a pregnancy companion platform built as a **single Flutter codebase** with two surfaces:

| Surface | Platform | Users | Entry point |
|---|---|---|---|
| **MommaLife Mobile** | Flutter (iOS/Android/desktop) | Expecting mothers (patients) | `lib/app/mobile_app.dart` |
| **MommaLife Admin** | Flutter Web | Clinicians, staff, content managers | `lib/app/web_app.dart` |

The same Dart code powers both. `lib/main.dart` initializes Firebase, wraps the app in Riverpod's `ProviderScope`, and picks the entry point at runtime via `kIsWeb`:

```dart
runApp(ProviderScope(child: kIsWeb ? const WebApp() : const MobileApp()));
```

Both surfaces share `lib/core` (theme, models, DI, services, utils) while keeping mobile UX and admin UX independent under `lib/mobile/` and `lib/web/`. Firebase (Auth + Firestore + Storage + FCM) is the server-side platform, with off-device logic in Cloud Functions.

> **Implementation status (1 Dec 2026):** See [`docs/system-audit-2026-12-01.md`](docs/system-audit-2026-12-01.md) for the gap assessment and fix log. The prediction API is wired through `--dart-define=RISK_API_BASE_URL=...`; without it the app uses the local rule fallback. Clinic-first patient logins are created by the admin Add Patient flow; the patient must change the temporary password on first login. The Firestore rules were tightened for chat, notifications, appointments, and transactions — deploy them with `firebase deploy --only firestore` before testing.
>
> For a local two-window demo, open the admin app normally and the patient app at `http://localhost:<port>/?surface=mobile`. Use a different port or browser profile for the patient tab so the two Firebase Auth sessions do not share browser storage.

---

## 1. System Overview

Both clients are built in **Flutter**, sharing one codebase family: mobile targets patients, Flutter Web targets admin staff. Unlike an early "two separate apps" plan (see §6), the project settled on a **single package with per-platform feature folders** — this removes duplicated dependency management while still keeping mobile and admin screens fully independent. The backend is a **serverless Firebase stack** rather than a self-hosted server.

```
┌─────────────────────┐     ┌─────────────────────┐
│  MommaLife Mobile    │     │   MommaLife Admin    │
│  (lib/mobile/ −      │     │  (lib/web/ − admin)  │
│   patients)          │     │                     │
└──────────┬───────────┘     └──────────┬───────────┘
           │                            │
           │   share lib/core/ + data/ +│
           │    domain/ (Firestore SDK) │
           └──────────────┬─────────────┘
                          ▼
   ┌────────────────────────────────────────────────┐
   │                    Firebase                    │
   │  ├─ Auth      (patients + staff, email/password)│
   │  ├─ Firestore (users + docs per feature; roles │
   │  │             live in users/{uid}.role)       │
   │  ├─ Storage   (article images, avatars)        │
   │  ├─ FCM       (push to patients)               │
   │  └─ Cloud Functions (TS: scheduled article     │
   │             publishing, appointment push)      │
   └────────────────────────────────────────────────┘
   Access control = Firestore Security Rules (RBAC)
```

**Stack**
- **Clients:** Flutter + Riverpod (state) + go_router (navigation) + Firebase SDKs (auth, firestore, storage, messaging)
- **Backend:** serverless Firebase — **Auth, Firestore, Storage, Cloud Messaging, Cloud Functions (TypeScript)**
- **Access control:** Firestore Security Rules (patient vs staff vs admin)

> Flutter Web is a good fit for an internal/authenticated admin tool, not for a public SEO-heavy marketing site. If MommaLife ever needs a public marketing site, keep that in plain HTML/Next.js separately.

---

## 2. Repository Layout

Single Flutter package. Managed by one `pubspec.yaml`; no Melos workspace.

```
mommolife/
├── lib/
│   ├── main.dart                 # Firebase init + ProviderScope + kIsWeb ? WebApp() : MobileApp()
│   ├── app/
│   │   ├── mobile_app.dart       # Patient app root (MaterialApp + named routes)
│   │   └── web_app.dart          # Admin app root (MaterialApp.router)
│   │
│   ├── core/                     # Shared across mobile + web
│   │   ├── config/               # Environment + app config (AppConfig, Environment)
│   │   ├── constants/            # API / app / route constants
│   │   ├── models/               # Cross-surface models (User, Product, Order, ...)
│   │   ├── di/                   # Riverpod providers (authRepository, currentUser)
│   │   ├── router/               # go_router config (web routes live here today)
│   │   ├── services/             # auth (FirebaseAuth) / notification / storage services
│   │   ├── theme/                # AdminColors + AppColors, spacing, radius, text
│   │   └── utils/                # formatters, helpers, validators
│   │
│   ├── data/                     # Data access (Firestore-backed, layered)
│   │   ├── datasources/          # FirestoreUsersDataSource (watch/upsert users)
│   │   └── repositories/         # FirebaseAuthRepository, FirestoreUsersRepository
│   │
│   ├── domain/                   # Entities + business logic (scaffolded)
│   │   ├── entities/             # AppUser (+ UserRole)
│   │   ├── repositories/         # AuthRepository, UsersRepository (interfaces)
│   │   └── usecases/             # EMPTY - (planned)
│   │
│   ├── mobile/                   # Patient app (mobile/desktop)
│   │   ├── layouts/              # MobileLayout (6-tab bottom nav shell)
│   │   ├── routing/              # EMPTY - (planned) go_router for mobile
│   │   ├── screens/              # auth, home, mother, appointments, chat, etc.
│   │   ├── models/               # e.g. JournalEntry
│   │   └── widgets/              # MommoButton, MommoTextField, cards, badges
│   │
│   └── web/                      # Admin app (Flutter Web)
│       ├── layouts/              # DesktopLayout (header + sidebar + content)
│       ├── routing/              # EMPTY - (planned) local routing helpers
│       ├── screens/              # dashboard, patients, articles, staff, etc.
│       └── widgets/              # WebSidebar, WebHeader, MommoDataTable
│
├── firebase/                     # Firebase project (serverless backend)
│   ├── firestore.rules           # RBAC: patient vs staff vs admin
│   ├── storage.rules             # Storage access (public images, private docs)
│   ├── firestore.indexes.json    # Composite indexes
│   └── functions/                # Cloud Functions (TypeScript, Node 20)
│       └── src/                  # controllers (auth, articles, appointments), models
│
├── assets/                       # images (logo.svg, logo.png)
├── test/                         # widget tests
├── android/ ios/ web/ windows/ linux/ macos/
│                                 # platform shells from flutter create
├── README.md                     # this file
├── architect.md                  # deep-dive architecture notes
└── todo.md                       # build-order checklist
```

**Current state notes:**
- The Firebase project (`mommalife-a90aa`) is linked: `lib/firebase_options.dart` exists (Android `com.mommalife.com` + Web), Firestore rules/indexes are deployed, and the **auth slice is live** — login/register auto-provision the `users/{uid}` doc, `currentUserProvider` merges Auth identity with the doc role, and the web admin area guards `/admin/**` for staff/admin (roles from the Firestore doc). Setup steps: `docs/firebase-setup.md`.
- Feature screens still render mock/local data until each feature is ported to its Firestore-backed repository.
- `Firebase.initializeApp()` is guarded — if the project isn't linked yet (no `firebase_options.dart`/platform config), the app runs in mock-data mode.
- Web uses go_router (`lib/core/router/app_router.dart`). (planned) to move mobile onto go_router too.

---

## 3. Mobile App — `lib/mobile/` (Patients)

`lib/app/mobile_app.dart` bootstraps a `MaterialApp` with named routes, themed by `lib/core/theme/app_colors.dart` (soft cream/warm palette).

### 3.1 Folder Structure

Current layout with **`(planned)`** markers for structure that still needs to be added:

```
lib/mobile/
├── layouts/
│   └── mobile_layout.dart        # 6-tab bottom-nav shell (Mother, Appointment,
│                                 #   Home, Chat, Library, Planning)
├── routing/                      # EMPTY - (planned) go_router for mobile
│   └── (router config + guards)  # (planned)
├── screens/
│   ├── splash/                   # SplashScreen
│   ├── auth/
│   │   ├── login/                # LoginScreen
│   │   └── register/             # RegisterScreen
│   ├── home/                     # HomeScreen (mood tracker, health card,
│   │                             #   symptoms, calendar mini-view)
│   ├── mother/                   # MotherScreen (vitals logging, risk banner,
│   │                             #   logs, insights)
│   ├── appointments/             # AppointmentScreen (calendar + list)
│   ├── chat/                     # ChatScreen, ChatListScreen, ChatRoomScreen
│   ├── library/                  # LibraryScreen (articles, milestones, tips)
│   ├── planning/                 # PlanningScreen (family planning, seminars)
│   ├── journal/                  # AddJournalSheet, ViewAllJournalsScreen
│   ├── notifications/            # NotificationScreen
│   └── profile/                  # ProfileScreen
│   └── (data/)                   # (planned) per-feature data sources/repos
│   └── (domain/)                 # (planned) entities + usecases
│   └── (providers/)              # (planned) Riverpod providers / notifiers
├── models/
│   └── journal_entry.dart
└── widgets/
    ├── mommo_button.dart
    ├── mommo_text_field.dart
    ├── section_header.dart
    ├── status_badge.dart
    ├── journal_entry_card.dart
    └── journal_section.dart
```

### 3.2 Mobile Screen Map

| Flow | Screens | Status |
|---|---|---|
| **Auth** | Splash → Login / Register | ✅ built |
| **Home** | Dashboard (mood tracker, health summary, symptoms, appointment countdown) | ✅ built |
| **Mother / Vitals** | Risk banner, vitals form (BP, blood sugar, temp, mood), recent logs, insights | ✅ built |
| **Appointments** | Month calendar, book/upcoming/past lists | ✅ built (detail/reschedule: planned) |
| **Chat** | Conversation list, chat room | ✅ built (real-time: planned) |
| **Library / Education** | Featured article, milestones grid, nutrition section | ✅ built (article detail + bookmarks: planned) |
| **Family Planning** | Referrals, seminars, pre-conception checklist | ✅ built |
| **Journal** | Add journal sheet, view all entries | ✅ built |
| **Notifications** | Notification center | ✅ built (push: planned) |
| **Profile** | Profile screen | ✅ built |
| **OTP + Onboarding** | OTP verify, due-date setup, health profile | (planned) |

---

## 4. Web Admin — `lib/web/` (Flutter Web)

`lib/app/web_app.dart` bootstraps `MaterialApp.router` with the go_router config in `lib/core/router/app_router.dart`. Pages are wrapped in `DesktopLayout` (sidebar + header + content area).

### 4.1 Folder Structure

```
lib/web/
├── layouts/
│   └── desktop_layout.dart       # Sidebar + header + content shell
├── routing/                      # EMPTY - (planned) local routing helpers
├── screens/
│   ├── auth/
│   │   ├── login/                # AdminLoginScreen
│   │   └── register/             # AdminRegisterScreen
│   ├── dashboard/                # AdminDashboardScreen (KPIs, charts)
│   ├── patients/                 # PatientsScreen, PatientDetailScreen,
│   │                             #   AppointmentDetailScreen, AppointmentEditScreen
│   ├── appointments/             # AdminAppointmentsScreen
│   ├── articles/                 # ArticlesScreen (list), ArticleDetailScreen
│   │                             #   (view), ArticleEditScreen (create/edit),
│   │                             #   ArticleData (schema + mock data)
│   ├── staff/                    # StaffScreen (list, invite, roles)
│   ├── services/                 # ServicesScreen
│   ├── packages/                 # PackagesScreen
│   ├── messages/                 # MessagesScreen
│   ├── users/                    # UsersScreen
│   └── reports/                  # ReportsScreen
└── widgets/
    ├── web_sidebar.dart
    ├── web_header.dart
    └── mommo_data_table.dart
```

### 4.2 Admin Routes (`lib/core/router/app_router.dart`)

| Path | Page | Status |
|---|---|---|
| `/admin/login` | `AdminLoginScreen` | ✅ |
| `/admin/register` | `AdminRegisterScreen` | ✅ |
| `/admin/dashboard` | `AdminDashboardScreen` | ✅ |
| `/admin/patients` | `PatientsScreen` | ✅ |
| `/admin/patients/:id` | `PatientDetailScreen` | ✅ |
| `/admin/patients/:id/appointment/:appointmentId` | `AppointmentDetailScreen` | ✅ |
| `/admin/patients/:id/appointment/:appointmentId/edit` | `AppointmentEditScreen` | ✅ |
| `/admin/staff` | `StaffScreen` | ✅ |
| `/admin/appointments` | `AdminAppointmentsScreen` | ✅ |
| `/admin/location` | placeholder ("Coming Soon") | ⏳ |
| `/admin/services` | `ServicesScreen` | ✅ |
| `/admin/packages` | `PackagesScreen` | ✅ |
| `/admin/messages` | `MessagesScreen` | ✅ |
| `/admin/articles` | `ArticlesScreen` | ✅ |
| `/admin/articles/new` | `ArticleEditScreen` (create) | ✅ |
| `/admin/articles/:id` | `ArticleDetailScreen` (view) | ✅ |
| `/admin/articles/:id/edit` | `ArticleEditScreen` (edit) | ✅ |
| `/admin/users` | `UsersScreen` | ✅ |
| `/admin/reports` | `ReportsScreen` | ✅ |

### 4.3 Admin Page Map

| Section | Pages |
|---|---|
| **Auth** | Login, Register |
| **Dashboard** | KPI overview, availability, services, calendar, upcoming appointments |
| **Patients** | List (search/filter) → Profile (about, vitals, appointments, transactions) |
| **Appointments** | Calendar view, per-patient appointment detail/edit |
| **Articles (CMS)** | List (status/visibility filters, table/card views) → Create / Edit / View — full publishing fields (draft/scheduled/published/archived, published_at, featured, pinned, visibility) |
| **Staff** | Stats overview, list, invite/get staff, roles & access panel |
| **Services** | Service catalog (price, duration, category) |
| **Packages** | Package cards + add/edit/archive |
| **Messages** | Messages screen |
| **Users** | User list, role/status management |
| **Reports** | Reports screen (analytics) |
| **Location** | Placeholder — (planned) |

### 4.4 Roles & Permissions (RBAC, planned)

Enforced client-side + server-side. Roles: **Super Admin / Doctor / Nurse / Content Editor / Support Staff** (see `lib/web/screens/staff` access panel).

---

## 5. Backend — Firebase (serverless)

No self-hosted server. **Firebase** provides auth, the database, storage, push, and serverless functions in one platform. The app talks to Firestore directly; **Firestore Security Rules** enforce RBAC.

**Firebase services**
- **Auth** — email/password for both patients and staff. Identity comes from Auth; the app **role** (`patient` / `staff` / `admin`) is read from the Firestore doc `users/{uid}` (on the free Spark plan custom Auth claims can't be deployed, so the doc is the role source). Promoting a user to admin = setting `role: "admin"` on that doc.
- **Firestore** — primary database. Collections: `users`, `patients` (+ `vitals`, `appointments` subcollections), `articles`, `article_categories`, `staff`, `staff_invitations`, `services`, `packages`, `conversations`, `notification_log`, `audit_log`.
- **Storage** — article images / avatars (public) + patient documents (private, owner+staff).
- **Cloud Messaging (FCM)** — push notifications to patients.
- **Cloud Functions** (TypeScript, `firebase/functions/`) — role claims, scheduled article publishing, push on appointment creation (scaffolded; requires the paid Blaze plan to deploy).

> Full, repeatable setup steps (project creation, `flutterfire configure`, rules/indexes deploy, granting admin) are in **[docs/firebase-setup.md](docs/firebase-setup.md)**.

**Security model**

Firestore Security Rules (`firebase/firestore.rules`) are the access layer:
- Roles are resolved **from the `users/{uid}` document** (rules use `get()` on it — doc-based, not custom claims), so they match the app's role source, apply instantly, and work on the free Spark plan. Claims-based variant is kept commented for a possible Blaze migration.
- `users/{id}` — owner read/write; staff read all; admin can change roles; owners can only `create` their own doc as `patient` (no self-promotion).
- `patients/{id}` + subs — owner or staff.
- `articles` — published = public read; all writes staff-only.
- `staff`, `staff_invitations` — admin only.
- `services`, `packages` — public read, staff write.

**Core entities:** `AppUser` (role: patient/staff/admin), then per-feature: `PregnancyProfile`, `Appointment`, `HealthMetricEntry`, `Article`, `Notification`, `AuditLog` (added as features are ported).

---

## 6. Why This Structure Scales

1. **One language, one team** — Dart/Flutter across mobile and web means engineers can move between both surfaces; there's no "the web team does things differently" drift.
2. **Shared `lib/core` + `lib/domain` eliminates duplication** — theme tokens (`AppColors`/`AdminColors`), domain interfaces, DI providers, and utilities are written once and consumed by both surfaces.
3. **Per-surface feature folders keep them independent** — `lib/mobile` and `lib/web` evolve independently (own screens, own widgets) without a single app's widget tree becoming a tangle of `if (kIsWeb)` branches.
4. **Serverless backend means zero server maintenance** — Firebase scales automatically; Cloud Functions only run for off-device logic. No monorepo infra to run.
5. **Clear data/domain/presentation separation** — swap data sources (Firestore → REST) or state management without touching UI layers.
6. **RBAC enforced in Firestore rules** — security lives in one declarative rules file, not scattered across controllers.

---

## 7. Suggested Build Order (MVP → Scale)

Current state: Firebase is linked and the **auth slice is live** (login/register auto-provision user docs; roles from the Firestore doc; web admin guard in place). The UI shell for both surfaces is still on mock/local data. **Next: port the first feature end-to-end to Firestore.**

1. ✅ App shell for both surfaces (theme, entry points, layouts, routing)
2. ✅ Mobile core screens (auth, home, mother/vitals, appointments, chat, library, planning, journal, notifications, profile)
3. ✅ Admin core screens (dashboard, patients, appointments, services, packages, messages, users, reports) + **Articles CMS** + **Staff management**
4. ✅ **Firebase foundation** — deps wired, guarded init, Riverpod DI, `AppUser` entity + Auth/Users repos, Firestore rules, storage rules, Cloud Functions scaffold
5. ✅ **Link Firebase project** — project `mommalife-a90aa`; `flutterfire configure` → `lib/firebase_options.dart` (Android + Web); Firestore `(default)` (asia-southeast1, Production); Email/Password auth; `firebase deploy --only firestore` (rules + indexes live). Process: `docs/firebase-setup.md`
6. 🔜 **Vertical slice** — port one feature end-to-end (e.g. Vitals or Appointments): entity → datasource → repository → Riverpod notifier → screen
7. 🔜 **Port remaining screens** — patients, appointments, articles CMS, staff, services/packages, messages, journal, notifications → Firestore
8. ✅ **Auth guards** — `/admin/**` redirect when not staff (roles from Firestore doc, not claims); mobile splash routes by auth state
9. 🔜 **Storage + FCM** — article image upload, patient push (reminders, high-risk alert)
10. 🔜 **Admin gaps** — Location screen, article categories/tags, notification broadcasts, settings
11. 🔜 Hardening — offline persistence, composite indexes, rules stress-test, emulator tests

More detail in `todo.md`.
