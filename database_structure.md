# MommaLife — Database Structure

> Complete Firestore schema for the MommaLife system (mobile patient app + web admin app).
> Backend platform: **Cloud Firestore (NoSQL)** — collections are "tables", documents are "rows", fields are "columns".
> Auth: Firebase Authentication (email/password, `uid`). Files: Firebase Storage. Push: FCM.
> This doc is the single source of truth for the schema to implement; every table lists its fields based on the actual app screens.

---

## 1. Conventions & Naming

| Rule | Value |
|---|---|
| Collection IDs | `lowercase_snake_case`, plural nouns (`users`, `lab_reports`, `vitals`) |
| Field IDs | `lowercaseCamelCase` (`bpSystolic`, `createdAt`) |
| Document IDs | Firestore auto-ID, or `uid` when it is a key entity (users/patients) |
| "User id" fields | In this system **`userId` always references `users/{uid}`**; a patient doc may carry the same user for their own account |
| Dates/times | Firestore `Timestamp` (not ISO strings) |
| Money | `num` PHP pesos (`amount: 1200.00`) |
| Nested / 1:N data | Firestore **subcollections**. **Pregnancy-scoped records are physically nested under `pregnancies/{pregnancyId}/...`**: `patients/{id}/pregnancies/{pregnancyId}/vitals`, `.../appointments`, `.../transactions`, `.../journals`, `.../symptoms`; plus `events/{eventId}/participants`, `conversations/{conversationId}/messages` |
| Referencing / relations | Child or related docs hold parent reference fields (`patientId`, `pregnancyId`, `appointmentId`, `labId`) |
| Repeat patients | A patient has **1:N `pregnancies`**. `patients/{id}.currentPregnancyId` points at the active one. All pregnancy-scoped records live under that pregnancy's subcollections |
| Who can do what | Enforced by `firebase/firestore.rules` (RBAC via `users/{uid}.role`) |

### Firestore mental model → terms used here

| Concept | Firestore term | This document calls it |
|---|---|---|
| Table | Collection | **Collection** |
| Row | Document | **Doc** |
| Column | Field | **Field** |
| Row id | Document ID | **id** |
| Foreign key | Reference field | reference field (e.g. `patientId`, `pregnancyId`) |
| Join | Query by reference field / parent id | reference link |

A **subcollection** is effectively a child "table" whose "primary key" is scoped under a parent doc id
(e.g. `patients/{id}/pregnancies/{pregnancyId}/vitals/{vitalId}` is the "vitals" table keyed per pregnancy).

---

## 2. Entity-Relationship Overview

```
Firebase Auth (uid)
 └─ users/{uid}                    1:1   role source (patient | staff | admin)
     └─ patients/{uid}             1:1   patient profile (uid == patientId for app users)
         └─ pregnancies/*          1:N   pregnancy episodes (repeat patients = many)
             ├─ vitals/*           1:N   health logs from mobile (+ computed risk)
             ├─ appointments/*     1:N   bookings (walk-ins + pre-booked)
             ├─ transactions/*     1:N   billing
             ├─ journals/*         1:N   mood/reflection entries
             └─ symptoms/*         1:N   symptom log

patients/{id}.currentPregnancyId -> pregnancies/{id}  (the active pregnancy; its mirror fields
                                              currentEdd / currentTrimester are denormalized for cheap display)

lab_reports/*  (top-level)           1:N lab report "folders", linked to user + pregnancy + appointment
 └─ lab_reports/{id}/results/*       1:N individual lab result types (urinalysis, CBC, …)

urinalysis_reports/*                 1:N dedicated urinalysis result rows, linked to a lab (labId)

staff/*                              1:1 links to users/{uid} when the staff has a login
staff_invitations/*                  1:N pending invites
services/*, packages/*               1:N clinic catalog
articles/*, article_categories/*    1:N CMS content
events/*                             1:N seminars / workshops
 └─ events/{id}/participants/*       1:N registrants
conversations/*                      1:N chat threads
 └─ conversations/{id}/messages/*    1:N messages
notification_log/*, audit_log/*     append-only logs
```

---

## 3. Core Identity & Roles

### 3.1 `users/{userId}` — one doc per authenticated account

> `userId` = Firebase Auth `uid`.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | = document ID (uid) |
| `name` | `string` | yes | full name (register/admin) |
| `email` | `string` | yes | login email (rules check == `request.auth.token.email`) |
| `phone` | `string` | no | contact no. |
| `role` | `enum` | yes | `patient` \| `staff` \| `admin` — RBAC source of truth |
| `fcmToken` | `string` | no | push token (read by `notifyPatientOnAppointment`) |
| `profileImageUrl` | `string` | no | avatar (Storage) |
| `onboarded` | `bool` | no | onboarding completed |
| `isActive` | `bool` | no | account disabled |
| `createdAt` | `Timestamp` | auto | account creation |
| `lastLoginAt` | `Timestamp` | no | sync login time |

**Rules:** owner reads/writes own doc; staff read all; admin may update `role`. No self role promotion.

---

### 3.2 `patients/{patientId}` — patient profile

