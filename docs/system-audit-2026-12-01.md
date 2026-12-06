# MommaLife — System Assessment vs. Capstone Document

**Date:** 1 December 2026
**Document assessed:** `mommaLife_11-30-26 (Copy).docx`
**Code assessed:**
- Flutter client — `C:\Users\Ianne_Perez\Desktop\momma-life-main`
- Prediction service — `C:\Users\Ianne_Perez\Desktop\mommalife-vitals-main`

**Purpose:** Establish what the system actually does against what the thesis says it does, identify the defects, and decide what must be fixed, what should be reworded in the thesis, and what can be deferred. No code was changed.

---

## 1. Executive verdict

| Area | Verdict |
|---|---|
| **Prediction service (`mommalife-vitals-main`)** | **Sound.** The model, dataset preparation, split, units, class order, softmax, rule layer, and reported metrics were independently reproduced. The 8-check test suite passes. This is the strongest part of the project. |
| **Flutter client (`momma-life-main`)** | **Broad, good-looking prototype — but not yet the system in the thesis.** Auth, patients, appointments, articles, chat, services, POS, and reports are now mostly Firestore-backed (better than `README.md` / `todo.md` claim). However, the thesis's core prediction module is **not connected at all**; the app still computes risk locally from 3 of the 6 indicators. The patient-detail page shows a mock patient and hardcoded vitals, and health records read the wrong pregnancy path. Appointment reminders, backups, audit logging, and several security controls are also missing. |
| **Documentation consistency** | **Out of sync in three places.** The thesis data dictionary is relational SQL, the code is Firestore with nested subcollections, and `database_structure.md` disagrees with the code on where appointments live. `README.md` and `todo.md` are stale. |
| **Defense readiness** | **Core demo is possible, but objective 1 has demo-blocking bugs, objective 2 (prediction) and 4 (reminders) are not connected, and objective 5 (messaging) has security holes.** Objective 3 is close but has draft-visibility and scheduling bugs. With 6–9 focused days the main claims can be made true; otherwise the thesis must narrow its claims. |

**Bottom line:** Do not start by polishing screens. First freeze the claim set, then fix the demo-critical vertical slices (record path + prediction → patient detail/high-risk → reminders → messaging) and the security rules. Reword or remove claims that will not be implemented. Budget roughly 6–9 focused days for the full list, or 3–4 days for the minimum defensible demo.

---

## 2. What the document promises

The thesis defines five modules in the Scope and five specific objectives:

1. **Digital maternal records** — staff record, update, search, retrieve patient profiles, prenatal visits, obstetric history; patients view their own profile and consultation history.
2. **Predictive analytics** — six indicators (age, systolic BP, diastolic BP, blood sugar, body temperature, heart rate) classified Low / Moderate / High by a Python FastAPI service, with a rule-based escalation layer; result + probabilities + recommended action stored with the log and shown to patient and staff; High results sent to the midwife.
3. **Clinic-managed CMS** — staff create, edit, publish verified articles; patients browse them.
4. **Appointments + notifications** — patients book/view; staff approve, reschedule, cancel; FCM reminders reduce missed visits.
5. **Secure in-app messaging** — patient ↔ assigned midwife, authentication + encryption, access limited to the two participants.

It also promises, in the functional/non-functional requirements and prototype section:

- Admin dashboard with real-time maternal health trends, appointment attendance, and system usage.
- Report generation for maternal health, monitoring, attendance, and system performance, exported to PDF/Excel.
- Patient account creation, editing, deactivation.
- MFA options, RBAC, HTTPS, backend audit logging, automatic cloud backups.
- Family planning records, lab reports, backup log, audio messages/attachments, PhilHealth/non-PhilHealth service rates.

---

## 3. Traceability matrix — thesis vs. running system

Status key: **✅ implemented**, **🟡 partial**, **❌ missing / not integrated**.

