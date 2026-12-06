import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  final auth.FirebaseAuth _auth;

  FirebaseAuthRepository([auth.FirebaseAuth? authInstance])
      : _auth = authInstance ?? auth.FirebaseAuth.instance;

  @override
  Stream<AppUser?> get authStateChanges => _auth.authStateChanges().map(_mapUser);

  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Future<AppUser> signInWithEmailAndPassword(
      String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
    final user = credential.user;
    if (user == null) {
      throw Exception('Sign-in succeeded but returned no user.');
    }
    return _mapUser(user);
  }

  @override
  Future<AppUser> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    final user = credential.user;
    if (user == null) {
      throw Exception('Registration succeeded but returned no user.');
    }
    await user.updateDisplayName(name);
    return _mapUser(user);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  AppUser _mapUser(auth.User? user) {
    if (user == null) {
      throw StateError('Cannot map a null Firebase user.');
    }
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
      role: UserRole.patient,
    );
  }
}