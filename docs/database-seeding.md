# Database Seeding (Firestore + Auth)

Seeds a Firebase project with the **full data stack** so MommaLife renders real
data under the **physical-nesting pregnancy model** (repeat patients:
`patients/{id}/pregnancies/{pregId}/...`). The script runs as a privileged
Firebase Admin client, so it also creates **Auth users** and bypasses
`firestore.rules`.

## What it creates

| Area | Items |
|---|---|
| Auth | 1 admin (`admin@test.mommalife.app`), 1 staff/midwife (`midwife@test.mommalife.app`), 12 patients (`patient1..12@test.mommalife.app`) |
| `users/{uid}` | role doc for each account (`admin` / `staff` / `patient`) — **the RBAC source** used by rules |
| `staff`, `staff_invitations` | `staff-midwife` + a pending nurse invite |
| `patients/{uid}` | person-level profile + `currentPregnancyId`, `currentEdd`, `currentTrimester` |
| `patients/{uid}/pregnancies/{preg}` | one **current** (`isCurrent: true`, `status: active`) pregnancy per patient; patient `#1` also gets a **delivered** 2nd pregnancy to exercise the repeat-patient model |
| `.../vitals/*` | 2–3 logs per patient with computed `riskLevel` + `prediction` (mirrors `RiskAssessmentService`) |
| `.../symptoms/*`, `.../journals/*` | demo entries |
| `.../appointments/*` | 4 bookings (walk-in/pre-booked, In-Person/Online) |
| `.../transactions/*` | one paid prenatal transaction per patient, `pregnancyId`-scoped |
| `services`, `packages` | 4 services (`svc-1..4`) + 2 packages (`pkg-1..2`), matching the demo `ClinicService`/`MaternityPackage` fields |
| `article_categories`, `articles` | 6 categories + 5 published articles |
| `lab_reports` + `{id}/results`, `urinalysis_reports` | `LR-1`↔`URI-1` linkage (worked example from §5) |
| `events` + `participants` | 3 seminars, 2 registered participants |
| `conversations` + `messages` | 2 patient↔midwife threads with `peer` map + unread |
| `notification_log`, `settings/{uid}`, `audit_log` | sample notification, per-user settings, one audit row |

Seed emails/names/specs mirror the Flutter demo seeds in
`lib/data/datasources/firestore_vitals_datasource.dart` and
`firestore_appointments_datasource.dart`. Field names match the **Dart entity
attributes** the app reads (`ClinicService`/`MaternityPackage`/`StaffMember`/
`Article`/`ArticleCategory`/`ChatConversation`/`AppNotification`).

## Prerequisites

- Node 20, `firebase` CLI installed and logged in (`firebase login`).
- `firebase-admin` deps installed: `cd firebase/functions && npm install`.
- A Firestore database exists (see `docs/firebase-setup.md`).

## Step-by-step

### 1. Download a service-account key

1. Firebase Console → ⚙️ **Project settings → Service accounts**.
2. **Generate new private key** → download
   `mommalife-a90aa-firebase-adminsdk-*.json`.
3. Save it as
   `firebase/functions/scripts/serviceAccount.json`.

   > This file is ignored by git (`firebase/functions/.gitignore`). Never commit
   > a service-account key.

### 2. Deploy rules + indexes first

Rules and the **new pregnancy composite index** must exist before queries run
in the app:

```bash
cd firebase
firebase deploy --only firestore
```

This deploys `firestore.rules` (pregnancy-nested vitals/symptoms/transactions/
appointments, plus top-level `lab_reports`/`{id}/results`, `urinalysis_reports`,
`events`/`participants`, `settings`) and `firestore.indexes.json` (the
`collectionGroup('pregnancies')` index on `isCurrent` + `riskLevel` used by the
admin High-Risk card, and the `articles` `status` + `publishedAt` index).

### 3. Run the seed

```bash
cd firebase/functions
npm run seed
```

- **Idempotent:** Auth users are matched by email (never duplicated) and every
  doc write uses a **deterministic id behind a set-iff-missing guard**, so
  re-runs are true no-ops (use `--force` to overwrite).
- Re-run after a failed run is safe — it continues where it left off.

### 4. Purge / dedupe, then reseed (dev/scratch only)

The script owns every doc it writes (deterministic ids behind a
`set-iff-missing` guard) plus the seeded Auth accounts. To wipe those and start
clean — while **preserving the real admin** (`rodriguezdanielalollete@gmail.com`)
and any unrelated data — first delete your seeded Auth users with no password,
then:

```bash
npm run seed -- --purge       # deletes managed seeds, preserves the admin/passwords
npm run seed -- --force       # (re)write every managed doc
```

`--purge` removes only the seed's deterministic docs and seed-named Auth users;
it never touches the account tied to `PRESERVED_ADMIN_EMAIL`. `--force` then
rewrites everything idempotently.

### 5. Target a non-default project

The script uses the project owning `serviceAccount.json` (i.e. `--env prod`)
and requires an explicit ack before touching it:

```bash
npm run seed -- --env prod --confirm-prod
```

### 6. Set demo passwords on existing Auth users

Seed accounts use dummy emails, so Console **Reset password** never arrives.
The official Firebase CLI also has no `auth:set-password`. Use the Admin SDK
script (same `serviceAccount.json` as the seed). It **never** changes
`rodriguezdanielalollete@gmail.com`.

```bash
cd firebase/functions
npm run set-passwords
# optional:
npm run set-passwords -- --password 'OtherPass123!'
```

Default password: `MommaLife2026!` (override with `--password` or `SEED_PASSWORD`).
New users created by `npm run seed` get that password on create; existing users
are left unchanged until you run `set-passwords`.

## Verify end-to-end

1. **Mobile:** sign in with `patient1@test.mommalife.app` / `MommaLife2026!`
   → Mother tab shows seeded vitals/symptoms; Appointments lists the seeded bookings.
2. **Web admin:** sign in with `admin@test.mommalife.app` / `MommaLife2026!`
   (staff: `midwife@test.mommalife.app` / same password):
   - Dashboard **High-Risk Patients** card lists the high-risk patients (risk
     is read per-pregnancy via `collectionGroup('pregnancies')`).
   - Patients list/detail shows each patient's current pregnancy (edd/trimester
     mirrored from `currentEdd`/`currentTrimester`).
   - Patient `#1` shows a historical **delivered** pregnancy alongside the
     current one (repeat-patient model).

## Notes & caveats

- **Privileged client:** because it uses the Admin SDK, the seed bypasses RBAC
  rules. It seeds **data only**; permissions are exercised from the Flutter app.
- **Composite index required:** the High-Risk card's
  `collectionGroup('pregnancies')` query needs the compound index deployed in
  step 2. Without it Firestore returns an index-error from the app.
- **Passwords:** new seed Auth users are created with `MommaLife2026!` (or
  `SEED_PASSWORD`). Existing users keep their hash until `npm run set-passwords`.
  The preserved Gmail admin is never given a demo password. `--purge` preserves
  accounts whose email is not a seed-email, so your real admin keeps its
  password/session.
- **Auth users not affected by `--purge`:** only the seed-named emails
  (`patientN@…`, `midwife@…`, `admin@test…`) are deleted; `--purge` never touches
  the preserved admin. Rerun the seed after a purge to recreate them.
- **Purge is scoped:** `--purge` deletes only the seed's deterministic ids
  (services/packages/categories/articles/events/conversations/lab reports/audit)
  and patient-scoped subcollections for the 12 seeded patients. Non-seed data is
  left untouched.