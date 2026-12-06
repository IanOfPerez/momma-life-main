/**
 * Firestore + Auth seed script (MommaLife).
 *
 * Populates a Firebase project so the app renders real data under the
 * physical-nesting pregnancy model, plus the full supporting catalog/CMS, lab,
 * events, chat, notifications, settings, and audit collections:
 *
 *   users/{uid}                                      (RBAC role source)
 *   patients/{uid}                                   (person-level)
 *   patients/{uid}/pregnancies/{pregId}              (repeat-patient model)
 *   patients/{uid}/pregnancies/{pregId}/vitals|symptoms|journals|transactions
 *   patients/{uid}/appointments                       (patient-level, optional pregnancyId)
 *   staff, staff_invitations, services, packages
 *   article_categories, articles
 *   lab_reports (+ results), urinalysis_reports
 *   events (+ participants)
 *   conversations (+ messages)
 *   notification_log, settings, audit_log
 *
 * Requires `firebase/functions/scripts/serviceAccount.json` (Firebase Admin SDK
 * key — see docs/database-seeding.md). Privileged Admin client → bypasses rules.
 *
 * Idempotent: every write uses a DETERMINISTIC document id behind a
 * `set-iff-missing` guard, so re-runs are true no-ops. Auth users are matched
 * by email (never duplicated). New Auth users get DEMO_PASSWORD; existing
 * hashes are left alone (`npm run set-passwords`). PRESERVED_ADMIN_EMAIL is
 * never given a demo password.
 *
 * Usage (from firebase/functions):
 *   npm run seed                          # seed what's missing (no-op on re-run)
 *   npm run seed -- --force               # overwrite every managed doc
 *   npm run seed -- --purge               # delete managed seeded data (see PURGE)
 *   npm run seed -- --env prod --confirm-prod
 */
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import {
  getFirestore,
  SetOptions,
  Timestamp,
  type DocumentReference,
  type WriteResult,
} from 'firebase-admin/firestore';
import * as fs from 'fs';
import * as path from 'path';

const args = process.argv.slice(2);
const force = args.includes('--force');
const purge = args.includes('--purge');
const env = pick(args, '--env', 'app');

const PRESERVED_ADMIN_EMAIL = 'rodriguezdanielalollete@gmail.com';
/** Demo password for newly created seed Auth users (never applied to PRESERVED_ADMIN_EMAIL). */
const DEMO_PASSWORD = process.env.SEED_PASSWORD ?? 'MommaLife2026!';

const serviceAccountPath = path.resolve(__dirname, 'serviceAccount.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    '[seed] Missing serviceAccount.json. Download a service-account key from' +
      ' Firebase Console → Project settings → Service accounts and save it as' +
      ' firebase/functions/scripts/serviceAccount.json',
  );
  process.exit(1);
}

if (env === 'prod') {
  console.log('[seed] --env prod detected. This will write to the PRODUCTION project.');
  console.log('[seed] Re-run with --confirm-prod appended to acknowledge.');
  if (!args.includes('--confirm-prod')) process.exit(1);
}

initializeApp({ credential: cert(serviceAccountPath) });

const auth = getAuth();
const db = getFirestore();

// ---------------------------------------------------------------------------
// Demo data (mirrors the Flutter demo seeds in firestore_vitals_datasource.dart
// and firestore_appointments_datasource.dart).
// ---------------------------------------------------------------------------
const PATIENTS: Array<{ id: string; name: string; email: string; phone: string }> = [
  { id: '1', name: 'Maria Santos', email: 'patient1@test.mommalife.app', phone: '0917 555 0110' },
  { id: '2', name: 'Juan Dela Cruz', email: 'patient2@test.mommalife.app', phone: '0917 555 0111' },
  { id: '3', name: 'Ana Reyes', email: 'patient3@test.mommalife.app', phone: '0917 555 0112' },
  { id: '4', name: 'Jose Garcia', email: 'patient4@test.mommalife.app', phone: '0917 555 0113' },
  { id: '5', name: 'Rosa Mendoza', email: 'patient5@test.mommalife.app', phone: '0917 555 0114' },
  { id: '6', name: 'Pedro Cruz', email: 'patient6@test.mommalife.app', phone: '0917 555 0115' },
  { id: '7', name: 'Elena Torres', email: 'patient7@test.mommalife.app', phone: '0917 555 0116' },
  { id: '8', name: 'Miguel Santos', email: 'patient8@test.mommalife.app', phone: '0917 555 0117' },
  { id: '9', name: 'Sofia Reyes', email: 'patient9@test.mommalife.app', phone: '0917 555 0118' },
  { id: '10', name: 'David Lim', email: 'patient10@test.mommalife.app', phone: '0917 555 0119' },
  { id: '11', name: 'Isabella Cruz', email: 'patient11@test.mommalife.app', phone: '0917 555 0120' },
  { id: '12', name: 'Carlos Mendoza', email: 'patient12@test.mommalife.app', phone: '0917 555 0121' },
];