> `patientId` = patient's `uid` (app user) **or** a generated id for staff-created / walk-in patients with no account.
> Holds only **time-invariant** person data. Everything pregnancy/time-term-specific lives under `patients/{id}/pregnancies/*` (see 3.2.1). A repeat patient simply has multiple pregnancy docs.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `userId` | `string` | no | → `users/{uid}` (empty for staff-created patient without account) |
| `name` | `string` | yes | full name |
| `email` | `string` | no | personal email |
| `phone` | `string` | no | contact number |
| `dateOfBirth` | `Timestamp` | no | DOB |
| `gender` | `enum` | no | `female` \| `male` \| `other` |
| `age` | `int` | derived | computed from `dateOfBirth` |
| `bloodType` | `string` | no | e.g. `O+` |
| `address` | `string` | no | home address |
| `emergencyContact` | `map` | no | `{ name, phone, relationship }` |
| `weightKg` | `num` | no | current body weight (person-level) |
| `heightCm` | `num` | no | for BMI / predictions |
| `currentPregnancyId` | `string` | no | → `pregnancies/{id}` — the **active** pregnancy (repeat patients switch after delivery) |
| `currentEdd` | `Timestamp` | derived | mirrored from current pregnancy for cheap display (kept in sync) |
| `currentTrimester` | `enum` | derived | mirrored from current pregnancy (`1` \| `2` \| `3`) |
| `status` | `enum` | yes | `active` \| `inactive` \| `archived` |
| `lastVisited` | `Timestamp` | no | last appointment date (across pregnancies) |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |

**Subcollections:** `pregnancies` (the 1:N pregnancy episodes; all record subcollections hang under a pregnancy, **not** directly under the patient).

**Rules:** owner (`patientId == auth.uid`) or staff may read/write. Used by the **New Patient / Edit Patient** modals (currently missing — to implement).

---

### 3.2.1 `patients/{patientId}/pregnancies/{pregnancyId}` — pregnancy episode (NEW — repeat-patient model)

> **Core addition.** Each pregnancy (current + all historical) is one doc. A repeat patient with different births has **2+ pregnancy docs**; `patients/{id}.currentPregnancyId` points to the active one. `riskLevel` is **per-pregnancy** (drives the High-Risk dashboard via the current pregnancy). On delivery the doc flips to `delivered` and its `dateOfBirth`/`deliveryMode` populate, doubling as the birth record.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (`pregnancyId`) |
| `patientId` | `string` | yes | → `patients/{id}` |
| `number` | `int` | yes | nth pregnancy (`1`, `2`, `3`, …) — the "repeat patient" counter |
| `startDate` | `Timestamp` | yes | LMP / pregnancy start |
| `edd` | `Timestamp` | yes | EDD for **this** pregnancy |
| `dueDate` | `Timestamp` | no | alias of `edd` (kept for older screens) |
| `trimester` | `enum` | derived | `1` \| `2` \| `3` (computed from startDate/edd) |
| `weeksGestation` | `int` | derived | current gestational weeks |
| `dateOfBirth` | `Timestamp` | no | **nullable** — birth date of this pregnancy, set after delivery |
| `deliveryMode` | `enum` | no | `vaginal` \| `c-section` \| `unknown` |
| `assignedMidwifeId` | `string` | no | → `staff/{id}` — midwife for **this** pregnancy |
| `assignedDoctorId` | `string` | no | → `staff/{id}` — doctor for **this** pregnancy |
| `riskLevel` | `enum` | computed | `low` \| `medium` \| `high` — from this pregnancy's latest vitals |
| `isCurrent` | `bool` | yes | `true` for the active pregnancy |
| `status` | `enum` | yes | `active` \| `delivered` \| `miscarried` \| `archived` |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |

**Subcollections (pregnancy-scoped records physically nest here):** `vitals`, `appointments`, `transactions`, `journals`, `symptoms`.

**Rules:** owner or staff read/write.

---

## 4. Health & Vitals

### 4.1 `patients/{patientId}/pregnancies/{pregnancyId}/vitals/{vitalId}` — health logs (from mobile Mother tab)

