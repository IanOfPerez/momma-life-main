import * as crypto from 'crypto';
import * as cors from 'cors';
import * as nodemailer from 'nodemailer';
import * as functions from 'firebase-functions/v1';
import { auth as adminAuth, firestore } from '../admin';

/**
 * Admin utility: creates a login account for an invited staff member, writes
 * their `users/<uid>` role doc, and emails the generated temporary password.
 *
 * Deployed as a 1st-gen HTTPS function so it runs on the free Spark plan.
 *
 * The account cannot be created safely from the web client —
 * `createUserWithEmailAndPassword` would sign the current browser out of the
 * admin's session — so it is created here with the Admin SDK.
 *
 * Only a signed-in admin may call this: the `Authorization: Bearer <idToken>`
 * header is verified, then the caller's `users/<uid>` doc must have
 * `role == 'admin'`.
 *
 * POST body: { name, email, role, password?, specialty?, phone? }
 *   role: display role from the staff sheet (e.g. "Admin", "Doctor", "Nurse").
 *         Only the display "Admin" maps to the `admin` claim; every other role
 *         maps to `staff`. The Firebase Auth email/password account lets the
 *         invited person log into exactly one tier of the admin system.
 *
 * Response: { ok, uid, email, password, emailSent }
 *   emailSent is false when no SMTP server is configured; the web client then
 *   shows the credentials so an admin can forward them.
 *
 * Email is delivered through SMTP, configured via `firebase functions:config`
 * (or process.env for the emulator):
 *   smtp.host, smtp.port (587), smtp.secure (false), smtp.user, smtp.pass,
 *   mail.from, admin.base_url (link included in the invite email).
 */
export const inviteStaff = functions.https.onRequest((req, res) => {
  cors({ origin: true })(req, res, async () => {
    try {
      await handleInvite(req, res);
    } catch (err) {
      console.error('[inviteStaff] failed', err);
      res
        .status(400)
        .json({ error: err instanceof Error ? err.message : 'Unknown error' });
    }
  });
});

async function handleInvite(
  req: functions.https.Request,
  res: functions.Response,
): Promise<void> {
  if (req.method !== 'POST') {
    res.status(405).json({ error: 'Method not allowed' });
    return;
  }

  const inviterUid = await requireAdminInviter(req);
  if (!inviterUid) {
    res.status(403).json({
      error: 'Unauthorized. Sign in as an admin to invite staff.',
    });
    return;
  }

  const name = (req.body?.name as string | undefined)?.trim();
  const email = (req.body?.email as string | undefined)?.trim().toLowerCase();
  const role = (req.body?.role as string | undefined)?.trim();
  const requestedPassword = req.body?.password as string | undefined;
  const specialty = (req.body?.specialty as string | undefined)?.trim();
  const phone = (req.body?.phone as string | undefined)?.trim();

  if (!name || !email || !role) {
    res.status(400).json({ error: 'name, email and role are required' });
    return;
  }
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    res.status(400).json({ error: 'email is not a valid address' });
    return;
  }

  const claimsRole = role.toLowerCase() === 'admin' ? 'admin' : 'staff';
  const password =
    requestedPassword && requestedPassword.length >= 6
      ? requestedPassword
      : generatePassword();

  const userRecord = await adminAuth.createUser({
    email,
    password,
    displayName: name,
  });
  await adminAuth.setCustomUserClaims(userRecord.uid, {
    role: claimsRole,
    isStaff: true,
  });
  await firestore.collection('users').doc(userRecord.uid).set({
    name,
    email,
    role: claimsRole,
    isStaff: true,
    specialty,
    phone,
    invitedBy: inviterUid,
    createdAt: Date.now(),
  });

  let emailSent = false;
  try {
    emailSent = await sendInviteEmail({
      name,
      email,
      password,
      role,
    });
  } catch (err) {
    console.error('[inviteStaff] email send failed', err);
    emailSent = false;
  }

  res.json({ ok: true, uid: userRecord.uid, email, password, emailSent });
}

/**
 * Verifies the caller is a signed-in admin. Returns the caller's uid, or null
 * when the token is missing/invalid or the user's role is not `admin`.
 */
