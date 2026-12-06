# Firebase Setup (as performed)

Backend for MommaLife is a serverless Firebase stack: **Auth** (email/password) + **Firestore** (primary database) + Storage + FCM + Cloud Functions (TypeScript). This page documents how the real Firebase project was created and wired into the Flutter app, so the steps can be repeated or triaged later.

Project details:

| Item | Value |
|---|---|
| Firebase project id | `mommalife-a90aa` |
| Project alias (Firebase CLI) | `default` |
| Firestore database | `(default)` — Standard plan, `asia-southeast1`, **Production mode** |
| Auth sign-in method | Email/Password |
| Android app | `com.mommalife.com` |
| Web app | "MommaLife Web" |
| Generated Flutter config | `lib/firebase_options.dart` |

---

## 1. Firebase Console (one-time project setup)

1. Create the project **mommalife-a90aa** at console.firebase.google.com.
2. **Firestore** → Create database → `(default)` database id → **Standard** edition → region **asia-southeast1** → **Production mode**.
3. **Authentication** → Sign-in methods → enable **Email/Password**.
4. **Project settings → Your apps** → register:
   - Android app with package id `com.mommalife.com`.
   - Web app (any name, e.g. "MommaLife Web"). Keep the config snippet safe — `flutterfire configure` regenerates it next.

> Email-link (passwordless) sign-in was intentionally not enabled.

## 2. Connect Flutter to the project (`flutterfire`)

Install the CLI and (re)generate `lib/firebase_options.dart`:

```bash
dart pub global activate flutterfire_cli
flutterfire configure        # pick the "default" project, select android + web apps
```

Notes:
- `PUB_CACHE` is `C:\dev\.pub_cache` on this machine, so the shim lives at `C:\dev\.pub_cache\bin\flutterfire.bat`. Git Bash cannot run a `.bat` by bare name — invoke via:
  ```bash
  cmd //c "C:\dev\.pub_cache\bin\flutterfire.bat" configure
  ```
- `flutterfire configure` regenerates `lib/firebase_options.dart` and applies Android/Web platform config (the `google-services.json` / web config). Re-run it whenever you add a platform (e.g. iOS — requires a Mac) or switch environments.
- `lib/main.dart` initializes Firebase from `DefaultFirebaseOptions.currentPlatform`, wrapped in a try/catch so the app falls back to mock-data mode when Firebase isn't configured.

## 3. Deploy Firestore rules + indexes

Rules and composite indexes live in `firebase/`:

```bash
cd firebase
firebase deploy --only firestore    # deploys firestore.rules + firestore.indexes.json
```

- `firebase/firestore.rules` is the RBAC layer (patient vs staff vs admin).
- `firebase/firestore.indexes.json` holds composite indexes (deploy separately from code; there is no auto-index for compound queries).

### How rules resolve roles (doc-based)

Rules read the role from the signed-in user's document — `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role` — the same field the app reads in `currentUserProvider`. No custom claims are involved (they can't be deployed on the free Spark plan), so roles apply instantly after a console edit. Two consequences:

- **No self-promotion:** `users` `create` is only allowed for the owner **and** only with `role == 'patient'`; role edits require an admin.
- **Migration path:** the claims-based `isRole()` (`request.auth.token.role`) is kept commented in the rules file — if the project moves to Blaze + Cloud Functions later, uncommenting it plus the role-claims functions (`firebase/functions/`) is the swap.

## 4. Grant admin access (roles live in Firestore)

Roles are **not** stored in code and (on the free Spark plan) **not** set as Auth claims — the app reads `role` from the Firestore document `users/{uid}`:

```
users/{uid}  { email, name, role }   # role ∈ patient | staff | admin
```

- On first login the app auto-creates the document with `role: "patient"` (`ensureUserExists` never overwrites an existing doc, so pre-assigned roles survive).
- To promote a user to admin: open **Firestore → users → {uid}** and set the `role` field to `"admin"` (plus `email`/`name` if missing), then log in again. No app rebuild needed.

Known accounts:

| Email | UID | Purpose |
|---|---|---|
| rodriguezdanielalollete@gmail.com | `swmwidQXg4P76yzpurDGgmB696e2` | test admin (set `role: "admin"` in the users doc) |

## 5. Verify the slice end-to-end

```bash
flutter analyze          # clean
flutter test             # all green
flutter build apk --debug
flutter run -d chrome    # opens the web admin app
```

Manual smoke test:

1. Load `/admin/login`, sign in with an admin account → lands on `/admin/dashboard` (redirected from `/admin/login`).
2. Non-staff accounts are bounced back to `/admin/login` for any `/admin/**` route (guard in `lib/core/router/app_router.dart` + `lib/web/layouts/admin_area.dart`).
3. Mobile (`flutter run` on a device/emulator): Splash → login/register → `/app`.

## 6. Not yet deployed / deferred

- **Cloud Functions** (`firebase/functions/`, TypeScript) — role-claims, scheduled article publish, appointment push. Require the **Blaze** (pay-as-you-go) plan; not deployed yet.
- **Storage rules** (`firebase/storage.rules`) — deploy when article image upload / patient documents go live.
- **FCM** push wiring — deferred with Storage.
- **Firebase SQL Connect (Postgres)** — researched as a future option but **not** chosen. Current database is Firestore (free tier). If decided later, the data layer already isolates sources (`lib/data/datasources/`, `lib/data/repositories/`), so swapping does not touch UI code.