import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:mommolife/firebase_options.dart';

class PatientAccountException implements Exception {
  final String message;
  const PatientAccountException(this.message);

  @override
  String toString() => message;
}

/// Creates a patient's Firebase Auth login without signing the admin out.
///
/// `createUserWithEmailAndPassword` signs in the account it creates, so it
/// cannot be called on the primary (admin) Firebase app. A short-lived
/// secondary app keeps the admin session intact. The [saveProfile] callback
/// runs while the new account exists; if the Firestore write fails, the
/// orphaned Auth user is deleted again.
class PatientAccountService {
  Future<String> createPatientAccount({
    required String email,
    required String password,
    required String displayName,
    required Future<void> Function(String uid) saveProfile,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw const PatientAccountException(
          'An email address is required to create the patient login.');
    }
    if (password.length < 6) {
      throw const PatientAccountException(
          'The temporary password must be at least 6 characters.');
    }

    final appName =
        'mommalife-patient-${DateTime.now().microsecondsSinceEpoch}';
    FirebaseApp? secondaryApp;
    auth.FirebaseAuth? secondaryAuth;
    auth.User? createdUser;
    var profileSaved = false;

    try {
      secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
      secondaryAuth = auth.FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw const PatientAccountException(
            'The account was created but no user was returned.');
      }
      await createdUser.updateDisplayName(displayName);
      await saveProfile(createdUser.uid);
      profileSaved = true;
      return createdUser.uid;
    } on auth.FirebaseAuthException catch (e) {
      throw PatientAccountException(_messageFor(e));
    } catch (_) {
      if (createdUser != null && !profileSaved) {
        try {
          await createdUser.delete();
        } catch (_) {
          // Best effort: the admin can clean up an orphaned login manually.
        }
      }
      rethrow;
    } finally {
      try {
        await secondaryAuth?.signOut();
      } catch (_) {}
      try {
        await secondaryApp?.delete();
      } catch (_) {}
    }
  }

  String _messageFor(auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account with this email already exists. Use a different email or link the existing patient.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'The temporary password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled for this Firebase project.';
      default:
        return e.message ?? 'Could not create the patient account.';
    }
  }
}