| Thesis requirement | Actual implementation | Status | Main evidence / gap |
|---|---|---|---|
| **Obj. 1** Staff record/update/search/retrieve patient profiles, prenatal visits, obstetric history; patient sees own profile/history | Patients list, add-patient, health logs, appointments, transactions are Firestore-backed. Search and add work. | 🟡 | Patient detail header uses the mock `patientsList` (wrong patient for real UIDs); "Vital Signs" card hardcoded; health logs read the wrong pregnancy path. No edit/archive patient. No obstetric-history or maternal risk-factor fields (hypertension, diabetes, previous CS, loss, ectopic, bleeding, edema, headache, visual disturbance). No structured prenatal-visit form beyond vitals. |
| **Obj. 2** Six-indicator ML risk + rule layer + probabilities + advice + alert | The FastAPI service is complete and correct, but the Flutter app never calls it. Risk is computed locally by `RiskAssessmentService` from BP, blood sugar, and temperature only. | ❌ | `lib/core/constants/api_constants.dart:4` base URL is empty. No `/predict` call anywhere. `lib/core/services/risk_assessment_service.dart:15-70`. Forms have no age or heart-rate input. |
| **Obj. 2** Result, probabilities, and action stored with the health log | `VitalPrediction` stores `riskLevel`, `labels`, `recommendedAction`, and a hardcoded `confidence`; no real probabilities, model version, or overrides. | 🟡 | `lib/domain/entities/vital_log.dart:25-42`; `lib/data/datasources/firestore_vitals_datasource.dart:71-89`. |
| **Obj. 2** Midwife sees Moderate/High patients and trend; High alert sent | High-risk card is only on the admin dashboard, its Firestore collection-group rule is missing, and it displays the patient UID and `BP 0/0`. Staff/midwife dashboard has no high-risk card. | ❌ | `firestore_vitals_datasource.dart` high-risk query; `firestore.rules` has recursive rules for appointments and transactions but not pregnancies; `admin_dashboard_screen.dart` card; `staff_dashboard_screen.dart`. |
| **Obj. 3** Staff create/edit/publish articles; patients browse | Article list, create/edit/view, categories, and patient library are Firestore-backed. Mobile filters `status == 'published'`. | 🟡 | Rules allow anyone to read all articles, including drafts (`firestore.rules:143-146`). Scheduled publishing compares a Firestore Timestamp to `Date.now()` and will not match (`firebase/functions/src/controllers/articles.ts:9-20`). No category management, no image upload. |
| **Obj. 4** Patients book/view; staff approve/reschedule/cancel | Booking, calendar, upcoming/past lists, admin list, detail, edit, cancel, new appointment, walk-in all work. | ✅ | `firestore_appointments_datasource.dart`, `book_appointment_screen.dart`, `admin_appointments_screen.dart`. |
| **Obj. 4** Automated reminders via FCM | No FCM token registration, no permission request, no foreground/background handlers, no scheduled reminder function, no notification created on booking. Local-notification service is never invoked. | ❌ | `lib/core/services/notification_service.dart`; `lib/main.dart:23-24`; `book_appointment_screen.dart:704-710`; `firebase/functions/src/controllers/appointments.ts`; `docs/firebase-setup.md` says functions/FCM deferred. |
| **Obj. 5** Patient ↔ assigned midwife, secure, access limited to the two participants | Text chat is real-time via Firestore snapshots and works. But patients can start a chat with any staff member; rules expose conversation metadata to any signed-in user and allow creating arbitrary threads. Messages can be edited/deleted. | 🟡 | `firestore.rules:221-244`; `chat_list_screen.dart` staff picker; `firestore_chat_datasource.dart`. No application-level encryption or audit trail beyond Firebase's built-in encryption. |
| **Admin FR** Dashboard: real-time maternal trends, attendance, usage | Appointment statistics, top services, calendar, high-risk card (broken), patient count. No active-pregnancy or unread-communication KPIs. | 🟡 | `admin_dashboard_screen.dart`. |
| **Admin FR** Reports for maternal health, monitoring, attendance, performance; PDF/Excel | Reports screen is a **transactions/POS report** only. PDF, Excel, CSV export work. | 🟡 | `lib/web/screens/reports/reports_screen.dart`; `lib/core/utils/export_utils.dart`. No patient, appointment, or risk-distribution report. |
| **Admin FR** Create/edit/deactivate patient accounts | Add-patient dialog saves a `patients/{p_timestamp}` document and ignores the password. No Auth account is created, so the patient cannot log in. No edit/archive screen. | ❌ | `patients_screen.dart:59-69`; `add_patient_dialog.dart:835-845`; mobile/admin identity model assumes `patients/{uid}`. |
| **Purpose** Administrator manages user accounts and roles | Users screen is a hardcoded local list; add/edit/delete do not touch Firestore. | ❌ | `users_screen.dart:59-90,521`. |
| **NFR Security** RBAC, HTTPS, MFA, audit | Doc-based RBAC and TLS exist. No MFA. No audit writes. Several rules let patients write clinical/financial records and read other users' data. | 🟡 | `firestore.rules`; no `audit_log` writes in `lib/` or functions. |
| **NFR Reliability** Automatic backups | No backup code, screen, scheduled export, or PITR configuration. Backup Log table and Figure 16 do not exist. | ❌ | `grep -ri backup lib` returns nothing. |
| **Scope** Prenatal, postnatal, family planning records | Prenatal vitals exist. Postnatal records do not. Family Planning screen is static; "Book Consultation" is a dead button; seminars are hardcoded. | ❌ | `lib/mobile/screens/planning/planning_screen.dart`. |
| **Data Dictionary** Tables 10–21 (SQL-style) | Actual database is Firestore: `users/{uid}`, `patients/{uid}`, nested `pregnancies/{id}/vitals`, patient-level `appointments`, top-level `conversations`, `articles`, `lab_reports`, etc. | ❌ | Thesis tables use INT PK/FK and `password`; code uses string UIDs and Firebase Auth. `database_structure.md` also contradicts code on appointment nesting. |
| **Prototype** Figures 11/12 appointment/patient reports; Fig. 16 backup; Fig. 22 family planning; Fig. 14 audio/attachments; Fig. 15 PhilHealth rates | Not built as described. | ❌ | Reports screen is transactions-only; no backup screen; planning is static; chat is text-only; services have one price. |
| **Lab reports** (Data Dictionary Table 21) | Rules and seed data exist; no screen or query in the app. | 🟡 | `firestore.rules` lab rules; `firestore_seed.ts`; no `lab` UI in `lib/`. |

---

## 4. Findings

### P0 — blocks a thesis claim, the demo, or patient-data integrity

#### P0-1. The prediction service is not connected, and a naive connection will silently mislabel every result

- `ApiConstants.baseUrl` is empty (`lib/core/constants/api_constants.dart:4`).
- No `/predict` or HTTP call exists in `lib/`. `RiskAssessmentService` is a local rule engine (`lib/core/services/risk_assessment_service.dart:15-70`), used by both mobile and staff entry (`mother_screen.dart:58-70`, `patient_detail_screen.dart:956-968`).
- The local engine uses only **3 of the 6** thesis indicators (BP, blood sugar, temperature); age and heart rate are ignored. It returns hardcoded "confidence" values of 0.85–0.92, which are not probabilities.
- The vitals forms collect no age and no heart rate: mobile `mother_screen.dart:19-23`; admin dialog `patient_detail_screen.dart:884-890`. The API requires `age` (422 without it) and uses heart rate as a model feature.
- **Contract trap:** `VitalPrediction.fromMap` expects camelCase keys `riskLevel`, `recommendedAction`, `confidence` (`vital_log.dart:25-35`). The API returns snake_case `risk_level`, `risk_label`, `recommended_action`, `probabilities`, `model`. If the API payload is stored raw under `prediction` (as the vitals README suggests), `riskLevel` is missing and `riskLevelFrom(null)` returns **Low** — every reading would be recorded as Low, including High-risk ones.
- The thesis says the patient sees class probabilities and per-indicator labels; the app shows only the final level and a text action. No alert is sent to the midwife.

**Fix:** Add a typed `PredictionApi` client, an explicit mapper (never store the raw payload), extend `VitalPrediction` with probabilities/overrides/model version/source, add age (from DOB) and heart rate to both entry forms, persist the mapped result, display the probabilities/labels, send a staff alert on High, and add a local-rule fallback that is visibly marked as fallback.

---

#### P0-2. Vitals and health records are written to the wrong pregnancy path — seeded data is invisible and new risk never reaches the dashboard

