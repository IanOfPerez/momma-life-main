# MommaLife — Development TODO

> Tracked from the actual codebase + README architecture.
> Single Flutter package: `lib/mobile/` (patients) + `lib/web/` (admin) share `lib/core/`.
> Backend: **serverless Firebase** (Auth, Firestore, Storage, FCM) + Cloud Functions (TypeScript) in `firebase/functions/`. Firebase setup process: `docs/firebase-setup.md`.

---

## Phase 1: Foundation (High Priority)

### App Shell
- [x] `lib/main.dart` — Firebase init (guarded) + `ProviderScope` + `kIsWeb ? WebApp() : MobileApp()`
- [x] `lib/app/mobile_app.dart` — MaterialApp + named routes, cream/warm theme
- [x] `lib/app/web_app.dart` — MaterialApp.router via go_router
- [x] Shared theme: `lib/core/theme/` (`AppColors`, `AdminColors`, spacing, radius, text styles)
- [x] Typography: Inter + Serif headings (Playfair-inspired) via `google_fonts`
- [x] Shared widgets: `MommoButton`, `MommoTextField`, `SectionHeader`, `StatusBadge` (mobile)
- [x] Dependencies: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `flutter_riverpod`

### Repository / Layout
- [x] `lib/core/` — config, constants, models, di, router, services, theme, utils
- [x] `lib/core/di/providers.dart` — Riverpod providers (`authRepositoryProvider`, `currentUserProvider`)
- [x] `lib/mobile/` — layouts, screens, widgets, models
- [x] `lib/web/` — layouts, screens, widgets
- [x] `lib/data/` — `datasources/` + `repositories/` (Firestore-backed)
- [x] `lib/domain/` — `entities/`, `repositories/`, `usecases/` scaffolded
- [ ] `core/config/` — env flavors (dev/staging/prod) wired to `Environment`
- [ ] `core/router/` — mobile go_router config + guards (`lib/mobile/routing/` is empty)

### Design System
- [x] `AppColors`: primary `#A84A3B`, warmBrown `#A4655B`, blush `#F8E7E7`, cream `#FDF6F0`, dustyRose `#EBD8CE`, coral `#E28C7D`, accent `#F2A090`
- [x] `AdminColors` (web admin palette) + `AdminTextStyles`
- [x] Shared controls: `MommoButton`, `MommoTextField`, `SectionHeader`, `StatusBadge`
- [x] Web table: `MommoDataTable` (sorting, pagination, density, filters)

### Firebase Backend
- [x] `firebase/` project scaffold — `firebase.json`, `firestore.rules`, `firestore.indexes.json`, `storage.rules`
- [x] `firebase/functions/` — Cloud Functions (TypeScript, Node 20) builds clean
- [x] Auth role claims function (`beforeUserCreated`/`beforeUserSignedIn`)
- [x] Removed unauthenticated `setUserRole` endpoint; role changes must go through an authenticated admin flow / the Users screen
- [x] Scheduled `draft→published` article promotion function
- [x] Push-on-appointment function (`notifyPatientOnAppointment`)
- [x] Link Firebase project (`mommalife-a90aa`): `firebase init` + `flutterfire configure` → `lib/firebase_options.dart` (Android + Web); Firestore `(default)` (asia-southeast1, Production); Email/Password auth; `firebase deploy --only firestore` (rules + indexes live). Process documented in `docs/firebase-setup.md`
- [x] Seed dev data — `firebase/functions/scripts/firestore_seed.ts` (Auth + Firestore) now seeds the full stack: users, staff, staff_invitations, patients, pregnancies (physical-nesting, incl. 1 repeat/delivered), vitals, symptoms, journals, appointments, transactions, services, packages, article_categories, articles, lab_reports(+results), urinalysis_reports, events(+participants), conversations(+messages), notification_log, settings, audit_log. Idempotent (deterministic ids + `set-iff-missing`); `--force`, `--purge` (preserves the real admin), `--env prod --confirm-prod` guards. See `docs/database-seeding.md`

---

## Phase 2: Data & Domain Layer (High Priority — NEXT)