> A **health log** tied to one pregnancy. Each save from the mobile vitals form creates one doc; staff-entered logs (Patient Detail → Log Vitals) also land here with `loggedFrom: 'staff'`. The computed `riskLevel` + `predictions` feed the Patient Detail "Health Logs" tab and the Dashboard "High-Risk Patients" card (current pregnancy's risk).

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `patientId` | `string` | yes | → `patients/{id}` |
| `pregnancyId` | `string` | yes | → `pregnancies/{id}` — which pregnancy this log belongs to |
| `bpSystolic` | `int` | yes | systolic BP (mmHg) |
| `bpDiastolic` | `int` | yes | diastolic BP (mmHg) |
| `bloodSugar` | `num` | yes | mg/dL |
| `bodyTemp` | `num` | yes | °F |
| `heartRate` | `int` | no | BPM |
| `spo2` | `int` | no | % |
| `respiratoryRate` | `int` | no | rpm |
| `weightKg` | `num` | no | — |
| `mood` | `enum` | no | `Happy` \| `Calm` \| `Okay` \| `Anxious` \| `Sad` |
| `notes` | `string` | no | patient note |
| `loggedAt` | `Timestamp` | yes | time of log |
| `loggedFrom` | `enum` | yes | `mobile` \| `staff` |
| `riskLevel` | `enum` | computed | `low` \| `medium` \| `high` — rule-based score from readings |
| `predictionDate` | `Timestamp` | computed | when the prediction was evaluated |
| `predictions` | `map` | computed | `{ "bloodPressureLabel": "Normal|Elevated|High", "bloodSugarLabel": "Normal|Elevated|High", "temperatureLabel": "Normal|Febrile", "recommendedAction": "string", "riskLevel": "low|medium|high", "confidence": num }` |
| `predictionNote` | `string` | computed | human-readable prediction summary / recommendation |

> To keep the mobile `Mother`/dashboard data flowing into the admin side, a `vitalId` copy reference is kept and staff query vitals across pregnancies via `collectionGroup('vitals')`, then resolve the parent pregnancy/patient.

---

## 5. Appointments, Transactions, Lab Reports

### 5.1 `patients/{patientId}/pregnancies/{pregnancyId}/appointments/{appointmentId}` — patient appointments

> Both walk-in (staff POS / front desk) and pre-booked (mobile) appointments live here, nested under the pregnancy whose visit they belong to. Cloud function `notifyPatientOnAppointment` fires on `create`. **The `appointmentId` is the lab report's key link** — a visit produces lab reports against its appointment.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `patientId` | `string` | yes | → `patients/{id}` |
| `pregnancyId` | `string` | yes | → `pregnancies/{id}` — which pregnancy the visit belongs to |
| `service` | `string` | yes | display service (`Prenatal Checkup`) |
| `type` | `enum` | yes | `Check-up` \| `Follow-up` \| `Ultrasound` \| `Consultation` \| `Walk-in` \| `Prenatal Checkup` |
| `startAt` / `datetime` | `Timestamp` | yes | scheduled date + time |
| `serviceId` | `string` | no | → `services/{id}` |
| `mode` | `enum` | yes | `In-Person` \| `Online` |
| `status` | `enum` | yes | `Schedule` \| `Confirmed` \| `Completed` \| `Inpatient` \| `Outpatient` \| `Cancelled` \| `No-Show` |
| `walkIn` | `bool` | no | booked at front-desk / POS vs mobile |
| `reason` | `string` | no | cancellation reason |
| `notes` | `string` | no | — |
| `createdBy` | `string` | no | staff/patient uid |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |

**Reason column** (added): used by the **Cancel appointment modal** (currently missing on the admin list/detail).

---

### 5.2 `patients/{patientId}/transactions/{transactionId}` — billing

> **Implemented path** (matches appointments): transactions live at the **patient level**, not under a pregnancy — `pregnancyId` remains an optional link field. Walk-in receipts (no registered patient) are stored under the shared **`patients/__walkins__/transactions/{id}`** segment with the typed patient name snapshot on the document.
>
> **Historical data preservation / snapshotting:** line items are denormalized into each document (`items` array below) at checkout, so later edits or deletions of `services/{id}` / `packages/{id}` **never alter recorded history** (amounts/names are frozen at purchase time). `status` is the only mutable field; set via `update({status, updatedAt})`.
>
> Queried with `collectionGroup('transactions')` for the Web **Reports → Transactions Report** screen and `patients/{id}/transactions` for the **Patient Detail → Transactions** tab. (The Flutter app writes `datetime`/`createdAt` as `Timestamp`.)

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (= receipt no., e.g. `TXN-<millis>`) |
| `patientId` | `string` | yes | → `patients/{id}` |
| `patientName` | `string` | yes | snapshot of the patient / walk-in name |
| `pregnancyId` | `string` | no | → `pregnancies/{id}` (optional link) |
| `appointmentId` | `string` | no | → linked appointment (optional link) |
| `serviceId` | `string` | no | → `services/{id}` (optional link) |
| `items` | `array<map>` | yes | snapshot line items: `[{serviceId, name, price, quantity, isPackage, category}]` |
| `description` | `string` | yes | e.g. `Prenatal Checkup, Ultrasound (x2)` (item-name summary) |
| `amount` / `totalAmount` | `num` | yes | ₱ (both keys written) |
| `method` / `paymentMethod` | `enum` | yes | `Cash` \| `GCash` \| `Credit Card` \| `Debit` \| `PhilHealth` \| `Other` |
| `status` | `enum` | yes | `Paid` \| `Pending` \| `Refunded` \| `Cancelled` |
| `reference` | `string` | no | GCash / OR / transfer reference no. |
| `datetime` | `Timestamp` | yes | transaction time |
| `createdAt` | `Timestamp` | yes | when the record was created |
| `updatedAt` | `Timestamp` | no | last status change |
| `walkIn` | `bool` | yes | true when patientId is `__walkins__` |

---

### 5.3 `lab_reports/{labReportId}` — lab report "folder" (TOP-LEVEL, linked to user + appointment)

> **Lab Reports tab** in Patient Detail (beside Appointments & Transactions). A **lab report is linked to an appointment** (`appointmentId`, nullable for general well-checks) and **connects to many lab results** via real reference fields (see 5.4/5.5).
>
> **Example of the requested relationship:** *lab_report id = LR-1, userId = 123, date = 2025-01-30, appointmentId = APP-55 (nullable) → is connected to urinalysis_reports id = URI-1 via `labId = LR-1`.*

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (`labReportId`) |
| `userId` | `string` | yes | → `users/{uid}` (the user this report belongs to) |
| `patientId` | `string` | no | → `patients/{id}` (duplicated for direct patient queries) |
| `appointmentId` | `string` | no | → `patients/{id}/pregnancies/{pregId}/appointments/{id}` — **nullable**; the appointment whose visit produced this report (view-more link on appointment detail) |
| `pregnancyId` | `string` | no | → `pregnancies/{id}` — which pregnancy the report belongs to (query convenience) |
| `reportNumber` | `string` | no | human id `LR-0001` |
| `date` | `Timestamp` | yes | report date |
| `status` | `enum` | yes | `pending` \| `in-progress` \| `completed` |
| `orderedBy` | `string` | no | → `staff/{id}` |
| `reviewedBy` | `string` | no | → `staff/{id}` |
| `notes` | `string` | no | clinical notes |
| `resultIds` | `array<string>` | no | ids of the individual results connected to this report (`urinalysis_reports`, see 5.5) |
| `type` | `enum` | no | primary result type shorthand (`urinalysis`, `bloodCount`, …) for quick listing |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |

> This collection is **top-level** (not nested under patients) so that a lab result (e.g. urinalysis) can be authored/authored-to by different labs and referenced by id from multiple reports, matching the requested design where `lab_report` is the hub.

---

### 5.4 `lab_reports/{labReportId}/results/{labResultId}` — lab result types (generic)

> Individual lab test results (CBC, blood glucose, cholesterol, thyroid, ultrasound, …). The **`labReportId` back-reference keeps the "connected to" link explicit** for queries.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (`labResultId`) |
| `labReportId` | `string` | yes | → parent `lab_reports/{id}` |
| `userId` | `string` | yes | → `users/{uid}` |
| `patientId` | `string` | no | → `patients/{id}` |
| `type` | `enum` | yes | `urinalysis` \| `bloodCount` \| `bloodGlucose` \| `cholesterol` \| `thyroid` \| `ultrasound` \| `hba1c` \| `other` |
| `testName` | `string` | no | display name |
| `parameters` | `array<map>` | yes | `[{ "name", "value", "unit", "referenceRange", "isAbnormal" }]` |
| `resultSummary` | `string` | no | e.g. `Negative`, `Within normal limits` |
| `isNormal` | `bool` | no | overall flag |
| `status` | `enum` | yes | `pending` \| `completed` |
| `performedBy` | `string` | no | → `staff/{id}` |
| `performedAt` | `Timestamp` | no | — |
| `attachmentUrl` | `string` | no | scanned result (Storage) |
| `notes` | `string` | no | — |

---

### 5.5 `urinalysis_reports/{uriRepId}` — dedicated urinalysis result rows (top-level)

> The explicit "table" the product spec calls out. Each row is one urinalysis result **connected to a lab report** via `labId`. The name `urinalysis_reports` mirrors the sample (`uri_rep`, `user-id`, `lab id`, `created-at`).

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (`uriRepId`) |
| `userId` | `string` | yes | → `users/{uid}` the result belongs to |
| `labId` | `string` | yes | → `lab_reports/{id}` the result is connected to (join key, matches requested `lab id`) |
| `patientId` | `string` | no | → `patients/{id}` (query convenience) |
| `createdAt` | `Timestamp` | auto | creation time (matches requested `created-at`) |
| `color` | `string` | no | e.g. `Yellow`, `Cloudy` |
| `appearance` | `string` | no | `Clear`, `Slightly cloudy` |
| `ph` | `num` | no | pH value |
| `specificGravity` | `num` | no | 1.005–1.030 |
| `protein` | `string` | no | `Negative`, `Trace`, `+`, `++` |
| `glucose` | `string` | no | `Negative`, `+`, `++` |
| `ketones` | `string` | no | `Negative`, `Trace` |
| `bilirubin` | `string` | no | `Negative` |
| `blood` | `string` | no | `Negative`, `Trace`, `+` |
| `leukocytes` | `string` | no | `Negative`, `Trace` |
| `nitrite` | `string` | no | `Negative` |
| `isNormal` | `bool` | no | overall result flag |
| `summary` | `string` | no | clinician summary |
| `performedBy` | `string` | no | → `staff/{id}` |
| `performedAt` | `Timestamp` | no | — |

> Any other dedicated lab type (CBC, blood sugar, etc.) can follow this same "dedicated top-level table keyed by `labId`" pattern and be referenced from `lab_reports/{id}.resultIds`.

---

### 5.6 `patients/{patientId}/pregnancies/{pregnancyId}/journals/{journalId}` — mood/reflection journal (mobile)

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | = millis timestamp |
| `patientId` | `string` | yes | → `patients/{id}` |
| `pregnancyId` | `string` | yes | → `pregnancies/{id}` |
| `date` | `Timestamp` | yes | entry date/time |
| `mood` | `enum` | yes | `Happy` \| `Calm` \| `Okay` \| `Anxious` \| `Sad` |
| `term` | `string` | no | e.g. `Trimester 2: 15w 5d` |
| `note` | `string` | no | reflection text |

### 5.7 `patients/{patientId}/pregnancies/{pregnancyId}/symptoms/{symptomId}` — symptom log

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `patientId` | `string` | yes | → `patients/{id}` |
| `pregnancyId` | `string` | yes | → `pregnancies/{id}` |
| `symptom` | `string` | yes | `Weakness`, `Nausea`, … |
| `severity` | `enum` | no | `mild` \| `moderate` \| `severe` |
| `note` | `string` | no | — |
| `loggedAt` | `Timestamp` | yes | — |

---

## 6. Staff & Clinic Catalog

### 6.1 `staff/{staffId}` — clinic staff

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `userId` | `string` | no | → `users/{uid}` (when staff has a login) |
| `name` | `string` | yes | full name |
| `email` | `string` | yes | work email |
| `phone` | `string` | no | — |
| `role` | `enum` | yes | `Admin` \| `Doctor` \| `Nurse` \| `Midwife` \| `Content Editor` \| `Staff` |
| `department` | `enum` | yes | `Maternity` \| `OB-GYN` \| `Pediatrics` \| `Family Planning` \| `Clinical Nursing` \| `Clinic Administration` |
| `specialty` | `string` | no | specialty / license no. |
| `status` | `enum` | yes | `Active` \| `Inactive` |
| `schedule` | `map` | no | weekly availability `{ "Mon": "11:00 PM–12:30 PM", … }` |
| `createdAt` | `Timestamp` | auto | — |

**Rules:** staff read; admin write. Powers the **Staff dashboard** and Staff CRUD (Staffs nav item).

---

### 6.2 `staff_invitations/{invitationId}` — pending staff invites

| Field | Type | Required | Use |
|---|---|---|---|
| `email` | `string` | yes | invited email |
| `role` | `enum` | yes | prospective role |
| `token` | `string` | yes | unique invite code |
| `status` | `enum` | yes | `pending` \| `accepted` \| `expired` |
| `invitedBy` | `string` | yes | → `staff/{id}` |
| `createdAt` | `Timestamp` | auto | — |
| `expiresAt` | `Timestamp` | no | — |

---

### 6.3 `services/{serviceId}` — service catalog

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `name` | `string` | yes | e.g. `Pre-Natal Services` |
| `category` | `enum` | yes | `Prenatal` \| `Consultation` \| `Other` \| `Lab` \| `Family Planning` \| `Postnatal` \| `Delivery` |
| `price` | `num` | yes | ₱ |
| `duration` | `string` | no | `30 mins`, `Varies` |
| `description` | `string` | no | — |
| `status` | `enum` | yes | `active` \| `archived` |

---

### 6.4 `packages/{packageId}` — maternity packages

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `name` | `string` | yes | e.g. `Maternal Care Package (MCP)` |
| `tagline` | `string` | no | — |
| `description` | `string` | no | — |
| `serviceIds` | `array<string>` | no | → `services/{id}` (bundled services) |
| `items` | `array<map>` | yes | `[{ "name", "price" }]` line items |
| `total` | `num` | no | stored total (UI derives sum) |
| `status` | `enum` | yes | `active` \| `archived` |

---

## 7. Content & CMS

### 7.1 `articles/{articleId}` — CMS content

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `title` | `string` | yes | — |
| `slug` | `string` | yes | unique URL slug |
| `excerpt` | `string` | no | summary |
| `content` | `string` | yes | body (paragraphs `\n\n`) |
| `featuredImage` | `string` | no | Storage URL |
| `heroImage` | `string` | no | Storage URL |
| `authorName` | `string` | no | display author |
| `authorId` | `string` | no | → `staff/{id}` |
| `categoryId` | `string` | yes | → `article_categories/{id}` |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |
| `status` | `enum` | yes | `draft` \| `scheduled` \| `published` \| `archived` |
| `publishedAt` | `Timestamp` | no | — |
| `isFeatured` | `bool` | no | featured flag |
| `isPinned` | `bool` | no | pin to top |
| `visibility` | `enum` | yes | `public` \| `private` \| `members_only` |

**Rules:** published/public readable by all; staff CRUD. Cloud function promotes `scheduled → published`.

### 7.2 `article_categories/{categoryId}`

| Field | Type | Required | Use |
|---|---|---|---|
| `name` | `string` | yes | `Prenatal Care` \| `Postnatal Care` \| `Nutrition` \| `Labor & Delivery` \| `Newborn Care` \| `Parenting` |
| `slug` | `string` | no | — |
| `description` | `string` | no | — |

---

## 8. Events / Seminars (Event Management)

### 8.1 `events/{eventId}` — seminars / workshops

> Source of the mobile **Upcoming Seminars** (Planning screen). Admin creates/views/edits/cancels these; patients see published events and open `event_detail_screen` (details + participants). "Book Consultation" on the planning screen redirects to the **Book Appointment** flow; seminars shown there become pre-fill sources for booking.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID |
| `title` | `string` | yes | e.g. `Healthy Spacing & Consulting` |
| `type` | `enum` | yes | `Seminar` \| `Workshop` \| `Webinar` \| `Consultation Drive` \| `Other` |
| `description` | `string` | no | full description |
| `startDate` | `Timestamp` | yes | event date |
| `startTime` | `string` | yes | display time `7:00 PM` |
| `endTime` | `string` | no | display time |
| `location` | `string` | yes | `Online`, `Clinic` or address |
| `mode` | `enum` | yes | `Online` \| `In-Person` |
| `capacity` | `int` | no | max registrants |
| `registeredCount` | `int` | no | derived from participants |
| `coverImageUrl` | `string` | no | Storage URL |
| `status` | `enum` | yes | `draft` \| `published` \| `completed` \| `cancelled` |
| `registrationDeadline` | `Timestamp` | no | — |
| `isRegistrationOpen` | `bool` | no | — |
| `createdBy` | `string` | yes | → `staff/{id}` |
| `createdAt` | `Timestamp` | auto | — |
| `updatedAt` | `Timestamp` | auto | — |

#### 8.1.1 `events/{eventId}/participants/{participantId}` — registrants

| Field | Type | Required | Use |
|---|---|---|---|
| `patientId` | `string` | no | → `patients/{id}` (empty for walk-in registrations) |
| `userId` | `string` | no | → `users/{uid}` |
| `name` | `string` | yes | registrant name |
| `email` | `string` | no | — |
| `status` | `enum` | yes | `registered` \| `attended` \| `cancelled` \| `waitlisted` |
| `registeredAt` | `Timestamp` | auto | — |
| `attendedAt` | `Timestamp` | no | — |
| `notes` | `string` | no | — |

**Rules:** staff read/write all; patients read published events and may create their own participant doc.

---

## 9. Chat / Messaging

### 9.1 `conversations/{conversationId}` — chat threads (1:1 private)

Each conversation is strictly between **one patient and one staff member**. No third party can see, join, or access the conversation. The conversation ID follows the pattern `conv-{patientId}-{staffId}` to guarantee uniqueness per staff-patient pair.

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | document ID (`conv-{patientId}-{staffId}`) |
| `participantIds` | `array<string>` | yes | exactly 2 uids: `[patientId, staffId]` |
| `patientId` | `string` | yes | → `patients/{id}` |
| `staffId` | `string` | yes | → `staff/{id}` |
| `peer` | `map` | yes | `{ id, name, initials, type, online }` — staff side |
| `patient` | `map` | yes | `{ id, name, initials, type, online }` — patient side |
| `unread` | `map` | yes | `{ "<uid>": int }` — per-user unread count |
| `lastMessage` | `string` | no | preview on lists |
| `lastMessageAt` | `Timestamp` | no | — |
| `createdAt` | `Timestamp` | auto | — |

#### 9.1.1 `conversations/{conversationId}/messages/{messageId}`

| Field | Type | Required | Use |
|---|---|---|---|
| `senderId` | `string` | yes | uid |
| `text` | `string` | yes | body (empty for media) |
| `sentAt` | `Timestamp` | yes | — |
| `readAt` | `Timestamp` | no | — |
| `type` | `enum` | yes | `text` \| `audio` \| `photo` |
| `attachmentUrl` | `string` | no | Storage URL |
| `duration` | `num` | no | audio length (sec) |

#### 9.1.2 Access Control (Firestore Rules)

- **Read**: only `participantIds` contains `auth.uid` — no `isStaff()` bypass
- **Create**: any signed-in user (but must add themselves to `participantIds`)
- **Update**: only participants
- **Delete**: admin only

This ensures strict 1:1 privacy — no third party (other staff, other patients) can view, edit, or join the conversation.

#### 9.1.3 Migration

Existing shared conversations (one per patient) must be migrated to per-staff threads. Run:
```bash
cd firebase/functions
npx ts-node scripts/migrate_chat_to_per_staff.ts --dry-run   # preview
npx ts-node scripts/migrate_chat_to_per_staff.ts --execute    # apply
```

---

## 10. Notifications, Settings, Audit

### 10.1 `notification_log/{notificationId}` — notifications (mobile center + web header dropdown)

| Field | Type | Required | Use |
|---|---|---|---|
| `userId` | `string` | yes | recipient uid |
| `title` | `string` | yes | — |
| `body` | `string` | yes | — |
| `type` | `enum` | yes | `appointment` \| `vitamins` \| `system` \| `lab` \| `event` \| `message` |
| `read` | `bool` | no | read/unread (powers header unread badge + dropdown) |
| `data` | `map` | no | `{ "appointmentId": … }` deep-link payload |
| `createdAt` | `Timestamp` | auto | — |

> Powers the **notification modal dropdown** and the red badge in the web header (currently a static pill eye — to wire).

### 10.2 `settings/{userId}` (or `settings/profile` screen backing store)

| Field | Type | Required | Use |
|---|---|---|---|
| `id` | `string` | yes | = user uid |
| `notificationsEnabled` | `bool` | no | push toggle |
| `emailNotifications` | `bool` | no | — |
| `language` | `string` | no | `en` (default) |
| `privacyProfilePublic` | `bool` | no | — |
| `updatedAt` | `Timestamp` | auto | — |

> Backs the **Settings** screen (a new screen — currently `onPressed: () {}` on the header gear). Profile edits update `users`/`patients`.

### 10.3 `audit_log/{auditId}` — admin audit trail

| Field | Type | Required | Use |
|---|---|---|---|
| `action` | `string` | yes | `create/update/delete` |
| `actorId` | `string` | yes | uid |
| `collection` | `string` | yes | affected collection |
| `targetId` | `string` | yes | affected doc id |
| `before` | `map` | no | snapshot |
| `after` | `map` | no | snapshot |
| `timestamp` | `Timestamp` | auto | — |

---

## 11. Enums & Lookups (normalized)

| Enum | Values |
|---|---|
| `user.role` | `patient`, `staff`, `admin` |
| `patient.status` | `active`, `inactive`, `archived` |
| `patient.riskLevel` | `low`, `medium`, `high` |
| `vitals.mood` | `Happy`, `Calm`, `Okay`, `Anxious`, `Sad` |
| `vitals.loggedFrom` | `mobile`, `staff` |
| `appointment.status` | `Schedule`, `Confirmed`, `Completed`, `Inpatient`, `Outpatient`, `Cancelled`, `No-Show` |
| `appointment.type` | `Check-up`, `Follow-up`, `Ultrasound`, `Consultation`, `Walk-in`, `Prenatal Checkup` |
| `appointment.mode` | `In-Person`, `Online` |
| `transaction.method` | `Cash`, `GCash`, `Credit Card`, `Debit`, `PhilHealth`, `Other` |
| `transaction.status` | `Paid`, `Pending`, `Refunded`, `Cancelled` |
| `lab_report.status` | `pending`, `in-progress`, `completed` |
| `lab_result.type` | `urinalysis`, `bloodCount`, `bloodGlucose`, `cholesterol`, `thyroid`, `ultrasound`, `hba1c`, `other` |
| `urinalysis.color` | `Yellow`, `Pale Yellow`, `Amber`, `Red`, `Dark` |
| `article.status` | `draft`, `scheduled`, `published`, `archived` |
| `article.visibility` | `public`, `private`, `members_only` |
| `event.status` | `draft`, `published`, `completed`, `cancelled` |
| `event.type` | `Seminar`, `Workshop`, `Webinar`, `Consultation Drive`, `Other` |
| `participant.status` | `registered`, `attended`, `cancelled`, `waitlisted` |
| `service.category` | `Prenatal`, `Consultation`, `Other`, `Lab`, `Family Planning`, `Postnatal`, `Delivery` |
| `staff.role` | `Admin`, `Doctor`, `Nurse`, `Midwife`, `Content Editor`, `Staff` |
| `staff.department` | `Maternity`, `OB-GYN`, `Pediatrics`, `Family Planning`, `Clinical Nursing`, `Clinic Administration` |
| `notification.type` | `appointment`, `vitamins`, `system`, `lab`, `event`, `message` |

---

## 12. Indexes (`firestore.indexes.json`)

> Firestore auto-creates single-field indexes; only **composite/collectionGroup** queries need declarative indexes. Below is the full catalog; rows marked ✅ are the ones the current code actually queries and are now **deployed**. The rest can be added as their queries land (running a query without its index surfaces an error Cloud Console suggests).

| Collection / query | Composite index | Status |
|---|---|---|
| `collectionGroup('pregnancies')` (High-Risk card) | `isCurrent` ASC + `riskLevel` ASC | ✅ deployed (`firestore.indexes.json`) |
| `articles` (scheduled → published) | `status` ASC + `publishedAt` ASC | ✅ deployed (`firestore.indexes.json`) |
| `collectionGroup('appointments')` | `datetime` ASC; `datetime` ASC + `status` ASC | add when queried |
| `collectionGroup('vitals')` | `riskLevel` ASC | add when queried |
| `patients/{id}/pregnancies/{preg}/appointments` | `status` ASC + `datetime` ASC (upcoming/past) | add when queried |
| `patients/{id}/pregnancies/{preg}/appointments` | `walkIn` ASC + `datetime` ASC (today's walk-ins) | add when queried |
| `patients/{id}/pregnancies/{preg}/vitals` | `loggedAt` DESC | add when queried |
| `patients/{id}/pregnancies/{preg}/transactions` | `datetime` DESC | add when queried |
| `lab_reports` | `userId` ASC + `date` DESC (patient's reports) | add when queried |
| `lab_reports` | `appointmentId` ASC (report ↔ appointment view-more) | add when queried |
| `urinalysis_reports` | `labId` ASC (results connected to a lab) | add when queried |
| `lab_reports/{id}/results` | `type` ASC | add when queried |
| `patients` | `status` ASC + `currentEdd` ASC | add when queried |
| `events` | `status` ASC + `startDate` ASC | add when queried |
| `events/{id}/participants` | `status` ASC | add when queried |
| `conversations/{id}/messages` | `sentAt` ASC | add when queried |
| `conversations` | `participantIds` array-contains + `lastMessageAt` DESC (chat list) | add when queried |
| `articles` | `isFeatured` ASC + `status` ASC | add when queried |
| `notification_log` | `userId` ASC + `createdAt` DESC | add when queried |

---

## 13. Security Rules Matrix (summary of `firestore.rules`)

| Collection | Read | Write |
|---|---|---|
| `users/{uid}` | owner, staff | owner (self, no role change), admin |
| `patients/*` + subcollections | owner, staff | owner, staff |
| `lab_reports` + `results` | owner (`userId == auth.uid`), staff | staff |
| `urinalysis_reports` | owner, staff | staff |
| `articles`, `article_categories` | public (published) | staff |
| `staff` | staff | admin |
| `staff_invitations` | admin | admin |
| `services`, `packages` | public | staff |
| `conversations/*` + `messages/*` | participant only (strict 1:1) | participant, admin delete |
| `events/*` + `participants/*` | public (published) / staff | staff; patient self-register |
| `notification_log` | signed-in | staff (or FCM function) |
| `settings` | owner | owner |
| `audit_log` | admin | staff |

---

## 14. Firebase Storage layout

| Path | Contents | Access |
|---|---|---|
| `article-images/{articleId}/*` | article featured/hero images | public read, staff write |
| `event-images/{eventId}/*` | seminar cover images | public read, staff write |
| `patient-documents/{patientId}/lab/*` | scanned lab results / attachments | owner + staff |
| `patient-documents/{patientId}/chat/*` | chat media | participant + staff |
| `avatars/{uid}/*` | user/staff avatars | owner + staff |

---

## 15. Cloud Functions (triggers)

| Function | Trigger | Behaviour |
|---|---|---|
| `syncRoleClaims` / `syncRoleClaimsOnSignIn` | Auth `beforeUserCreated` / `beforeUserSignedIn` | issues `role` custom claim |
| ~~`setUserRole`~~ | — | **Removed** — it accepted unauthenticated requests. Role changes go through an authenticated admin flow / the Users screen. |
| `publishScheduledArticles` | scheduled (every 15 min) | `scheduled → published` |
| `notifyPatientOnAppointment` | `patients/{id}/appointments` create | FCM push to patient (reads `users/{uid}.fcmToken`) |
| *(proposed)* `predictVitalsRisk` | `patients/{id}/pregnancies/{preg}/vitals` create/update | compute `riskLevel` + `predictions`, set `predictionDate`, update the **pregnancy's** `riskLevel` |
| *(proposed)* `notifyEventPublish` | `events` create/update | write `notification_log` rows for subscribers |

---

## 16. Worked Example — requested Lab ↔ Urinalysis linkage

The product asks for a relationship like:

> *lab_report id 1 with user id 123 is connected to urinalysis id 1 with lab_report id 1*

Concretely in Firestore:

**`lab_reports/LR-1`**
```jsonc
{
  "id": "LR-1",
  "userId": "123",
  "patientId": "P-123",
  "appointmentId": "APP-55",   // nullable — the appointment this report is tied to (view-more)
  "reportNumber": "LR-0001",
  "date": TO(2025-01-30),
  "status": "completed",
  "resultIds": ["URI-1", "CBC-1"],
  "type": "urinalysis"
}
```

**`urinalysis_reports/URI-1`**
```jsonc
{
  "id": "URI-1",
  "userId": "123",        // user-id
  "labId": "LR-1",        // lab id → connected back to the lab report
  "patientId": "P-123",
  "createdAt": TO(2025-01-30),
  "color": "Yellow",
  "ph": 5.5,
  "protein": "Negative",
  "glucose": "Negative",
  "isNormal": true
}
```

**`lab_reports/LR-1` (hub)**
```jsonc
// optional flattened alias if both tables must be queryable by the same key:
{
  "uriRepId": "URI-1",
  "userId": "123",
  "labId": "LR-1",
  "appointmentId": "APP-55"
}
```

**Appointment ↔ Lab linkage:** From `appointments/APP-55` → its visit, `lab_reports` where `appointmentId == "APP-55"` return `LR-1` → its `resultIds` include `URI-1` → the urinalysis row. The **Appointment view-more** section redirects to the Lab Reports tab keyed by that appointment.

---

## 17. Screen → Collection Mapping (what each screen must read/write)

| Screen | Collections read/written |
|---|---|
| Mobile — Splash / Login / Register | `users`, (auth) |
| Mobile — Home (mood, mini-calendar, My Health) | `patients`, `patients/*/vitals`, `patients/*/appointments`, `patients/*/journals`(mood) |
| Mobile — Mother / Vitals | `patients/*/vitals` (write), `patients` risk banner |
| Mobile — Appointments (calendar markers, book, detail, reschedule/cancel) | `patients/*/appointments`, `services`, `staff` (providers), `events` (seminars) |
| Mobile — Book Appointment (from consultation/seminar) | `patients/*/appointments` (create), `events` (prefill) |
| Mobile — Chat (send shows immediately) | `conversations/*/messages` |
| Mobile — Library | `articles`, `article_categories` |
| Mobile — Planning (remove pre-conception checklist, seminars clickable, book consultation → book appointment) | `events`, `events/*/participants`, `patients/*/appointments` |
| Mobile — Notifications | `notification_log` |
| Mobile — Profile (add logout) | `users`, `patients`, `settings` |
| Web — Dashboard (add High-Risk Patients card) | `patients` (riskLevel), `collectionGroup('vitals')` |
| Web — Patients list (add New Patient modal + Edit) | `patients` |
| Web — Patient detail (tabs: Appointments, Transactions, **Lab Reports**, Health Logs w/ predictions) | `patients`, `patients/*/appointments`, `patients/*/transactions`, `lab_reports`, `lab_reports/{id}/results`, `urinalysis_reports`, `patients/*/vitals` |
| Web — Appointment detail / edit / cancel (add cancel modal) | `patients/*/appointments`, linked `lab_reports` (view-more redirect) |
| Web — Appointments (New Appointment, View, Edit, Cancel) | `collectionGroup('appointments')`, `services`, `staff`, `patients` |
| Web — Staff dashboard | `staff`, `collectionGroup('appointments')` (today's walk-ins) |
| Web — Staff CRUD / POS / Walk-in nav + screen | `staff`, `patients`, `patients/*/appointments` (walkIn), `patients/*/transactions` (walk-in receipts under `patients/__walkins__`) |
| Web — Services / Packages | `services`, `packages` |
| Web — Articles CMS | `articles`, `authors`, `article_categories` |
| Web — Events Management + `event_detail_screen` | `events`, `events/*/participants` |
| Web — Messages (fix send) | `conversations`, `conversations/*/messages` |
| Web — Users | `users`, `staff` |
| Web — Reports (**Transactions Report — wired**) | `collectionGroup('transactions')` (snapshot line items preserved) |
| Web — Header: Settings / Notifications dropdown / Profile / Logout | `settings`, `notification_log`, `users`, `staff` (logout calls `authService.logout()`) |

---

## 18. Migration notes from the current codebase

- All screens currently use hardcoded mock arrays (`List<Map<String, dynamic>>`) — wire them collection-by-collection (start: `vitals`, `appointments`, `lab_reports`). **Done:** `vitals`, `appointments`, `transactions` (billing), health logs.
- Mock → collection mapping: `_patientsData` → `patients`, `_appointmentRows` → `appointments`, `_transactionRows` → `transactions` (**mapped — patient-detail tab now reads live `patients/*/transactions`**), `_servicesData` → `services`, `_packagesData` → `packages`, article schema → `articles`, `_staffData` → `staff`, seminar cards → `events`.
- Reported string dates (`30 Apr 2025 - 09:30 AM`) become `Timestamp`.
- The mobile `AppAccess`/patient doc is auto-provisioned on first login (`ensureUserExists`) — extend it to seed a matching `patients/{uid}` doc.
- The admin `patients_screen` "New Patient" button and row Edit action are currently dead placeholders — implement against `patients` using the same bottom-sheet CRUD pattern already used by `staff_screen` and `services_screen`.

---

## 19. Deployment / Seed status (Firebase project `mommalife-a90aa`)

Live: `firebase deploy --only firestore` (rules + `firestore.indexes.json`).

| Item | Status |
|---|---|
| `firestore.rules` — all collections, RBAC from `users/{uid}.role`; top-level `lab_reports`/`{id}/results`, `urinalysis_reports`, `events`/`participants`, `settings` | ✅ deployed |
| `firestore.indexes.json` — `pregnancies` (collectionGroup `isCurrent`+`riskLevel`) + `articles` (`status`+`publishedAt`) | ✅ deployed |
| Seed script — `firebase/functions/scripts/firestore_seed.ts` (Auth + full Firestore stack, idempotent, `--force`/`--purge`/`--env prod --confirm-prod`) | ✅ ready (see `docs/database-seeding.md`) |
| Seeded Auth users — 1 admin + 1 staff + 12 patients | ✅ created (**no passwords** — set via Console or `admin.auth().updateUser` before interactive login) |
| Seeded Firestore — users, staff, staff_invitations, patients, pregnancies (repeat/delivered), vitals, symptoms, journals, appointments, transactions, services, packages, article_categories, articles, lab_reports(+results), urinalysis_reports, events(+participants), conversations(+messages), notification_log, settings, audit_log | ✅ script writes these |

> Note: `lab_reports` is **top-level** (§5.3). A legacy nested `patients/{id}/lab_reports` rule remains in `firestore.rules` for backwards compatibility but the seed writes the top-level layout. `notifyPatientOnAppointment` trigger path is `patients/{id}/pregnancies/{preg}/appointments/*`.