- `watchVitals` and `saveVital` default the pregnancy ID to the **patient ID** when none is passed: `pregnancyId ?? patientId` (`firestore_vitals_datasource.dart:56,75`). Every screen calls them without a pregnancy ID: `mother_screen.dart:97`, `patient_detail_screen.dart:689`, `health_dashboard_screen.dart:24`.
- The seed writes a real pregnancy document with an ID like `preg-1-1` (`firestore_seed.ts:423,436,456`) and the current pregnancy is correctly returned by `currentPregnancyProvider`. That ID is never passed to the vitals/symptoms/journals providers.
- Consequence: the seeded vitals, symptoms, moods, and journals are invisible in the app. New readings are saved under `patients/{uid}/pregnancies/{uid}/vitals`, which is a shadow pregnancy document. The risk mirror `update({'riskLevel': ...})` then fails because `pregnancies/{uid}` does not exist, and the error is swallowed (`firestore_vitals_datasource.dart:84-89`). The high-risk card therefore never updates from new readings.
- The same default is used for symptoms, moods, and journals, so the seeded Home/Health/Journal content disappears once Firebase is configured.

**Fix:** Resolve the patient's current pregnancy ID (`currentPregnancyProvider` or `patients/{uid}.currentPregnancyId`) and pass it to every `watch*`/`save*` call, or make the datasource resolve it internally. Do not swallow the risk-mirror error. Add a test that seeds a `preg-X` document and asserts the Mother tab, health dashboard, and staff Health Logs all read it.

---

#### P0-3. The admin patient-detail page renders a mock patient, not the selected real patient

- `patient_detail_screen.dart:28-31` resolves the patient with `patientsList.firstWhere((p) => p.id == widget.patientId, orElse: () => patientsList.first)`. `patientsList` is the 12-row mock list (`:559-571`). Real Firestore patients are keyed by Auth UID (`patients/{uid}`) and are not in that list, so **every real patient opens as Maria Santos** (the first mock row). The appointment detail and edit headers do the same (`appointment_detail_screen.dart:29-32`, `appointment_edit_screen.dart:67-70`).
- The "Vital Signs" card on that page is also hardcoded: `100/67`, `89 Bpm`, `98%`, `101 C`, `24 rpm`, `78 kg` for every patient (`:406-441`).
- This is a demo killer: the panel clicks a seeded patient and sees the wrong person and fabricated vitals. It also contradicts thesis Figure 10/11.

**Fix:** Convert `PatientDetailScreen` to read the Firestore `Patient` (`patientsProvider`/`currentPatientProvider` or a `patientByIdProvider`) and show loading/not-found states. Replace the static vital tiles with the latest `VitalLog` from `vitalsForPatientProvider(patientId, pregnancyId)`. Do the same for appointment detail/edit headers.

---

#### P0-4. The midwife's high-risk workflow is broken and mislabeled

- The high-risk query is a **collection group** query on `pregnancies` (`firestore_vitals_datasource.dart`, `watchHighRiskPatients`). Firestore requires an explicit `match /{path=**}/pregnancies/{pregnancyId}` rule for collection-group queries. `firestore.rules` has such rules for appointments and transactions, but **not** for pregnancies — the query is denied.
- Even if the query worked, the data source builds each row with `name: pid` (the UID) and a synthetic `VitalLog` with BP **0/0**. The card shows `p.name` and `BP 0/0` (`admin_dashboard_screen.dart`).
- The high-risk card exists only on `AdminDashboardScreen`. The midwife account has role `staff` and is routed to `StaffDashboardScreen`, which has no high-risk card. The thesis's key clinical user cannot see the thesis's key output.

**Fix:** Add the collection-group rule; store or join the patient name and latest BP/date; add the card to the staff dashboard and filter to the staff member's assigned patients.

---

#### P0-5. Automated appointment reminders do not exist

- `firebase_messaging` is a dependency but is never used in `lib/` (no `FirebaseMessaging.instance`, `getToken`, `requestPermission`, `onMessage`, or `onBackgroundMessage`). The Android manifest has no `POST_NOTIFICATIONS` permission.
- `NotificationService` can show a local notification, but `listenToNewNotifications` is never called; only `initialize()` is called from `main.dart:23-24`. The provider constructs a **different, uninitialized** instance (`providers.dart:96-98`).
- Booking creates an appointment with status `Schedule` but does not create a `notification_log` document (`book_appointment_screen.dart:704-710`).
- The only push function fires on appointment **creation**, reads `users/{uid}.fcmToken`, and that field is never written. It also does not schedule a reminder before the appointment.
- `docs/firebase-setup.md` confirms Cloud Functions/FCM are deferred and the project is on the Spark plan.
- The notification rules compound the problem: every signed-in user can read all notifications (`firestore.rules:246-249`), and patients cannot set `read: true` because writes are staff-only — so unread badges never clear.

**Fix (choose one):**
- **Blaze path:** request permission, save the FCM token to `users/{uid}`, create notification docs on booking/approval/reschedule/cancel, add a scheduled function that queries appointments in the next 24 h and sends pushes, and fix the rules.
- **Spark fallback:** use `flutter_local_notifications` `zonedSchedule` at booking time for on-device reminders (still create in-app notification docs), and clearly state that push is device-local. This satisfies "reminder" but not "FCM push" as written.

---

#### P0-6. Patient/role writes are too permissive — clinical and financial integrity is not protected

The rules give the patient owner-write access to records that should be clinic-controlled:

- `patients/{patientId}` — owner can write `riskLevel`, `edd`, `currentPregnancyId`, `assignedMidwifeId` (`firestore.rules:58-60`).
- `pregnancies/{id}` — owner can write `riskLevel`, `assignedMidwifeId`, `status` (`:67-69`).
- `vitals` — owner can write the entire document, including the `prediction` field (`:71-73`).
- `appointments` — owner can write status/time/provider, e.g. self-confirm or mark completed (`:94-97`).
- `transactions` — owner can create/modify billing records (`:104-107`).

A patient with a modified client can forge a Low risk, change the EDD, reassign their midwife, mark an appointment complete, or alter a receipt. That directly contradicts the thesis's RBAC/security claims.

**Fix:** Split self-reported data (symptoms, moods, journals, home vitals readings) from clinical/financial data (risk classification, pregnancy risk, appointment status, transactions). Use field whitelists (`affectedKeys().hasOnly([...])`) and staff-only writes for clinical fields. Compute/store the prediction server-side (Cloud Function or trusted service) or at minimum disallow client writes to `prediction`.

---

#### P0-7. Chat privacy is not enforced as the thesis claims

