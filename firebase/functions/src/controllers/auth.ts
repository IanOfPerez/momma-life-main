import { beforeUserCreated, beforeUserSignedIn } from 'firebase-functions/v2/identity';
import { auth as adminAuth } from '../admin';

/**
 * Assigns the `role` (and `isStaff`) custom claim every time a user signs up
 * or signs in. Patients are the default; invited staff are promoted by an
 * admin before sign-in (see services/staff-invitation).
 */
async function setRoleClaim(uid: string, role: string): Promise<{ customClaims: object }> {
  await adminAuth.setCustomUserClaims(uid, {
    role,
    isStaff: role !== 'patient',
  });
  return { customClaims: { role, isStaff: role !== 'patient' } };
}

export const syncRoleClaims = beforeUserCreated((event) => {
  const role = event.data.customClaims?.role as string | undefined;
  return setRoleClaim(event.data.uid, role ?? 'patient');
});

export const syncRoleClaimsOnSignIn = beforeUserSignedIn((event) => {
  const role = event.data.customClaims?.role as string | undefined;
  return setRoleClaim(event.data.uid, role ?? 'patient');
});

// NOTE: The previous `setUserRole` HTTP function was removed. It accepted an
// email + role from any caller without verifying an admin ID token, which
// allowed anyone to promote an account to admin. Role changes must go through
// an authenticated admin flow (the Users screen / Firestore console) and, if
// claims are needed, through a verified admin-only function like inviteStaff.