- [x] `lib/domain/entities/app_user.dart` — `AppUser` + `UserRole` enum
- [x] `lib/domain/repositories/` — interfaces: `AuthRepository`, `UsersRepository`
- [x] `lib/data/datasources/firestore_users_datasource.dart` — watch/upsert user docs
- [x] `lib/data/repositories/` — `FirebaseAuthRepository`, `FirestoreUsersRepository`
- [x] `lib/core/services/auth_service.dart` — FirebaseAuth-backed (login/register/logout/authState)
- [x] `lib/domain/usecases/` — business logic per feature (`SaveAppointment`)
- [x] Port feature entities: `Patient`, `Appointment`, `HealthMetricEntry`, `MoodEntry`, `Article`, `Category`, `Notification`, `StaffMember`, `Service`, `Package` (`lib/domain/entities/`)
- [x] Per-feature datasources + repositories (appointments, articles, vitals, users, chat, references [services/packages/staff]) + providers in `lib/core/di/providers.dart`
- [ ] **Mobile navigation** — migrate from `MaterialApp` named routes to go_router in `lib/core/router` (shared with web)
- [ ] Offline persistence for mobile (Firestore `enablePersistence`)

---

## Phase 3: Authentication (High Priority)

### Mobile Auth
- [x] Login screen (username/password, forgot-password link, create-account link)
- [x] Register screen (full name, contact, email, username, password, confirm)
- [x] Wire login/register screens to `AuthService` + Riverpod — auto-provision the `users/{uid}` doc on first login (`ensureUserExists`, preserves pre-assigned roles)
- [x] Session/role state via `AuthService` + `currentUserProvider` — merges Auth identity with the Firestore doc role (`users/{uid}.role`)
- [ ] OTP verification screen
- [ ] Onboarding flow: welcome slides, due-date setup, health profile setup

### Admin Auth
- [x] Login screen (`/admin/login`)
- [x] Register screen (`/admin/register`)
- [x] Wire admin login/register to `AuthService` (staff access is granted by an admin editing the Firestore role, not by registering)
- [ ] Forgot-password screen
- [x] Auth guards in go_router + role-based redirect after login (`/admin/**` requires staff/admin — role read from the Firestore `users/{uid}` doc; non-staff bounce back to `/admin/login`)
- [x] **Server-side RBAC** — `firestore.rules` resolve the role from the `users/{uid}` doc (`get()`/`exists()`), matching the app's role source; users may only `create` their own doc as `patient` (no self-promotion). Claims-based variant kept commented for a future Blaze migration.

---

## Phase 4: Core Features — Mobile (Medium Priority)

### Bottom Navigation
- [x] 6-tab bottom nav: Mother, Appointment, Home, Chat, Library, Planning
- [x] Tab switching with active styling (primary color + blush bg)
- [x] Hide nav on Login/Register/onboarding routes

### Home / Dashboard
- [x] Header — avatar initials, greeting, notification bell
- [x] Mood tracker — 5 moods + notes + "Log Mood"
- [x] Appointments mini-calendar — month grid, countdown ("Appointment in X Days")
- [x] My Health card — pregnancy term, trimester progress, days left, EDD
- [x] Symptoms card — emoji icons + weekly tip

### Mother / Vitals
- [x] Risk level banner (Low / Medium / High color coding)
- [x] Vitals form (BP, blood sugar, temp, mood, save log)
- [x] Recent logs list
- [x] Insights & recommendations card

### Pregnancy Tracker
- [ ] Week-by-week detail screen
- [ ] Baby size visual comparator
- [ ] Symptom checklist
- [ ] Milestone timeline

---

## Phase 5: Appointments (Medium Priority)

### Mobile
- [x] Full calendar view with month navigation
- [x] Booked-date highlighting
- [x] Booking flow entry ("Book Appointment")
- [x] Upcoming list (status badges: Confirmed/Pending)
- [x] Past appointments collapsible (Completed)
- [x] **Book Appointment screen** (mobile) — date/time picker, service + provider select
- [x] Calendar shows the patient's **scheduled appointments** as real markers (loads from the appointments repo, day grid tappable)
- [x] Appointment detail screen (bottom sheet w/ status, mode, provider)
- [x] Reschedule/Cancel flow (modal with reason)