- `allow list: if signedIn()` (`firestore.rules:223`) lets **any authenticated user list every conversation document** (participants, patient/staff names, last message). The app filters by `participantIds`, but rules are not filters.
- `allow create: if signedIn()` (`:224`) lets any user create a conversation with arbitrary `participantIds`, then message the participants. Message create does not verify `senderId == request.auth.uid`.
- Messages can be updated and deleted by either participant (`:234-238`) — no accountability.
- Patients choose any staff member from a list read out of the entire `users` collection (`chat_list_screen.dart:15-48`), not the assigned midwife. `assignedMidwifeId` is never consulted.
- `users/{userId}` is readable by every signed-in user (`:38-39`), exposing emails and any future FCM tokens.

**Fix:** `list` must require `request.auth.uid in resource.data.participantIds` (the query already uses `arrayContains`, so it will pass); `create` must validate the caller is a participant and exactly two participants; message `create` must validate `senderId == request.auth.uid`; disallow edits/deletes except admin; expose a minimal staff directory instead of all `users`; restrict chat creation to the assigned midwife.

---

#### P0-8. The admin "Users" screen is entirely mock

`users_screen.dart:521` defines a hardcoded `_usersData` list; add/edit/delete only mutate that local list (`:59-90`). The Firestore `users` collection and `staffUsersProvider` are not used. The thesis's "manage user accounts" requirement is therefore not implemented.

**Fix:** Wire the screen to `usersRepositoryProvider`/`staffUsersProvider`; persist role and active changes; show real staff/patient accounts; enforce the admin-only rule. (The `setUserRole` function is not a safe substitute — see P0-10.)

---

#### P0-9. Staff-created patient accounts cannot log in

The Add Patient dialog collects a password (`add_patient_dialog.dart`), but `patients_screen.dart:59-69` saves only the Firestore patient/pregnancy and ignores `data.password`. It also generates `p_<timestamp>` as the document id, while the mobile app keys everything by the Auth UID (`mobilePatientIdProvider`). The seed data uses `patients/{uid}`, so the demo works for seeded patients, but a newly added patient has no login and no link to an Auth account.

**Fix:** Decide the identity model now:
- Create the Auth user through an admin-only Cloud Function/Admin SDK and use its UID as `patients/{uid}`; or
- Remove the password field and make the add-patient flow a clinic record only, with a separate "link account by email" step when the patient registers.

Either way, one patient ID model must be used everywhere.

---

#### P0-10. Public admin-role escalation endpoint

`firebase/functions/src/controllers/auth.ts:28-46` exports `setUserRole` as an unauthenticated `onRequest` that promotes any email to `staff`/`admin` via Admin SDK custom claims. `index.ts` re-exports it. If this function is ever deployed, anyone who knows an admin email can take over the system. Storage rules trust custom claims (`storage.rules:12-13`), so the impact extends to files.

**Fix:** Delete it or require a verified admin ID token exactly like `inviteStaff` does. Do not deploy it in its current form.

---

#### P0-11. The local toolchain cannot build the project

`pubspec.yaml` requires `sdk: ^3.13.1` (Flutter ~3.50.1), but this machine has Flutter 3.44.8 / Dart 3.12.2. `flutter analyze` fails at dependency resolution before compiling: *"Because mommolife requires SDK version ^3.13.1, version solving failed."* `flutter test` cannot run either. The README's "flutter analyze clean / flutter test all green" claim could not be reproduced here. If this is the presentation machine, this is a demo blocker.

**Fix:** Upgrade Flutter (or lower the constraint and re-resolve), then run `flutter analyze` and `flutter test` before the defense. Do not rely on the old "all green" note.

---

### P1 — major gaps a panel will likely probe

1. **Obstetric history and maternal risk factors are missing.** The thesis says staff record hypertension, diabetes, heart disease, previous CS, pregnancy loss, ectopic, bleeding, edema, severe headache, visual disturbance, etc. No such fields exist in `Patient`/`Pregnancy` or any form. Only pregnancy number, LMP/EDD, blood type, risk level, and providers are captured.

2. **Prenatal-visit data is thinner than the data dictionary.** `VitalLog` has BP, blood sugar, temperature, heart rate (unused), SpO2, respiratory rate, weight, mood, notes. The thesis Health Log also specifies AOG, trimester, fundal height, fetal heart tone, location, iron/folate. None of those are captured.

3. **Patient edit and archive/deactivate are missing.** The thesis admin requirement says create, edit, deactivate. Only create/search/view exist. Patient actions such as call/message/book may be dead (verify per button).

4. **Reports are transactions-only.** The thesis asks for maternal-health, monitoring, attendance, and system-performance reports. The current screen is a POS/transactions report with PDF/Excel/CSV export. There is no patient report, appointment report, or risk-distribution report (Figures 11/12).

5. **Family planning is a static screen.** `planning_screen.dart` has hardcoded seminars, a dead "Book Consultation" button, and a checklist. There are no family-planning records, no event registration, and no postnatal record. The thesis title and scope include family planning.

6. **Lab reports have no UI.** Rules and seed data exist for `lab_reports/results` and `urinalysis_reports`, but no patient-detail tab or form. Data Dictionary Table 21 is not represented in the app.

7. **Article drafts are public and scheduled publishing is broken.** `allow read: if true` exposes drafts to unauthenticated readers. The scheduled function compares a Firestore `Timestamp` field to a JS number (`Date.now()`), so scheduled articles will not publish. Fix both; add `.where('status','==','published')` to the mobile query and a staff-aware rule.

8. **Notification privacy and read state.** Any signed-in user can read all `notification_log` docs; patients cannot mark their own as read. Fix the rule to `resource.data.userId == request.auth.uid` (plus staff), and allow the owner to update only `read`.

9. **Self-registration does not create a clinic patient profile or assign a midwife.** The `users/{uid}` doc is created on first login, but `patients/{uid}` is only created when the patient opens the My Health onboarding and saves an LMP. Until then the patient is invisible to the admin patient list, has no pregnancy, and cannot be assigned. There is no assigned midwife on self-registration.

10. **Staff dashboard shows every appointment, not the staff member's.** `_belongsToStaff` returns `true` (`staff_dashboard_screen.dart:67-69`). The UI says "assigned to you" but lists the whole clinic.

