import 'package:mommolife/data/datasources/firestore_users_datasource.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/repositories/users_repository.dart';

class FirestoreUsersRepository implements UsersRepository {
  final FirestoreUsersDataSource _dataSource;

  FirestoreUsersRepository(this._dataSource);

  @override
  Stream<AppUser?> watchUser(String userId) => _dataSource.watchUser(userId);

  @override
  Future<AppUser?> getUser(String userId) => _dataSource.getUser(userId);

  @override
  Future<void> saveUser(AppUser user) => _dataSource.upsertUser(user);

  @override
  Future<void> ensureUserExists(AppUser user, {bool mustChangePassword = false}) =>
      _dataSource.ensureUserExists(user, mustChangePassword: mustChangePassword);

  @override
  Future<void> setMustChangePassword(String userId, bool value) =>
      _dataSource.setMustChangePassword(userId, value);

  @override
  Stream<Patient?> watchPatient(String patientId) =>
      _dataSource.watchPatient(patientId);

  @override
  Future<void> updateUserRole(String userId, String role) =>
      _dataSource.updateUserRole(userId, role);

  @override
  Future<void> updateUserProfile(String userId, {String? name, String? phone}) =>
      _dataSource.updateUserProfile(userId, name: name, phone: phone);

  @override
  Future<void> setUserActive(String userId, bool active) =>
      _dataSource.setUserActive(userId, active);

  @override
  Future<void> updatePatientField(String patientId, Map<String, dynamic> data) =>
      _dataSource.updatePatientField(patientId, data);
}