### Admin
- [x] Appointments screen (`/admin/appointments`)
- [x] Per-patient appointment detail (`/admin/patients/:id/appointment/:appointmentId`)
- [x] Appointment edit screen (incl. `/.../edit` route)
- [x] **Appointment view screen** — `View` row action wired to the detail route
- [x] **Appointment edit persists** — writes back through the appointments repo to Firestore `patients/{id}/appointments/{id}`
- [x] **Cancel appointment modal** (status → `Cancelled`, reason) from list
- [x] **Create appointment from scratch** — "New Appointment" dialog (patient/service/midwife/mode/date/time)
- [x] Walk-in booking support (`walkIn == true`) from the mobile booking flow
- [ ] Day/week/month calendar views
- [ ] Provider assignment + status tracking (confirmed/completed/no-show)

---

## Phase 6: Health Tracking (Medium Priority)

### Mobile
- [x] Health dashboard overview (aggregate vitals)
- [x] Weight log + trend chart (fl_chart)
- [x] Blood pressure log + trend chart
- [x] Symptom log
- [x] Kick counter screen
- [x] Contraction timer
- [ ] Offline-first with local cache (sync to backend later)

### Admin
- [x] Patient health view (history + logged metrics) inside `PatientDetailScreen`
- [x] **Health Logs section in Patient Detail** — new tab section showing mobile vitals logs with **predicted results** (riskLevel + predictions per log)
- [x] **Dashboard: High-Risk Patients card/section** — top patients ranked by latest vitals risk level (from mobile vitals)
- [x] **Prediction engine** — rule-based vitals scoring (BP/blood-sugar/temp thresholds) → `low`/`medium`/`high`; upgradeable to a Cloud Function `predictVitalsRisk`
- [x] Admin: enter vitals for a patient (`loggedFrom == staff`)

---

## Phase 7: Chat / Messaging (Medium Priority)

### Mobile
- [x] Conversation list (screen scaffold exists)
- [x] Chat screen — header w/ online status, bubbles (warmBrown/white), input+send (scaffold exists)
- [x] **Send message works** — input text posts a message bubble that persists to `conversations/{id}/messages`; chat list `lastMessage` preview + unread badge update
- [ ] WebSocket/SSE real-time messaging + unread badges

### Admin
- [x] Messages screen (`/admin/messages`)
- [x] **Send button wired** — reply to a patient thread, persists + updates preview
- [x] Reply/thread + provider routing

### One-on-One Privacy (1:1)
- [x] Per-staff conversation IDs (`conv-{patientId}-{staffId}`) — each staff-patient pair has a unique thread
- [x] `staffId` field added to `ChatConversation` entity + Firestore docs
- [x] `getOrCreateConversation` queries by both `patientId` AND `staffId`
- [x] `watchConversations` filters by `participantIds` — no more unfiltered `clinicInbox`
- [x] Firestore rules: removed `isStaff()` blanket access — only participants can read/write
- [x] Seed/demo data updated for per-staff conversations
- [x] Migration script: `firebase/functions/scripts/migrate_chat_to_per_staff.ts`
- [x] `database_structure.md` updated with new schema + access control docs

---

## Phase 8: Education / Library & Articles CMS (Medium Priority)

### Mobile
- [x] Featured article card, search bar, weekly milestones grid, nutrition section
- [ ] Article detail screen (reuse web `ArticleDetailScreen` data model)
- [ ] Bookmarks / saved articles

### Admin (CMS) — ✅ BUILT
- [x] `lib/web/screens/articles/` — `ArticleData` schema + mock data
- [x] Article list (`/admin/articles`) — status tabs, visibility filter, table/card views
- [x] Create article (`/admin/articles/new`)
- [x] View article (`/admin/articles/:id`)
- [x] Edit article (`/admin/articles/:id/edit`) — title, slug, excerpt, content, images, author, category, status, visibility, featured/pinned
- [ ] Category/tag management screen
- [ ] Rich text editor (blocks) instead of plain textarea
- [ ] Real API persistence (wire to backend content module)

---

## Phase 9: Family Planning (Low Priority)