11. **iOS is claimed but not configured.** `firebase_options.dart` supports Android and Web only; iOS/macOS/Windows throw "not configured". The thesis Table 3/5 says Android and iOS. Either run `flutterfire configure` for iOS (needs a Mac/Apple setup) or state Android + Web for the pilot.

12. **The prediction API has edge-case and operational issues.** Missing blood sugar is imputed to 151.1 mg/dL and then trips the "elevated" sugar rule, returning Moderate for otherwise normal vitals; `score_health_log.py` incorrectly calls 90.0 the study mean. `NaN`/`Infinity` inputs produce HTTP 500. The API is public with `CORS *`, no auth/rate limit, and exposes `/model`. Service version 1.0.0 ≠ model 2.0.0. `requirements.txt` omits `httpx` used by the test client. Fix the missing-sugar rule (skip sugar overrides when absent), add `allow_inf_nan=False`, and decide on API-key/auth and CORS restrictions.

13. **No post-rule-layer evaluation.** Table 9 is 10 selected records; the thesis reports model metrics but not accuracy/precision/recall/confusion matrix after the rule layer on the 91 test records. Add that table. The notebook's rules also differ from the service's rules (notebook checks SBP/DBP/hemoglobin/symptoms; service checks SBP/DBP/temp/sugar/floor). Make the notebook match the service or explain the difference.

14. **No audit logging.** `audit_log` rules exist and one seed row exists, but no app code writes audit entries. Either add writes on key actions (login, patient create/update, appointment status, article publish, role change) or remove the claim.

15. **No backup implementation.** No scheduled Firestore export, no PITR, no backup screen/log. Either implement a manual admin export to Storage + `backup_log`, or reword the NFR and remove Figure 16/Table 20.

16. **MFA is not implemented.** Firebase Auth supports it, but the app does not enroll or challenge a second factor. Reword to "email/password; MFA available in Firebase Auth but not enabled in the pilot" or implement.

17. **Documentation drift.**
    - `README.md` says screens still use mock data; most are now Firestore-backed.
    - `todo.md` says patient CRUD is 0% and prediction is rule-based; the code has moved on (patient CRUD partially, prediction still local).
    - `database_structure.md` §5.1 puts appointments under pregnancies; the code and rules put them at patient level. §4.1 says staff query vitals via `collectionGroup('vitals')`; the code does not.
    - The thesis data dictionary is relational; the code is Firestore.

18. **UI overflow exceptions are known.** Test comments explicitly drain "pre-existing responsive Row overflows"; the dashboard is not fully responsive at constrained widths. Fix before the demo on a projector/laptop.

19. **Mobile reschedule creates a duplicate appointment.** `book_appointment_screen.dart:690-710` builds an edited appointment but calls `createAppointment` instead of `updateAppointment`. Rescheduling from mobile adds a second booking.

20. **Admin appointment edit may reset the date.** `appointment_edit_screen.dart:34-47` reads `appointmentsProvider` in `initState`; the provider is `autoDispose` and may be empty, defaulting `_startAt` to `DateTime.now()`. Saving without touching the date can move the appointment. Use the route's appointment or a family provider, or await the provider before rendering.

21. **Sidebar logout does not sign out.** `desktop_layout.dart:70` only navigates to `/admin/login`; the auth guard immediately bounces the still-signed-in user back. The header logout appears to call `signOut()`; make the sidebar use the same path.

22. **The `active` flag is ignored.** Deactivated staff still pass `isStaff()` and `AdminArea` because neither checks `users/{uid}.active`. Add the check to the rule/guard or remove the deactivation claim.

23. **Staff are blocked from the CMS and reports.** The router redirects role `staff` away from `/admin/articles` and `/admin/reports` (`app_router.dart:55-60`), but the thesis says clinic personnel create/publish articles and generate clinical reports. Decide: allow staff (with admin-only account management) or narrow the wording.

24. **Mobile blood-sugar and temperature entry is unsafe.** The blood-sugar field is unlabeled (`mother_screen.dart:241`) and parsed as `int` (`:300`), so an mmol/L value either fails or is read as a much smaller mg/dL value; Celsius input is silently treated as °F. Label both fields and validate with ranges, or add a unit selector.

25. **Excel export uses a PDF-sharing API.** `export_utils.dart:330-335` passes XLSX bytes to `Printing.sharePdf`; the file may not open as a spreadsheet. Use a web download for the XLSX bytes (the CSV path already does) or a file-save plugin.

26. **Mock mode is unreachable and some demo fallbacks are misleading.** `main.dart:19-20` claims a mock-data mode, but login still requires Firebase; if Firebase is unavailable the user cannot reach `/app`. Either provide a real demo login or remove the claim. The `README.md`/`todo.md` are also stale (see item 17).

---

### P2 — polish / claim hygiene

- Figure numbering is broken: two "Figure 3" captions; prototype figures start at 5; body text references are off by one; "Figure 15" is duplicated.
- The second "Scope and Limitation" paragraph is styled as Heading 1, so it appears as a chapter in the TOC.
- UI says "Medium"; thesis says "Moderate". Pick one and map the API's `risk_label`.
- Admin `/admin/register` creates a **patient** account and then says staff access is granted by an admin. That is safe but confusing; rename it or remove it from the admin surface.
- "Forgot password?" on mobile is a dead link.
- Mobile vitals form is prefilled with `120/80`, `95`, `98.6`; a user can save fabricated readings without editing. Better to leave blank or mark as placeholders and validate.
- Admin "Location" is a placeholder; header gear/settings and profile menu are not wired.
- Figure 14 says audio messages and attachments; chat is text-only.
- Figure 15 says PhilHealth and non-PhilHealth rates; services have a single price.
- Article author is a hardcoded list (`article_data.dart:16-20`), and editing an article overwrites `createdAt` with "now" (`article_edit_screen.dart:152-154`).
- The economic feasibility says Firebase usage ₱3,187 for the pilot, while the setup doc says Spark/free. Reconcile the cost table with the actual plan.
- Test coverage is thin: dialogs, routing, POS/transactions; no tests for risk mapping, API fallback, chat rules, notification rules, or CMS scheduling. Add at least the first two before the defense.
- No CI, i18n, or accessibility pass.

---

## 5. What to fix vs. what to reword

This is the decision table to agree on **before** coding. "Fix" means code; "Reword" means change the thesis/prototype figure so the claim matches reality; "Defer" means explicitly out of scope for the pilot.

