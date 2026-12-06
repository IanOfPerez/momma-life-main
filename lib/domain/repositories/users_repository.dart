import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/patient.dart';

abstract interface class UsersRepository {
  Stream<AppUser?> watchUser(String userId);

  Future<AppUser?> getUser(String userId);

  Future<void> saveUser(AppUser user);

  /// Creates the user doc if it doesn't already exist.
  ///
  /// Never overwrites an existing doc, so pre-assigned roles (e.g. `admin`)
  /// are preserved when a user first logs in. Set [mustChangePassword] for a
  /// clinic-created account whose temporary password has not been replaced.
  Future<void> ensureUserExists(AppUser user, {bool mustChangePassword = false});

  /// Clears or sets the first-login password-change flag.
  Future<void> setMustChangePassword(String userId, bool value);

  Stream<Patient?> watchPatient(String patientId);

  /// Updates only the role field on `users/{userId}`.
  Future<void> updateUserRole(String userId, String role);

  /// Updates profile fields on `users/{userId}`.
  Future<void> updateUserProfile(String userId, {String? name, String? phone});

  /// Sets the active flag on `users/{userId}`.
  Future<void> setUserActive(String userId, bool active);

  /// Updates specific fields on the `patients/{patientId}` document.
  Future<void> updatePatientField(String patientId, Map<String, dynamic> data);
}