### Mobile
- [x] Referral card + "Book Consultation"
- [x] Upcoming seminars horizontal scroll
- [x] Pre-conception checklist (6 items) — **REMOVE** this section
- [ ] **Book Consultation redirects to Book Appointment** (dead-end `onPressed` today)
- [ ] **Upcoming seminars are clickable** → event detail screen (from `events` collection) + Register → participant registration / booking
- [ ] Seminars pulled from Firestore `events` (published), not hardcoded

---

## Phase 10: Staff & Admin Extras (Low Priority)

### Staff Management — ✅ BUILT
- [x] `lib/web/screens/staff/staff_screen.dart` — stats row, search, table
- [x] Roles & permissions access panel (Admin/Doctor/Nurse/Midwife/Content Editor/Staff)
- [x] Invite staff sheet
- [ ] Persist staff to backend + server-side RBAC

### Staff Dashboard, POS & Front Desk
- [ ] **Staff dashboard** — per-role KPIs (today's appointments, walk-ins, high-risk patients, queue)
- [ ] **Staff POS / Walk-in nav item + screen** (`/admin/pos`) — staff manage **appointments and walk-in patients**: new walk-in (auto-create patient), book, check-in, queue, collect payment
- [ ] Out-of-hours / self-service login mapping for staff accounts

### Admin Gaps
- [ ] Location screen (`/admin/location` — placeholder)
- [ ] Settings (clinic profile, notification templates, integrations) — wire header gear
- [ ] Audit log
- [ ] **Header: Settings screen** (`/admin/settings`) from the gear icon (dead today)
- [ ] **Header: notification dropdown panel** (bell icon) — list `notification_log`, read/unread, mark-all-read
- [ ] **Header: profile menu + Profile screen** (avatar → name/role, profile edit)
- [ ] **Header/Sidebar: real logout** — Firebase `signOut()` + redirect, not just `context.go('/admin/login')`

---

## Phase 11: Notifications & Analytics (Low Priority)

### Notifications
- [x] `firebase_messaging` deps + push-on-appointment Cloud Function scaffold
- [x] Notification center screen (mobile scaffold)
- [ ] FCM token storage + `requestPermission` wiring (mobile)
- [ ] Admin: compose broadcast (push/email/SMS)
- [ ] Admin: audience targeting + scheduled sends
- [ ] Admin: notification history log

### Analytics
- [x] Dashboard KPIs + charts (fl_chart) in `AdminDashboardScreen`
- [x] Reports screen (`/admin/reports`)
- [ ] Reports depth: patient engagement, appointment adherence, health-metric trends, content performance

---

## Phase 12: Patient CRUD (Web Admin)

- [ ] **New Patient modal/screen** — `patients_screen.dart` "New Patient" button is dead (`onPressed: () {}`); create → Firestore `patients/{id}`
- [ ] **Edit Patient screen** (`/admin/patients/:id/edit`) — name, email, phone, DOB, blood type, address, emergency contact, EDD, assigned midwife/doctor, status
- [ ] Archive/delete patient flow (dead `Archive` row action today)
- [ ] Patient detail actions wired: phone call, message, **Book Appointment**
- [ ] Persist all patient CRUD to Firestore (currently in-memory mock lists)

## Phase 13: Lab Reports (Web Admin)

### Data layer
- [~] `lab_reports` (top-level) + `lab_reports/{id}/results` + `urinalysis_reports` Firestore tables (see `database_structure.md` §3.2.4/§5.3–5.5) — now **seeded** (LR-1↔URI-1 linkage) with rules deployed; app/queries not implemented yet. A lab report is **linked to an appointment** and connects to many **lab results** (`lab_report id 1 + patient 123 → urinalysis id 1`)
- [ ] Lab report ↔ appointment linkage — appointment "View more" redirects to its lab report

### UI
- [ ] **Patient Detail: Lab Reports tab** — new tab beside Appointments & Transactions
- [ ] Create lab report (from appointment) + record lab results (urinalysis, CBC, blood glucose, ultrasound, …) with `parameters`, `isNormal`, `resultSummary`
- [ ] Lab report detail / result view; upload scanned attachments (Storage)

## Phase 14: Events & Seminars (Admin + Mobile)

### Admin
- [ ] **Sidebar nav item + Event Management screen** (`/admin/events`) — source of planning-screen seminars
- [ ] Create event, **view** (`event_detail_screen`), **edit**, **cancel** (status → `cancelled`)
- [ ] Event detail shows **participants** (registered/attended/cancelled), capacity, registration window
- [ ] Manage participants (register/remove/mark attended)

### Mobile
- [ ] Planning screen seminars load from Firestore `events` (published)
- [ ] Seminar card clickable → mobile event detail screen (details + participant status)
- [ ] Register for seminar → `events/{id}/participants` self-registration

## Phase 15: Database Schema (Documentation)

- [x] `database_structure.md` — complete Firestore schema: collections/tables, fields, types, enums, indexes, security rules, Storage layout, screen↔collection mapping
- [~] Keep schema in sync as features land (deploy updated `firestore.rules` + `firestore.indexes.json`) — rules now cover top-level `lab_reports`/`results`, `urinalysis_reports`, `events`/`participants`, `settings`; indexes: `pregnancies` (collectionGroup `isCurrent`+`riskLevel`) + `articles` (`status`+`publishedAt`)

---

## Backlog (Parked / Ideas)
- [ ] Monitoring & observability (Sentry, LogRocket)
- [ ] i18n (multiple languages for patients)
- [ ] Accessibility pass (contrast, screen readers)
- [ ] CI/CD (GitHub Actions — analyze, test, build web + apk)

---

## Summary Counts

| Category | Total | Done | Remaining |
|---|---|---|---|
| Phase 1: Foundation | 26 | 23 | 3 |
| Phase 2: Data & Domain | 10 | 9 | 1 |
| Phase 3: Auth | 12 | 9 | 3 |
| Phase 4: Core Mobile | 16 | 12 | 4 |
| Phase 5: Appointments | 19 | 17 | 2 |
| Phase 6: Health Tracking | 12 | 11 | 1 |
| Phase 7: Chat | 7 | 5 | 2 |
| Phase 8: Education/CMS | 11 | 6 | 5 |
| Phase 9: Planning | 6 | 3 | 3 |
| Phase 10: Staff & Admin | 14 | 3 | 11 |
| Phase 11: Notifications & Analytics | 9 | 4 | 5 |
| Phase 12: Patient CRUD | 5 | 0 | 5 |
| Phase 13: Lab Reports | 5 | 0 | 5 |
| Phase 14: Events & Seminars | 7 | 0 | 7 |
| Phase 15: Database Schema | 6 | 1 | 5 |
| **Total** | **165** | **102** | **63** |

**Progress: 62% complete**

> Next step: port the first feature end-to-end to Firestore (vertical slice: Vitals or Appointments) — entity → datasource → repository → Riverpod notifier → screen. Auth + RBAC slice is live (auto-provisioned `users/{uid}` docs, doc-based roles enforced in both the app and the Firestore rules, web admin guard); setup process is in `docs/firebase-setup.md`. Full Firestore schema is documented in `database_structure.md`. Health tracking (Phase 6) and chat (Phase 7) are now wired end-to-end with in-memory demo seeds that switch to Firebase when configured, plus Firestore rules for `vitals`, `symptoms`, `transactions`, `lab_reports`, and conversation `messages` subcollections. **Phase 2 data & domain layer is now largely complete**: `Patient`, `Appointment`, `HealthMetricEntry`, `MoodEntry`, `Article`/`Category`, `AppNotification`, `StaffMember`, `Service`, and `Package` entities; appointments/articles/references (services/packages/staff) datasources+repositories with demo seeds; `SaveAppointment` usecase; Phase 2 providers added to `providers.dart`. **Phase 5 Appointments is now end-to-end**: mobile booking screen (date/time/service/midwife/mode/walk-in), live calendar markers, appointment detail sheet + reschedule/cancel; admin appointments list wired to the repo with View/Edit/Cancel row actions and a working New Appointment dialog; appointment detail/add/edit screens persist via the appointments repo (Firestore `patients/{id}/appointments/{id}`).