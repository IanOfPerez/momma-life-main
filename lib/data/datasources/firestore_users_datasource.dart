import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';

class FirestoreUsersDataSource {
  static const _usersCollection = 'users';
  static const _patientsCollection = 'patients';

  final FirebaseFirestore _firestore;

  FirestoreUsersDataSource([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<AppUser?> watchUser(String userId) {
    return _firestore
        .collection(_usersCollection)
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromMap(doc.id, doc.data()!) : null);
  }

  Future<AppUser?> getUser(String userId) async {
    final doc = await _firestore.collection(_usersCollection).doc(userId).get();
    return doc.exists ? AppUser.fromMap(doc.id, doc.data()!) : null;
  }

  Future<void> upsertUser(AppUser user) async {
    await _firestore
        .collection(_usersCollection)
        .doc(user.id)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<void> ensureUserExists(AppUser user,
      {bool mustChangePassword = false}) async {
    final doc =
        await _firestore.collection(_usersCollection).doc(user.id).get();
    if (!doc.exists) {
      await upsertUser(
          user.copyWith(mustChangePassword: mustChangePassword));
    }
  }

  Future<void> setMustChangePassword(String userId, bool value) async {
    await _firestore
        .collection(_usersCollection)
        .doc(userId)
        .update({'mustChangePassword': value});
  }

  Stream<List<Patient>> watchPatients() {
    return _firestore.collection(_patientsCollection).snapshots().map(
          (snap) => snap.docs
              .map((d) => Patient.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Stream<Patient?> watchPatient(String patientId) {
    return _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .snapshots()
        .map((doc) => doc.exists ? Patient.fromMap(doc.id, doc.data()!) : null);
  }

  /// Creates or updates a patient profile doc (`patients/{patientId}`).
  Future<void> savePatient(Patient patient) async {
    await _firestore
        .collection(_patientsCollection)
        .doc(patient.id)
        .set(patient.toMap(), SetOptions(merge: true));
  }

  /// Creates a pregnancy episode under `patients/{patientId}/pregnancies/{id}`.
  Future<void> savePregnancy(String patientId, Pregnancy pregnancy) async {
    await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .collection('pregnancies')
        .doc(pregnancy.id)
        .set(pregnancy.toMap());
  }

  /// Watches the current (isCurrent == true) pregnancy for a patient.
  Stream<Pregnancy?> watchCurrentPregnancy(String patientId) {
    return _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .collection('pregnancies')
        .where('isCurrent', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((snap) =>
            snap.docs.isNotEmpty ? Pregnancy.fromMap(snap.docs.first.id, snap.docs.first.data()) : null);
  }

  /// Updates a pregnancy document.
  Future<void> updatePregnancy(String patientId, Pregnancy pregnancy) async {
    await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .collection('pregnancies')
        .doc(pregnancy.id)
        .update(pregnancy.toMap());
  }

  /// Updates specific fields on the `patients/{patientId}` document.
  Future<void> updatePatientField(String patientId, Map<String, dynamic> data) async {
    if (data.isEmpty) return;
    await _firestore
        .collection(_patientsCollection)
        .doc(patientId)
        .update(data);
  }

  /// Streams the accounts that can log into the admin system (role `staff` or
  /// `admin`). Used by the staff screen to surface admins/staff who don't have
  /// a `staff` doc yet.
  Stream<List<AppUser>> watchStaffUsers() {
    return _firestore.collection(_usersCollection).snapshots().map(
          (snap) => snap.docs
              .map((d) => AppUser.fromMap(d.id, d.data()))
              .where((u) => u.role != UserRole.patient)
              .toList(),
        );
  }

  /// Updates only the role field on `users/{userId}`.
  Future<void> updateUserRole(String userId, String role) async {
    await _firestore.collection(_usersCollection).doc(userId).update({
      'role': role,
    });
  }

  /// Updates profile fields (name, phone) on `users/{userId}`.
  Future<void> updateUserProfile(String userId, {String? name, String? phone}) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (phone != null) data['phone'] = phone;
    if (data.isNotEmpty) {
      await _firestore.collection(_usersCollection).doc(userId).update(data);
    }
  }

  /// Sets the active flag on `users/{userId}`.
  Future<void> setUserActive(String userId, bool active) async {
    await _firestore.collection(_usersCollection).doc(userId).update({
      'active': active,
    });
  }
}