export const PATIENT_EMAILS = PATIENTS.map((p) => p.email);

// [daysAgo, bpSystolic, bpDiastolic, bloodSugar, bodyTemp, weightKg, mood]
const VITALS_SPECS: Record<string, number[]>[] = [
  { '1': [1, 142, 92, 205, 99.2, 58.0], '4': [4, 136, 88, 172, 98.6, 58.4], '9': [9, 120, 80, 110, 98.4, 58.6] },
  { '1': [1, 118, 78, 95, 98.4, 70.0], '6': [6, 122, 80, 102, 98.2, 70.3] },
  { '1': [1, 132, 86, 150, 99.0, 52.0], '7': [7, 128, 84, 138, 98.7, 52.2], '14': [14, 124, 82, 120, 98.4, 52.4] },
  { '1': [1, 148, 96, 240, 100.6, 74.0], '5': [5, 144, 94, 210, 99.8, 74.2] },
  { '1': [1, 116, 74, 90, 98.2, 55.0], '8': [8, 118, 76, 95, 98.3, 55.1] },
  { '1': [1, 126, 82, 118, 98.5, 68.0], '4': [4, 120, 78, 108, 98.2, 68.2] },
  { '1': [1, 138, 90, 168, 99.4, 50.0], '6': [6, 134, 86, 152, 98.9, 50.3], '11': [11, 128, 84, 130, 98.5, 50.5] },
  { '1': [1, 150, 98, 235, 101.0, 72.0], '3': [3, 146, 95, 220, 100.4, 72.1], '9': [9, 138, 90, 180, 99.2, 72.4] },
  { '1': [1, 121, 79, 100, 98.4, 60.0], '5': [5, 124, 81, 108, 98.6, 60.2] },
  { '1': [1, 130, 85, 140, 99.6, 80.0], '6': [6, 128, 84, 132, 99.0, 80.3] },
  { '1': [1, 118, 76, 92, 98.2, 65.0], '7': [7, 120, 78, 98, 98.4, 65.1], '13': [13, 122, 80, 105, 98.6, 65.2] },
  { '1': [1, 134, 88, 158, 99.2, 69.0], '5': [5, 130, 86, 145, 98.8, 69.3], '10': [10, 126, 82, 122, 98.5, 69.5] },
];

const MOODS = ['Anxious', 'Okay', 'Happy', 'Calm', 'Sad'];
const SYMPTOMS = [
  { symptom: 'Nausea', severity: 'mild', note: 'After breakfast', daysAgo: 2 },
  { symptom: 'Fatigue', severity: 'moderate', note: '', daysAgo: 5 },
];

const REPEAT_PATIENTS = ['1'];

const APPOINTMENT_SPECS: Array<Record<string, unknown>> = [
  { patient: '1', daysFromNow: 3, hour: 8, service: 'Prenatal Checkup', status: 'Inpatient' },
  { patient: '2', daysFromNow: 5, hour: 4, service: 'Ultrasound', status: 'Outpatient', mode: 'Online' },
  { patient: '3', daysFromNow: -2, hour: 10, service: 'Prenatal Checkup', status: 'Confirmed' },
  { patient: '4', daysFromNow: 1, hour: 6, service: 'Family Planning', status: 'Schedule', mode: 'Online' },
];

const STAFF = { name: 'Dionesia C. Telewik', title: 'Midwife', email: 'midwife@test.mommalife.app' };
const ADMIN = { name: 'Project Admin', email: 'admin@test.mommalife.app' };