| Item | Decision | Effort | Acceptance test |
|---|---|---|---|
| Prediction API integration (P0-1) | **Fix** | 2–3 days | Save a reading from mobile and staff; Firestore stores mapped risk + probabilities + model version; UI shows final risk, probabilities, labels, action; API-down shows rule fallback marked as fallback. |
| Vitals pregnancy path (P0-2) | **Fix** | 2–4 hours | Seeded `preg-X` vitals/symptoms/journals appear on mobile and staff screens; new reading updates the pregnancy risk mirror; no shadow `pregnancies/{uid}` doc. |
| Patient detail mock/hardcoded vitals (P0-3) | **Fix** | 0.5 day | Clicking any seeded patient shows that patient's name, EDD, and latest real vital signs; appointment detail/edit headers match; empty state when no readings. |
| High-risk dashboard (P0-4) | **Fix** | 0.5–1 day | Midwife login sees Moderate/High patients with real names and latest BP; card opens the patient; collection-group rule/index deployed. |
| Appointment reminders (P0-5) | **Fix** | 1–2 days | Booking creates a notification; patient receives a reminder (FCM if Blaze, local schedule otherwise); read state works. |
| Patient write rules (P0-6) | **Fix** | 0.5–1 day | Patient can write only self-reported fields; cannot change risk, EDD, assigned midwife, appointment status, or transactions. |
| Chat rules + assigned staff (P0-7) | **Fix** | 0.5–1 day | A second patient account cannot list or read the first patient's thread; only the assigned midwife appears for the patient; messages are immutable; `senderId` verified. |
| Users screen (P0-8) | **Fix** | 0.5–1 day | Admin user list is Firestore-backed; role/active changes persist; deactivated staff are blocked. |
| Staff-created patient login (P0-9) | **Fix or reword** | 0.5–1 day | Either an admin-created patient can sign in and sees their data, or the thesis says patients self-register and staff link records. |
| Role-escalation endpoint (P0-10) | **Fix (delete/gate)** | 15 min | No unauthenticated path to `admin`; Storage claims and Firestore doc roles stay consistent. |
| Toolchain (P0-11) | **Fix** | 0.5–1 day | `flutter pub get`, `flutter analyze`, and `flutter test` succeed on the presentation machine. |
| Obstetric history/risk factors | **Fix minimal or reword** | 0.5–1 day | Form/detail capture the risk-factor checklist, or the thesis removes the claim. |
| Prenatal visit fields (AOG, fundal height, FHT, iron/folate, location) | **Fix minimal or reword** | 0.5–1 day | Fields appear in the visit form/detail, or the data dictionary is trimmed. |
| Reports (patient/appointment/risk) | **Fix minimal or reword** | 1–2 days | At least two report tabs with real aggregates + export, or Figure 11/12 and the FR are removed. |
| Family planning records/events | **Fix minimal or reword** | 1–2 days | Planning screen loads events and books a family-planning appointment; or the scope says "family planning information and referrals only". |
| Lab reports UI | **Defer + reword** | — | Remove Table 21/ERD lab entity or label it "reserved for future work". |
| Backup screen/log | **Defer + reword** | — | Remove Figure 16/Table 20 and the "automatic backups" NFR; state Firestore managed durability. |
| Audit log | **Fix minimal or reword** | 0.5–1 day | Key actions write `audit_log`, admin can view; or remove the claim. |
| MFA | **Reword** | — | Say MFA is available in Firebase but not enabled in the pilot. |
| Message encryption | **Reword** | — | Say TLS in transit + Firebase encryption at rest + participant-only rules; do not claim E2EE unless built. |
| iOS support | **Fix config or reword** | 0.5 day / — | `flutterfire configure` for iOS, or state Android + Web pilot. |
| Data dictionary | **Reword** | 1 day | Rewrite as Firestore paths/fields; add a mapping to the thesis tables. |
| Figure numbering/headings | **Reword** | 1–2 hours | One sequential figure list; body references match. |
| README/todo/database_structure drift | **Fix docs** | 0.5 day | Status and paths match the code. |
| API missing-sugar/NaN/version/CORS | **Fix** | 0.5–1 day | Normal reading without sugar is Low; NaN is 422; version consistent; CORS locked; auth decision documented. |
| Post-rule-layer evaluation | **Fix thesis** | 0.5 day | Metrics table over the 91 test records after the rules. |
| Mobile reschedule duplicate | **Fix** | 2 hours | Rescheduling updates the existing appointment; no duplicate row. |
| Admin edit date reset | **Fix** | 2 hours | Opening and saving without changing the date preserves the appointment start. |
| Sidebar logout / active flag | **Fix** | 2 hours | Sidebar logout clears the session; deactivated staff are rejected by the guard and rules. |
| Excel export | **Fix** | 2 hours | Exported `.xlsx` opens in Excel/Sheets; CSV still works on web. |
| Blood-sugar/temperature units | **Fix** | 2–4 hours | Field is labeled mg/dL; mmol/L or °C entry is either converted or rejected with a message. |
| Staff CMS/reports access | **Decide** | 2 hours | Either staff can publish articles/generate reports, or the thesis narrows those roles to admin. |

---

## 6. Recommended sequence (assuming a defense this month)

**Phase 0 — Lock the claim set (today, 2–4 hours)**
1. Pick the 8–10 demo steps that will be shown; every thesis claim must map to one.
2. Mark each item above as Fix / Reword / Defer. Do not leave "maybe".
3. Record the demo accounts and seed data; verify the admin, midwife, and two patient accounts can log in.
4. Decide the Blaze question (FCM + scheduled functions) and the identity model (patient UID vs clinic-created ID).
5. Fix the local toolchain so the project builds: install the Flutter/Dart version required by `pubspec.yaml` (or lower the constraint and re-resolve), then run `flutter analyze` and `flutter test`.

**Phase 1 — Prediction vertical slice (days 1–3)**
- Fix the pregnancy path first (P0-2), otherwise readings are saved to a shadow document and nothing can be verified.
- Add age (from DOB) and heart rate to both forms.
- Build `PredictionApi` + mapper + `VitalPrediction` fields + fallback.
- Store the mapped result; show final risk, probabilities, labels, action, and "rules fallback" state.
- Add tests: mapping, unit conversion, API-down fallback, one end-to-end widget test with a mocked API.
- Verify against the live Render service and the local service.

