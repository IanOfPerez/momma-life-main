import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/repositories/auth_repository.dart';
import 'package:mommolife/domain/repositories/users_repository.dart';

class AuthService {
  final AuthRepository _repository;
  final UsersRepository _usersRepository;

  AuthService({required this._repository, required this._usersRepository});

  Stream<AppUser?> get authStateChanges => _repository.authStateChanges;

  AppUser? get currentUser => _repository.currentUser;

  Future<AppUser> login(String email, String password) async {
    final user = await _repository.signInWithEmailAndPassword(email, password);
    // A clinic-created account has no users/{uid} doc until first login; mark
    // it so the app forces a password change before the main layout.
    await _usersRepository.ensureUserExists(user, mustChangePassword: true);
    final doc = await _usersRepository.getUser(user.id);
    return doc ?? user;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _repository.registerWithEmailAndPassword(
      name: name,
      email: email,
      password: password,
    );
    await _usersRepository.ensureUserExists(user);
    return user;
  }

  Future<void> logout() => _repository.signOut();

  /// Changes the signed-in patient's password after re-authenticating with
  /// the temporary password the clinic issued.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = auth.FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      throw StateError('You must be signed in to change your password.');
    }
    final credential = auth.EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    try {
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      await _usersRepository.setMustChangePassword(user.uid, false);
    } on auth.FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw StateError('The current password is incorrect.');
      }
      if (e.code == 'weak-password') {
        throw StateError('The new password is too weak. Use at least 6 characters.');
      }
      throw StateError(e.message ?? 'Could not change the password.');
    }
  }

  Future<void> sendPasswordResetEmail(String email) =>
      auth.FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
}