// Catalog / CMS / events definition lists (deterministic ids).
const SERVICES = [
  { id: 'svc-1', name: 'PRE-NATAL SERVICES', price: 150, category: 'Prenatal', visibility: 'standalone', active: true },
  { id: 'svc-2', name: 'GENERAL CONSULTATION SERVICES', price: 250, category: 'Consultation', visibility: 'standalone', active: true },
  { id: 'svc-3', name: 'EAR PIERCING', price: 350, category: 'Other', visibility: 'standalone', active: true },
  { id: 'svc-4', name: 'PAP SMEAR', price: 1000, category: 'Prenatal', visibility: 'standalone', active: true },
  { id: 'svc-5', name: 'HEARING TEST', price: 423, category: 'Other', visibility: 'both', active: true },
  { id: 'svc-6', name: 'NEWBORN SCREENING', price: 1850, category: 'Newborn', visibility: 'both', active: true },
  { id: 'svc-7', name: 'REFERRAL OF PATIENTS TO HOSPITAL USING CLINIC SERVICES VEHICLE', price: 1600, category: 'Other', visibility: 'standalone', active: true },
  { id: 'svc-8', name: 'IUD REMOVAL', price: 800, category: 'Family Planning', visibility: 'both', active: true },
  { id: 'svc-9', name: 'IUD INSERTION', price: 1500, category: 'Family Planning', visibility: 'both', active: true },
  { id: 'svc-10', name: 'CORD DRESSING (NON PHIC)', price: 350, category: 'Delivery', visibility: 'standalone', active: true },
  { id: 'svc-11', name: 'INTERNAL EXAMINATION (IE)', price: 300, category: 'Prenatal', visibility: 'standalone', active: true },
  { id: 'svc-12', name: 'IMPLANT INSERTION', price: 3500, category: 'Family Planning', visibility: 'both', active: true },
  { id: 'svc-13', name: 'CONSULTATION FEE OF DOCTOR', price: 600, category: 'Consultation', visibility: 'standalone', active: true },
  { id: 'svc-14', name: 'NORMAL DELIVER FOR NON PHILHEALTH WITH NEWBORN SCREENING & HEARING TEST', price: 14200, category: 'Delivery', visibility: 'package-only', active: true },
  { id: 'svc-15', name: 'NORMAL DELIVERIES WITH PHILHEALTH EXCESS', price: 1500, category: 'Delivery', visibility: 'package-only', active: true },
  { id: 'svc-16', name: 'HCI', price: 3900, category: 'Delivery', visibility: 'package-only', active: true },
  { id: 'svc-17', name: 'PROF. FEE', price: 2600, category: 'Delivery', visibility: 'package-only', active: true },
  { id: 'svc-18', name: 'NORMAL SPONTANEOUS DELIVERY', price: 6500, category: 'Delivery', visibility: 'package-only', active: true },
  { id: 'svc-19', name: 'NEWBORN CARE ESSENTIALS', price: 500, category: 'Newborn', visibility: 'both', active: true },
  { id: 'svc-20', name: 'BIRTH CERTIFICATE REGISTRATION (COLB)', price: 550, category: 'Other', visibility: 'package-only', active: true },
  { id: 'svc-21', name: 'IMPLANT REMOVAL', price: 1000, category: 'Family Planning', visibility: 'both', active: true },
  { id: 'svc-22', name: 'DMPA INJECTABLE', price: 300, category: 'Family Planning', visibility: 'both', active: true },
  { id: 'svc-23', name: 'NORIFAM INJECTABLE', price: 500, category: 'Family Planning', visibility: 'both', active: true },
];
const PACKAGES = [
  { id: 'pkg-1', name: 'PHILHEALTH PACKAGE', price: 3900, serviceIds: ['svc-16', 'svc-1', 'svc-13', 'svc-17'], active: true },
  { id: 'pkg-2', name: 'MATERNAL CARE PACKAGE (MCP)', price: 6500, serviceIds: ['svc-18', 'svc-6', 'svc-5', 'svc-20'], active: true },
  { id: 'pkg-3', name: 'NEWBORN CARE ESSENTIALS (NCP)', price: 2950, serviceIds: ['svc-19', 'svc-6', 'svc-5', 'svc-13'], active: true },
  { id: 'pkg-4', name: 'FAMILY PLANNING SERVICES', price: 3800, serviceIds: ['svc-9', 'svc-8', 'svc-12', 'svc-21', 'svc-22', 'svc-23'], active: true },
];
const CATEGORIES = [
  { id: 'cat-1', name: 'Prenatal Care', icon: 'pregnant_woman' },
  { id: 'cat-2', name: 'Postnatal Care', icon: 'child_care' },
  { id: 'cat-3', name: 'Nutrition', icon: 'restaurant' },
  { id: 'cat-4', name: 'Labor & Delivery', icon: 'local_hospital' },
  { id: 'cat-5', name: 'Newborn Care', icon: 'child_friendly' },
  { id: 'cat-6', name: 'Parenting', icon: 'family_restroom' },
];
const ARTICLES: Array<{ id: string; categoryId: string; title: string; excerpt: string; content: string; status: string }> = [
  { id: 'art-1', categoryId: 'cat-1', title: 'First Trimester Essentials', excerpt: 'What to expect in weeks 1–12.', content: 'Stay hydrated, take prenatal vitamins, and rest well during the first trimester.\n\nSchedule your first prenatal visit early.', status: 'published' },
  { id: 'art-2', categoryId: 'cat-1', title: 'Understanding Your Due Date', excerpt: 'How a due date is calculated.', content: 'Your EDD is estimated from your last menstrual period.\n\nUltrasounds can refine the estimate.', status: 'published' },
  { id: 'art-3', categoryId: 'cat-2', title: 'Recovering After Delivery', excerpt: 'Self-care in the fourth trimester.', content: 'Focus on rest, nutrition, and emotional well-being after birth.\n\nAttend your postpartum checkup.', status: 'published' },
  { id: 'art-4', categoryId: 'cat-3', title: 'Eating Well for Two', excerpt: 'Nutritional needs during pregnancy.', content: 'Prioritize folate, iron, calcium, and protein.\n\nLimit caffeine and avoid raw foods.', status: 'published' },
  { id: 'art-5', categoryId: 'cat-5', title: 'Newborn Sleep Basics', excerpt: 'Safe sleep for your baby.', content: 'Place your baby on their back, on a firm surface.\n\nShare the room, not the bed.', status: 'published' },
];