**Phase 2 — Clinical workflow + security (days 3–6)**
- Replace the mock patient detail and hardcoded vitals card (P0-3).
- Fix the collection-group rule, high-risk card name/BP, and add it to the staff dashboard (P0-4).
- Fix the chat list/create/message rules and the assigned-midwife flow (P0-7).
- Restrict patient writes; remove/gate `role-escalation` (P0-6, P0-10).
- Wire the Users screen to Firestore (P0-8).
- Fix notification read rules.

**Phase 3 — Reminders + onboarding + appointment fixes (days 6–8)**
- FCM token/permission/handlers + notification docs on booking/approval/cancel/reschedule; or local scheduled reminders (P0-5).
- Create/link the patient profile on registration; assign a default midwife; make the admin add-patient flow consistent (P0-9).
- Fix mobile reschedule duplicates, admin edit date reset, sidebar logout, active flag, and Excel export.
- Add patient edit/archive if the claim stays.

**Phase 4 — Reports + CMS + scope alignment (days 7–9)**
- Add patient/appointment/risk report tabs and exports, or reword.
- Fix article draft visibility and scheduled publishing.
- Link Family Planning "Book Consultation" to the appointment flow; load events from Firestore, or narrow the scope.
- Reword/remove lab, backup, audit, MFA, E2EE claims that will not be built.

**Phase 5 — Documentation + rehearsal (days 9–10)**
- Update the thesis data dictionary to Firestore; fix figures/headings; add post-rule-layer metrics.
- Update `README.md`, `todo.md`, `database_structure.md`.
- Run the full demo twice, including API-down fallback, empty states, and a second patient account privacy check.
- Prepare a "Known Limitations" slide that matches the thesis (public dataset, not clinic-validated, screening aid only, internet required).

If the defense is sooner, cut Phase 4 and reword those claims; do not cut Phase 1 or the security fixes.

---

## 7. Proposed demo script (10 minutes)

1. **Admin login** → dashboard → point out appointment stats, high-risk card (real names/BP).
2. **Patient login** (patient 1) → Mother tab → log vitals with heart rate → show risk, probabilities, per-indicator labels, recommended action. Note the model version and the rule fallback badge if offline.
3. **Admin/midwife** → patient detail → Health Logs shows the new reading; high-risk card updates.
4. **Patient** → book appointment → show status `Schedule`.
5. **Midwife** → approve/reschedule → patient receives in-app notification (and push if enabled); show unread badge and mark-as-read.
6. **Patient** → Chat → assigned midwife only → send a question; **midwife** replies; show a second patient account cannot see the thread.
7. **Admin** → publish an article → patient Library shows it; a draft is not visible to the patient.
8. **Admin** → reports → patient/appointment/risk report → export PDF/Excel.
9. **Close** with the limitations slide: public dataset, decision support only, clinic validation pending.

---

## 8. Verified prediction-service facts (do not redo)

- Dataset: 1,014 raw → 562 exact duplicates removed → 452 → 1 record with HR 7 bpm removed → **451** clean (233 Low, 106 Moderate, 112 High).
- Split: **360 train / 91 test**, stratified 80:20; scaler fit on train only.
- Metrics: accuracy **0.6703**, 5-fold CV **0.6611 ± 0.0068**, macro-F1 **0.5675**, High recall **0.5652**, Moderate recall **0.1905** — reproduced from `training/export_model.py` and identical to `model.json`.
- Class order, softmax, unit conversion (mmol/L ↔ mg/dL), and rule order are correct. Critical → High; Low + elevated → Moderate; no downgrade path.
- `python test_prediction.py` → **8/8 pass** (Table 9 cases, HTTP contract, math).
- The service is ready; the remaining work is the Flutter integration and the edge cases in §4/P1-12.

---

## 9. Open decisions needed before fixes

1. **Defense date** — not set yet; this determines how much of Phase 4 is realistic.
2. **Blaze/billing** — not confirmed. Until it is, use local scheduled notifications for reminders and state that push is device-local; real FCM push and scheduled Cloud Functions require Blaze.
3. **Identity model** — **decided and implemented:** the clinic creates the patient account first with the default `MommaLife2026!` password; the patient changes it after first login. The Add Patient flow now creates the Auth account through a secondary Firebase app; the mobile profile has Change Password and the login screen has a working reset-email flow.
4. **Scope** — keep the five core modules; reword/remove lab reports, the backup screen/log, audit log, MFA, and E2EE claims unless they are actually built. Trying to keep all of them will dilute the five modules.
5. **Who edits the thesis** — the data dictionary, figure numbering, and post-rule evaluation table still need an owner in parallel with the code fixes.

---

## 10. Evidence index (key files)