async function requireAdminInviter(
  req: functions.https.Request,
): Promise<string | null> {
  const header = req.headers.authorization;
  const token =
    header && header.startsWith('Bearer ') ? header.slice('Bearer '.length) : null;
  if (!token) return null;

  try {
    const decoded = await adminAuth.verifyIdToken(token);
    const doc = await firestore.collection('users').doc(decoded.uid).get();
    const role = doc.data()?.role as string | undefined;
    return role === 'admin' ? decoded.uid : null;
  } catch {
    return null;
  }
}

/**
 * Generates a strong temporary password with at least one uppercase, lowercase,
 * digit and symbol (Firebase requires a minimum of 6 characters).
 */
function generatePassword(length = 14): string {
  const upper = 'ABCDEFGHJKMNPQRSTUVWXYZ';
  const lower = 'abcdefghijkmnopqrstuvwxyz';
  const digits = '23456789';
  const symbols = '!@#$%&*';
  const pools = [upper, lower, digits, symbols];
  const chars = pools.map((pool) => pool[crypto.randomInt(pool.length)]);
  const all = upper + lower + digits + symbols;
  while (chars.length < length) {
    chars.push(all[crypto.randomInt(all.length)]);
  }
  for (let i = chars.length - 1; i > 0; i--) {
    const j = crypto.randomInt(i + 1);
    [chars[i], chars[j]] = [chars[j], chars[i]];
  }
  return chars.join('');
}

/**
 * Resolves a 1st-gen runtime setting. Prefers `firebase functions:config:set`
 * (nested keys), then falls back to an environment variable for local work.
 */
function readConfig(key: string, envVar: string): string {
  let node: unknown = functions.config() as unknown;
  for (const part of key.split('.')) {
    if (node === null || typeof node !== 'object') return '';
    node = (node as Record<string, unknown>)[part];
  }
  return typeof node === 'string'
    ? node
    : process.env[envVar] ?? '';
}

/**
 * Sends the invite email with the login credentials. Returns false (instead of
 * throwing) when no SMTP server is configured, so the account is still created.
 */
async function sendInviteEmail(opts: {
  name: string;
  email: string;
  password: string;
  role: string;
}): Promise<boolean> {
  const host = readConfig('smtp.host', 'SMTP_HOST');
  if (!host) return false;

  const port = Number(readConfig('smtp.port', 'SMTP_PORT') || '587');
  const secure = readConfig('smtp.secure', 'SMTP_SECURE') === 'true';
  const user = readConfig('smtp.user', 'SMTP_USER');
  const pass = readConfig('smtp.pass', 'SMTP_PASS');
  const from =
    readConfig('mail.from', 'MAIL_FROM') || 'MommaLife Clinic <no-reply@mommolife.app>';
  const adminUrl = readConfig('admin.base_url', 'ADMIN_BASE_URL');

  const transporter = nodemailer.createTransport({
    host,
    port,
    secure,
    auth: user ? { user, pass } : undefined,
  });

  const subject = 'Your MommaLife Clinic staff account';
  const signInLine = adminUrl ? `Sign in at ${adminUrl}` : '';
  const text = [
    `Hi ${opts.name},`,
    '',
    `You have been invited to join MommaLife Clinic as ${opts.role}.`,
    '',
    'Here are your login credentials:',
    `  Email:    ${opts.email}`,
    `  Password: ${opts.password}`,
    signInLine,
    '',
    'For your security, change your password after your first sign in.',
    '',
    '— MommaLife Clinic',
  ]
    .filter((line) => line.length > 0)
    .join('\n');

  const html = `
    <p>Hi ${escapeHtml(opts.name)},</p>
    <p>You have been invited to join <strong>MommaLife Clinic</strong> as
    ${escapeHtml(opts.role)}.</p>
    <p>Here are your login credentials:</p>
    <ul>
      <li><strong>Email:</strong> ${escapeHtml(opts.email)}</li>
      <li><strong>Password:</strong> ${escapeHtml(opts.password)}</li>
    </ul>
    ${adminUrl ? `<p>Sign in at <a href="${escapeHtml(adminUrl)}">${escapeHtml(adminUrl)}</a></p>` : ''}
    <p>For your security, change your password after your first sign in.</p>
    <p>— MommaLife Clinic</p>
  `.replace(/\n\s+/g, '\n').trim();

  await transporter.sendMail({ from, to: opts.email, subject, text, html });
  return true;
}

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}