// ---------------------------------------------------------------------------
// Risk rule (mirrors RiskAssessmentService in lib/core/services).
// ---------------------------------------------------------------------------
function assess(
  sys: number,
  dia: number,
  bs: number,
  temp: number,
): { riskLevel: string; labels: Record<string, string>; recommendedAction: string; confidence: number } {
  const labels: Record<string, string> = {};
  let score = 0;
  if (sys >= 140 || dia >= 90) { labels.bloodPressure = 'High'; score = 2; }
  else if (sys >= 130 || dia >= 85) { labels.bloodPressure = 'Elevated'; score = Math.max(score, 1); }
  else labels.bloodPressure = 'Normal';

  if (bs >= 180) { labels.bloodSugar = 'High'; score = Math.max(score, 2); }
  else if (bs >= 126) { labels.bloodSugar = 'Elevated'; score = Math.max(score, 1); }
  else labels.bloodSugar = 'Normal';

  if (temp >= 100.4) { labels.temperature = 'Febrile'; score = Math.max(score, 2); }
  else if (temp >= 99.5) { labels.temperature = 'Elevated'; score = Math.max(score, 1); }
  else labels.temperature = 'Normal';

  const riskLevel = ['low', 'medium', 'high'][score];
  const action =
    riskLevel === 'high'
      ? 'Seek medical attention promptly. Share this log with your care team.'
      : riskLevel === 'medium'
        ? 'Monitor closely and re-check your vitals soon.'
        : 'All indicators look healthy. Keep logging regularly!';
  const confidence = riskLevel === 'high' ? 0.92 : riskLevel === 'medium' ? 0.78 : 0.85;
  return { riskLevel, labels, recommendedAction: action, confidence };
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
function pick(list: string[], flag: string, fallback: string): string {
  const i = list.indexOf(flag);
  return i >= 0 && list[i + 1] ? list[i + 1] : fallback;
}

function daysAgo(n: number, hour = 2): Timestamp {
  const d = new Date(Date.now() - n * 86400000);
  d.setHours(hour, 0, 0, 0);
  return Timestamp.fromDate(d);
}

function daysFromNow(n: number, hour = 8): Timestamp {
  const d = new Date(Date.now() + n * 86400000);
  d.setHours(hour, 0, 0, 0);
  return Timestamp.fromDate(d);
}

/** Idempotent write: only writes if the doc is missing, unless --force. */
async function setIfMissing(
  ref: DocumentReference,
  data: Record<string, unknown>,
): Promise<WriteResult | void> {
  if (!force) {
    const snap = await ref.get();
    if (snap.exists) return;
  }
  return ref.set(data);
}

/** Idempotent sub-collection write under a parent: guarded by a child doc read. */
async function writeIfMissing(
  parent: DocumentReference,
  sub: string,
  id: string,
  data: Record<string, unknown>,
): Promise<WriteResult | void> {
  return setIfMissing(parent.collection(sub).doc(id), data);
}

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------
function isPreservedAdmin(email: string): boolean {
  return email.toLowerCase() === PRESERVED_ADMIN_EMAIL.toLowerCase();
}

async function ensureAuthUser(email: string, displayName: string): Promise<string> {
  if (isPreservedAdmin(email)) {
    const byEmail = await auth.getUserByEmail(email);
    return byEmail.uid;
  }
  try {
    const byEmail = await auth.getUserByEmail(email);
    return byEmail.uid;
  } catch {
    const rec = await auth.createUser({
      email,
      displayName,
      password: DEMO_PASSWORD,
      emailVerified: true,
    });
    console.log(`[auth] created ${email} → ${rec.uid} (demo password set)`);
    return rec.uid;
  }
}

// ---------------------------------------------------------------------------
// Purge — deletes ONLY the deterministic seeded docs + seeded Auth users.
// The real admin (PRESERVED_ADMIN_EMAIL / existing admin uid) is left intact.
// ---------------------------------------------------------------------------
const SEEDED_USER_EMAILS = new Set([...PATIENT_EMAILS, STAFF.email, ADMIN.email]);

async function purgeSeeded(): Promise<void> {
  console.log('[purge] Deleting managed seeded data (preserving admin)...');

  // 1. Auth users named in the seed (skip preserved admin).
  for (const email of SEEDED_USER_EMAILS) {
    try {
      const u = await auth.getUserByEmail(email);
      if (email === PRESERVED_ADMIN_EMAIL) {
        console.log(`[purge] skipping preserved admin ${email}`);
        continue;
      }
      await auth.deleteUser(u.uid);
      console.log(`[purge] deleted auth user ${email}`);
    } catch {
      /* not found — ignore */
    }
  }

  // 2. Firestore patient subcollections + patient docs (scoped to seeded uids).
  // Re-resolve uids freshly (they may have been deleted above).
  const uidOf: Record<string, string> = {};
  for (const p of PATIENTS) {
    try {
      const u = await auth.getUserByEmail(p.email);
      uidOf[p.id] = u.uid;
    } catch {
      /* auth user gone; skip patient-level purge */
    }
  }

  async function purgeSub(parent: DocumentReference, sub: string): Promise<void> {
    const snaps = await parent.collection(sub).limit(500).get();
    await Promise.all(snaps.docs.map((d) => d.ref.delete()));
  }

  for (const p of PATIENTS) {
    const uid = uidOf[p.id];
    if (!uid) continue;
    const patientRef = db.collection('patients').doc(uid);
    await purgeSub(patientRef, 'pregnancies');
    await purgeSub(patientRef, 'lab_reports');
    await purgeSub(patientRef, 'appointments');
    await patientRef.delete().catch(() => undefined);
  }

  // 3. Top-level seeded collections (deterministic ids only).
  const topLevelIds: Array<[string, string[]]> = [
    ['services', SERVICES.map((s) => s.id)],
    ['packages', PACKAGES.map((s) => s.id)],
    ['article_categories', CATEGORIES.map((s) => s.id)],
    ['articles', ARTICLES.map((s) => s.id)],
    ['events', ['event-1', 'event-2', 'event-3']],
    ['conversations', ['conv-patient-midwife-1', 'conv-patient-midwife-2']],
    ['lab_reports', ['LR-1', 'LR-2']],
    ['urinalysis_reports', ['URI-1']],
    ['audit_log', ['audit-1']],
  ];
  for (const [coll, ids] of topLevelIds) {
    await Promise.all(ids.map((id) => db.collection(coll).doc(id).delete().catch(() => undefined)));
    console.log(`[purge] cleared ${coll}`);
  }

  // 4. staff doc + staff invitations.
  await db.collection('staff').doc('staff-midwife').delete().catch(() => undefined);
  await db.collection('staff_invitations').doc('inv-1').delete().catch(() => undefined);

  // 5. notification_log + settings scoped to seeded uids.
  for (const p of PATIENTS) {
    const uid = uidOf[p.id];
    if (!uid) continue;
    await db.collection('settings').doc(uid).delete().catch(() => undefined);
    const notif = await db.collection('notification_log').where('userId', '==', uid).limit(100).get();
    await Promise.all(notif.docs.map((d) => d.ref.delete()));
  }

  console.log('[purge] done.');
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------
async function main() {
  console.log(`[seed] target env = ${env}${force ? ' (FORCE overwrite)' : ''}`);

  if (purge) {
    await purgeSeeded();
  }

  // 1. Staff + admin (Auth + users docs).
  const staffUid = await ensureAuthUser(STAFF.email, STAFF.name);
  const adminUid = await ensureAuthUser(ADMIN.email, ADMIN.name);
  await setIfMissing(db.collection('users').doc(staffUid), {
    email: STAFF.email, name: STAFF.name, role: 'staff', createdAt: Timestamp.now(),
  });
  // Always enforce the demo admin's role/name. Older seeds could leave this
  // document as `staff` / "Staff Name" because setIfMissing never overwrote an
  // existing doc; that hid the Admin Dashboard and admin-only pages.
  await db.collection('users').doc(adminUid).set(
    {
      email: ADMIN.email,
      name: ADMIN.name,
      role: 'admin',
      createdAt: Timestamp.now(),
    },
    SetOptions.merge(),
  );
  await setIfMissing(db.collection('staff').doc('staff-midwife'), {
    userId: staffUid, name: STAFF.name, role: 'Midwife', email: STAFF.email, specialty: 'Maternal Health', services: [], active: true,
  });
  await setIfMissing(db.collection('staff_invitations').doc('inv-1'), {
    email: 'nurse@test.mommalife.app', role: 'Nurse', token: 'inv-token-1', status: 'pending', invitedBy: 'staff-midwife', createdAt: Timestamp.now(), expiresAt: daysFromNow(14),
  });

  // Ensure the PRESERVED real admin has a users/{uid} role doc (never clobber).
  try {
    const realAdmin = await auth.getUserByEmail(PRESERVED_ADMIN_EMAIL);
    const ref = db.collection('users').doc(realAdmin.uid);
    if (!(await ref.get()).exists) {
      await ref.set({ email: realAdmin.email, name: realAdmin.displayName ?? 'Admin', role: 'admin', createdAt: Timestamp.now() });
      console.log(`[seed] ensured role doc for preserved admin ${realAdmin.uid}`);
    }
  } catch {
    console.log('[seed] preserved admin account not found — skipping role doc.');
  }

  // 2. Patients: Auth + patients/{uid}/pregnancies/{preg} + scoped records.
  const seededUids: Record<string, string> = {};
  for (const p of PATIENTS) {
    const uid = await ensureAuthUser(p.email, p.name);
    seededUids[p.id] = uid;
    await setIfMissing(db.collection('users').doc(uid), {
      email: p.email, name: p.name, role: 'patient', createdAt: Timestamp.now(),
    });
  }

  const currentPregnancyIds: Record<string, string> = {};

  for (const p of PATIENTS) {
    const uid = seededUids[p.id];
    const idx = Number(p.id) - 1;
    const specs = VITALS_SPECS[idx] ?? {};
    const moodKey = MOODS[idx % MOODS.length];
    const isRepeat = REPEAT_PATIENTS.includes(p.id);

    const pregId = `preg-${p.id}-1`;
    const edd = daysFromNow(120);
    const startDate = daysAgo(90);

    const rows = Object.values(specs).map((r) => r as number[]);
    rows.sort((a, b) => b[0] - a[0]);
    const latest = rows[0];
    const latestRiskLevel = latest
      ? assess(latest[1], latest[2], latest[3], latest[4]).riskLevel
      : 'low';
    currentPregnancyIds[p.id] = pregId;

    const pregRef = db.collection('patients').doc(uid).collection('pregnancies');
    await setIfMissing(pregRef.doc(pregId), {
      patientId: uid, number: 1, startDate, edd, dueDate: edd, trimester: '3',
      assignedMidwifeId: 'staff-midwife', riskLevel: latestRiskLevel, isCurrent: true, status: 'active',
      createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
    });

    if (isRepeat) {
      const prevPregId = `preg-${p.id}-2`;
      const prevEdd = daysAgo(400);
      await setIfMissing(pregRef.doc(prevPregId), {
        patientId: uid, number: 2, startDate: daysAgo(500), edd: prevEdd, dueDate: prevEdd,
        dateOfBirth: daysAgo(310), deliveryMode: 'vaginal', assignedMidwifeId: 'staff-midwife',
        riskLevel: 'low', isCurrent: false, status: 'delivered',
        createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
      });
    }

    for (const [, raw] of Object.entries(specs)) {
      const [n, sys, dia, bs, temp, weight] = raw as number[];
      const pred = assess(sys, dia, bs, temp);
      await writeIfMissing(pregRef.doc(pregId), 'vitals', `vital-${p.id}-${n}`, {
        patientId: uid, pregnancyId: pregId, bpSystolic: sys, bpDiastolic: dia, bloodSugar: bs,
        bodyTemp: temp, weightKg: weight, mood: moodKey, notes: '', loggedAt: daysAgo(Number(n)),
        loggedFrom: 'mobile', riskLevel: pred.riskLevel, prediction: pred,
      });
    }

    SYMPTOMS.forEach(async (s, i) => {
      await writeIfMissing(pregRef.doc(pregId), 'symptoms', `sym-${p.id}-${i + 1}`, {
        patientId: uid, pregnancyId: pregId, symptom: s.symptom, severity: s.severity, note: s.note,
        loggedAt: daysAgo(s.daysAgo),
      });
    });

    await writeIfMissing(pregRef.doc(pregId), 'journals', `journal-${p.id}-1`, {
      patientId: uid, pregnancyId: pregId, date: daysAgo(1), mood: moodKey, term: 'Trimester 3: 30w',
      note: `Check-in from ${p.name}.`,
    });

    console.log(`[seed] patients/${uid} → ${Object.keys(specs).length} vitals, pregnancies seeded`);
  }

  // 3. Patient-level docs (need pregnancy ids — back-fill pointers).
  for (const p of PATIENTS) {
    const uid = seededUids[p.id];
    const pregId = currentPregnancyIds[p.id];
    await setIfMissing(db.collection('patients').doc(uid), {
      userId: uid, name: p.name, email: p.email, phone: p.phone, gender: 'female', bloodType: 'O+',
      currentPregnancyId: pregId, currentEdd: daysFromNow(120), currentTrimester: '3',
      status: 'active', lastVisited: daysAgo(2), createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
    });
  }

  // 4. Appointments (patient-level, pregnancyId is an optional field).
  for (const spec of APPOINTMENT_SPECS) {
    const patient = spec.patient as string;
    const uid = seededUids[patient];
    const pregId = currentPregnancyIds[patient];
    if (!uid) continue;
    const hour = (spec.hour as number) ?? 8;
    await setIfMissing(db.collection('patients').doc(uid).collection('appointments').doc(`appt-${patient}`), {
      patientId: uid, pregnancyId: pregId, startAt: daysFromNow(spec.daysFromNow as number, hour),
      service: spec.service, mode: (spec.mode as string) ?? 'In-Person',
      status: spec.status, walkIn: false, createdBy: staffUid,
      createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
    });
  }

  // 5. Transactions.
  for (const p of PATIENTS) {
    const uid = seededUids[p.id];
    const pregId = currentPregnancyIds[p.id];
    const idx = Number(p.id) - 1;
    await writeIfMissing(db.collection('patients').doc(uid).collection('pregnancies').doc(pregId), 'transactions', `txn-${p.id}`, {
      patientId: uid, pregnancyId: pregId, description: 'Prenatal Checkup', amount: 500 + idx * 150,
      method: 'Cash', status: 'Paid', datetime: daysAgo(idx % 5 === 0 ? 1 : 2),
    });
  }

  // 6. Catalog & CMS.
  for (const s of SERVICES) {
    await setIfMissing(db.collection('services').doc(s.id), {
      name: s.name, description: `${s.name} service`, price: s.price, category: s.category, visibility: s.visibility ?? 'standalone', active: s.active,
    });
  }
  for (const pkg of PACKAGES) {
    await setIfMissing(db.collection('packages').doc(pkg.id), {
      name: pkg.name, description: `${pkg.name} bundle`, price: pkg.price, serviceIds: pkg.serviceIds, active: pkg.active,
    });
  }
  for (const c of CATEGORIES) {
    await setIfMissing(db.collection('article_categories').doc(c.id), { name: c.name, icon: c.icon });
  }
  for (const a of ARTICLES) {
    await setIfMissing(db.collection('articles').doc(a.id), {
      title: a.title,
      slug: a.id,
      excerpt: a.excerpt,
      content: a.content,
      categoryId: a.categoryId,
      status: a.status,
      visibility: 'public',
      authorId: staffUid,
      coverImage: null,
      heroImage: null,
      isFeatured: a.id === 'art-1',
      isPinned: false,
      publishedAt: daysAgo(3),
      createdAt: daysAgo(4),
      updatedAt: daysAgo(3),
    });
  }

  // 7. Lab reports + urinalysis (worked LR-1 ↔ URI-1 linkage).
  const labPatient1 = seededUids['1'];
  const labPreg1 = currentPregnancyIds['1'];
  await setIfMissing(db.collection('lab_reports').doc('LR-1'), {
    userId: labPatient1, patientId: labPatient1, pregnancyId: labPreg1,
    appointmentId: 'appt-1',
    reportNumber: 'LR-0001', date: daysAgo(1), status: 'completed', orderedBy: 'staff-midwife',
    reviewedBy: 'staff-midwife', notes: 'Routine prenatal labs.', resultIds: ['URI-1'], type: 'urinalysis',
    createdAt: daysAgo(1), updatedAt: daysAgo(1),
  });
  await setIfMissing(db.collection('lab_reports').doc('LR-2'), {
    userId: labPatient1, patientId: labPatient1, pregnancyId: labPreg1,
    reportNumber: 'LR-0002', date: daysAgo(6), status: 'completed', orderedBy: 'staff-midwife',
    notes: 'Complete blood count.', resultIds: [], type: 'bloodCount', createdAt: daysAgo(6), updatedAt: daysAgo(6),
  });
  await setIfMissing(db.collection('lab_reports').doc('LR-1').collection('results').doc('res-1'), {
    labReportId: 'LR-1', userId: labPatient1, patientId: labPatient1, type: 'urinalysis', testName: 'Urinalysis',
    parameters: [
      { name: 'Protein', value: 'Negative', unit: '', referenceRange: 'Negative', isAbnormal: false },
      { name: 'Glucose', value: 'Negative', unit: '', referenceRange: 'Negative', isAbnormal: false },
      { name: 'pH', value: 6.0, unit: '', referenceRange: '5.0–7.0', isAbnormal: false },
    ],
    resultSummary: 'Within normal limits', isNormal: true, status: 'completed', performedBy: 'staff-midwife', performedAt: daysAgo(1), notes: '',
  });
  await setIfMissing(db.collection('urinalysis_reports').doc('URI-1'), {
    userId: labPatient1, labId: 'LR-1', patientId: labPatient1, createdAt: daysAgo(1),
    color: 'Yellow', appearance: 'Clear', ph: 6.0, specificGravity: 1.015, protein: 'Negative', glucose: 'Negative',
    ketones: 'Negative', bilirubin: 'Negative', blood: 'Negative', leukocytes: 'Negative', nitrite: 'Negative',
    isNormal: true, summary: 'Within normal limits', performedBy: 'staff-midwife', performedAt: daysAgo(1),
  });

  // 8. Events + participants.
  const events = [
    {
      id: 'event-1', title: 'Healthy Spacing & Consulting', type: 'Seminar', startDate: daysFromNow(7, 19),
      startTime: '7:00 PM', endTime: '9:00 PM', location: 'Clinic Hall', mode: 'In-Person', capacity: 30,
      registeredCount: 1, status: 'published', isRegistrationOpen: true, createdBy: 'staff-midwife',
    },
    {
      id: 'event-2', title: 'Breastfeeding Basics', type: 'Workshop', startDate: daysFromNow(14, 10),
      startTime: '10:00 AM', endTime: '12:00 PM', location: 'Online', mode: 'Online', capacity: 50,
      registeredCount: 1, status: 'published', isRegistrationOpen: true, createdBy: 'staff-midwife',
    },
    {
      id: 'event-3', title: 'Newborn Care Workshop', type: 'Workshop', startDate: daysFromNow(21, 13),
      startTime: '1:00 PM', endTime: '3:00 PM', location: 'Clinic Hall', mode: 'In-Person', capacity: 20,
      registeredCount: 0, status: 'published', isRegistrationOpen: true, createdBy: 'staff-midwife',
    },
  ];
  for (const ev of events) {
    await setIfMissing(db.collection('events').doc(ev.id), {
      ...ev, coverImageUrl: null, registrationDeadline: null, createdAt: daysAgo(2), updatedAt: daysAgo(2),
    });
  }
  const participantUid = seededUids['1'];
  await setIfMissing(db.collection('events').doc('event-1').collection('participants').doc(`part-${participantUid}`), {
    patientId: participantUid, userId: participantUid, name: PATIENTS[0].name, email: PATIENTS[0].email,
    status: 'registered', registeredAt: daysAgo(1), attendedAt: null, notes: '',
  });
  await setIfMissing(db.collection('events').doc('event-2').collection('participants').doc(`part-${seededUids['2']}`), {
    patientId: seededUids['2'], userId: seededUids['2'], name: PATIENTS[1].name, email: PATIENTS[1].email,
    status: 'registered', registeredAt: daysAgo(1), attendedAt: null, notes: '',
  });

  // 9. Chat (patient ↔ midwife).
  const convs = [
    { id: 'conv-patient-midwife-1', patient: '1' },
    { id: 'conv-patient-midwife-2', patient: '2' },
  ];
  for (const c of convs) {
    const pUid = seededUids[c.patient];
    const pSpec = PATIENTS.find((x) => x.id === c.patient)!;
    const initials = pSpec.name
      .split(' ')
      .map((n) => n[0])
      .join('')
      .slice(0, 2)
      .toUpperCase();
    await setIfMissing(db.collection('conversations').doc(c.id), {
      participantIds: [pUid, staffUid], patientId: pUid, staffId: 'staff-midwife',
      peer: { id: staffUid, name: STAFF.name, initials: 'DT', type: 'midwife', online: true },
      patient: { id: pUid, name: pSpec.name, initials, type: 'patient', online: false },
      unread: { [pUid]: 0, [staffUid]: 0 }, lastMessage: 'Hello! How are you feeling today?', lastMessageAt: daysAgo(1),
      createdAt: daysAgo(2),
    });
    await writeIfMissing(db.collection('conversations').doc(c.id), 'messages', 'msg-1', {
      senderId: staffUid, text: 'Hello! How are you feeling today?', sentAt: daysAgo(1),
    });
    await writeIfMissing(db.collection('conversations').doc(c.id), 'messages', 'msg-2', {
      senderId: pUid, text: 'I feel great, thank you!', sentAt: daysAgo(1, 3),
    });
  }

  // 10. Notifications, settings, audit.
  for (const p of PATIENTS) {
    const uid = seededUids[p.id];
    await setIfMissing(db.collection('settings').doc(uid), {
      notificationsEnabled: true, emailNotifications: true, language: 'en', privacyProfilePublic: true, updatedAt: Timestamp.now(),
    });
  }
  await setIfMissing(db.collection('notification_log').doc('notif-1'), {
    userId: seededUids['1'], title: 'Appointment confirmed', body: 'Your prenatal checkup is confirmed.', type: 'appointment', read: false, createdAt: daysAgo(1),
  });
  await setIfMissing(db.collection('notification_log').doc('notif-2'), {
    userId: seededUids['2'], title: 'New seminar', body: 'Breastfeeding Basics is now open for registration.', type: 'event', read: false, createdAt: daysAgo(1),
  });
  await setIfMissing(db.collection('audit_log').doc('audit-1'), {
    action: 'create', actorId: staffUid, collection: 'users', targetId: seededUids['1'], timestamp: Timestamp.now(),
  });

  console.log('\n[seed] done.');
  console.log('[seed] Auth users: 1 admin + 1 staff + 12 patients.');
  console.log('[seed] Firestore seeded: users, staff, staff_invitations, patients, pregnancies, vitals, symptoms, journals, appointments, transactions, services, packages, article_categories, articles, lab_reports(+results), urinalysis_reports, events(+participants), conversations(+messages), notification_log, settings, audit_log.');
  process.exit(0);
}

main().catch((err) => {
  console.error('[seed] FAILED:', err);
  process.exit(1);
});