| Finding | File / location |
|---|---|
| No prediction API call | `lib/core/constants/api_constants.dart:4`; `lib/core/services/risk_assessment_service.dart:15-70`; `lib/mobile/screens/mother/mother_screen.dart:58-70`; `lib/web/screens/patients/patient_detail_screen.dart:956-968` |
| Contract mismatch | `lib/domain/entities/vital_log.dart:25-35`; `mommalife-vitals-main/main.py` (response fields); `risk_model.py:208-231` |
| Missing age/HR | `mother_screen.dart:19-23`; `patient_detail_screen.dart:884-890` |
| Vitals pregnancy path mismatch | `firestore_vitals_datasource.dart:56,75,84-89`; `mother_screen.dart:97`; `patient_detail_screen.dart:689`; `health_dashboard_screen.dart:24`; `firestore_seed.ts:423,436,456` |
| Patient detail uses mock patient | `patient_detail_screen.dart:28-31,559-571`; `appointment_detail_screen.dart:29-32`; `appointment_edit_screen.dart:67-70` |
| Users screen is mock | `users_screen.dart:59-90,521` |
| High-risk query / rule | `firestore_vitals_datasource.dart` (`watchHighRiskPatients`); `firebase/firestore.rules` (no `{path=**}/pregnancies` rule) |
| High-risk card UID/0-0 | `admin_dashboard_screen.dart` card; `vitals_repository.dart:32-43` |
| Reminders missing | `notification_service.dart`; `main.dart:23-24`; `book_appointment_screen.dart:704-710`; `firebase/functions/src/controllers/appointments.ts` |
| Chat rules | `firebase/firestore.rules:221-244` |
| Patient write rules | `firebase/firestore.rules:58-114` |
| Public role endpoint | `firebase/functions/src/controllers/auth.ts:28-46` |
| Hardcoded vitals | `patient_detail_screen.dart:406-441` |
| Add patient ignores password | `patients_screen.dart:59-69`; `add_patient_dialog.dart:835-845` |
| Draft articles public | `firestore.rules:143-146` |
| Scheduled publish bug | `firebase/functions/src/controllers/articles.ts:9-20` |
| Notification rules | `firestore.rules:246-249`; `firestore_notifications_datasource.dart:116-125` |
| Staff dashboard all appointments | `staff_dashboard_screen.dart:67-69` |
| iOS not configured | `lib/firebase_options.dart:20-38` |
| Toolchain mismatch | `pubspec.yaml` (`sdk: ^3.13.1`); `flutter --version` (Dart 3.12.2); `flutter analyze` dependency-resolution error |
| Mobile reschedule duplicates | `book_appointment_screen.dart:690-710` |
| Admin edit may reset date | `appointment_edit_screen.dart:34-47` |
| Sidebar logout does not sign out | `desktop_layout.dart:70` |
| Blood-sugar/temperature units | `mother_screen.dart:241,300`; `risk_assessment_service.dart:30-50` |
| Excel export uses PDF share API | `lib/core/utils/export_utils.dart:330-335` |
| Staff blocked from CMS/reports | `lib/core/router/app_router.dart:55-60` |
| Model verification | `mommalife-vitals-main/training/export_model.py`; `model.json`; `test_prediction.py`; `risk_model.py`; `main.py` |
| Missing-sugar false Moderate | `main.py:176-183`; `risk_model.py:257`; `score_health_log.py:26-28` |
| Data dictionary mismatch | thesis Tables 10–21 vs. `database_structure.md` vs. `firebase/firestore.rules` |
| Documentation drift | `README.md`; `todo.md`; `database_structure.md` §4.1/§5.1 |

---

## 11. Implementation progress (2026-12-01)

The first two implementation slices are complete; the rest of the P0 list is still open.

| Item | Status | What changed |
|---|---|---|
| **P0-11 Toolchain** | **Fixed** | `pubspec.yaml` SDK floor lowered to `>=3.12.0 <4.0.0`; `flutter pub get` succeeds; `flutter analyze` reports only the 2 pre-existing `dart:html` infos; **22 tests pass**; the release web build succeeds. |
| **P0-2 Vitals path** | **Fixed** | `FirestoreVitalsDataSource` now resolves the patient's `currentPregnancyId` (then the `isCurrent` query) for vitals, symptoms, moods, and journals. Removed the `pregnancyId ?? patientId` shadow-doc fallback. The risk mirror no longer swallows errors; a missing pregnancy raises a clear `StateError`. |
| **P0-3 Patient detail** | **Fixed** | Patient detail and appointment detail/edit headers now map the Firestore `Patient` (with a loading/not-found state) instead of the mock `patientsList`. The "Vital Signs" card now shows the latest real reading or "No vitals recorded yet" (temperature in °F). Added `patientDataFromPatient` and `ageFromDob` helpers + 3 mapping tests. |
| **P0-1 Prediction** | **Implemented, needs the live URL** | Added `PredictionApi`, `PredictionService`, `RISK_API_BASE_URL` (`--dart-define`), explicit snake_case → Firestore mapping, age/heart-rate fields in mobile and staff forms, probabilities/overrides/model version persisted, probability + per-indicator labels shown to the patient and staff, and a visible "Rules-based estimate" fallback. Removed the fabricated 0.85/0.78/0.92 "confidence" from the local rule fallback. 5 prediction tests cover the High-not-Low trap, API fallback, missing age, and the model roundtrip. |
| **P0-4 High-risk card** | **Code fixed, rule must be deployed** | Added the `{path=**}/pregnancies/{pregnancyId}` collection-group rule. The data source now enriches each row with the patient name and latest reading instead of UID/0-0. Extracted a shared `HighRiskPatientsCard` and added it to the staff/midwife dashboard; the admin pill now says "Moderate". **Run `firebase deploy --only firestore` before the demo.** |
| **P0-9 Patient account flow** | **Implemented** | The Add Patient flow now creates the Auth login through a short-lived secondary Firebase app (the admin stays signed in), saves `patients/{uid}` + the pregnancy with the new UID, and rolls the login back if the Firestore write fails. The dialog's `MommaLife2026!` default is shown to the admin for forwarding. Added a mobile **Change Password** dialog (re-auth + update) and a working **Forgot password?** reset email. |
| **P0-5 Reminders** | **Open** | Need the Blaze/local-notification decision. |
| **P0-6 Patient write rules** | **Partially fixed** | Transactions are now staff-write-only; patients may only create a booking (`Schedule`) or cancel their own appointment; notifications are owner-read/read-flag only. The profile/pregnancy/vitals field-level whitelists are still open (the risk mirror needs `riskLevel` until the prediction is server-side). |
| **P0-7 Chat privacy** | **Mostly fixed** | Conversation `list` now requires participation; `create` requires the caller in a two-person thread; message `create` verifies `senderId`; messages are append-only for participants. The assigned-midwife restriction (staff-doc id vs Auth UID) is still open. |
| **P0-8 Users screen** | **Open** | Still a hardcoded local list. |
| **P0-10 Role endpoint** | **Fixed in code, must remove deployed copy** | Deleted the unauthenticated `setUserRole` function. If it was already deployed, run `firebase functions:delete setUserRole` as well as redeploying. |
| **Live API URL** | **Needs input** | The prediction client is disabled until `RISK_API_BASE_URL` is set to the Render/local service. |

**Verification commands run:**

```text
flutter pub get                 # succeeded (4 transitive test packages downgraded)
flutter analyze                 # 2 pre-existing info-level issues, 0 errors
flutter test                    # 22 tests passed
flutter build web --release     # succeeded (826 s)
```

**Next recommended slice:** finish the field-level patient/pregnancy/vitals write rules (and test them in the Firestore emulator), then reminders (P0-5), the Users screen (P0-8), the assigned-midwife constraint, and the thesis/data-dictionary updates. The high-risk rule and all rules changes require `firebase deploy --only firestore` before they take effect; the Firebase CLI is not installed on this machine.
