import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';
import 'package:mommolife/domain/entities/staff_member.dart';

/// Firestore datasource for `services`, `packages`, and `staff` collections
/// with in-memory demo seeds (mock-data mode).
class FirestoreReferenceDataSource {
  static const _services = 'services';
  static const _packages = 'packages';
  static const _staff = 'staff';

  FirebaseFirestore? _firestore;
  final List<ClinicService> _serviceMemory = [];
  final List<MaternityPackage> _packageMemory = [];
  final List<StaffMember> _staffMemory = [];
  final _servicesController = StreamController<List<ClinicService>>.broadcast();
  final _packagesController =
      StreamController<List<MaternityPackage>>.broadcast();
  final _staffController = StreamController<List<StaffMember>>.broadcast();

  FirestoreReferenceDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  // ── Services ────────────────────────────────────────────────────────
  Stream<List<ClinicService>> watchServices() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_services)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => ClinicService.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    yield _serviceMemory;
    yield* _servicesController.stream.map((_) => _serviceMemory);
  }

  Future<void> saveService(ClinicService service) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_services)
          .doc(service.id)
          .set(service.toMap(), SetOptions(merge: true));
      return;
    }
    final index = _serviceMemory.indexWhere((s) => s.id == service.id);
    if (index >= 0) {
      _serviceMemory[index] = service;
    } else {
      _serviceMemory.insert(0, service);
    }
    _servicesController.add(_serviceMemory);
  }

  Future<void> deleteService(String serviceId) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_services).doc(serviceId).delete();
      return;
    }
    _serviceMemory.removeWhere((s) => s.id == serviceId);
    _servicesController.add(_serviceMemory);
  }

  // ── Packages ────────────────────────────────────────────────────────
  Stream<List<MaternityPackage>> watchPackages() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_packages)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => MaternityPackage.fromMap(d.id, d.data()))
              .toList());
      return;
    }
    yield _packageMemory;
    yield* _packagesController.stream.map((_) => _packageMemory);
  }

  Future<void> savePackage(MaternityPackage package) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_packages)
          .doc(package.id)
          .set(package.toMap(), SetOptions(merge: true));
      return;
    }
    final index = _packageMemory.indexWhere((p) => p.id == package.id);
    if (index >= 0) {
      _packageMemory[index] = package;
    } else {
      _packageMemory.insert(0, package);
    }
    _packagesController.add(_packageMemory);
  }

  Future<void> deletePackage(String packageId) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_packages).doc(packageId).delete();
      return;
    }
    _packageMemory.removeWhere((p) => p.id == packageId);
    _packagesController.add(_packageMemory);
  }

  // ── Staff ──────────────────────────────────────────────────────────
  Stream<List<StaffMember>> watchStaff() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_staff)
          .snapshots()
          .map((snap) =>
              snap.docs.map((d) => StaffMember.fromMap(d.id, d.data())).toList());
      return;
    }
    yield _staffMemory;
    yield* _staffController.stream.map((_) => _staffMemory);
  }

  Future<void> saveStaff(StaffMember member) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_staff)
          .doc(member.id)
          .set(member.toMap(), SetOptions(merge: true));
      return;
    }
    final index = _staffMemory.indexWhere((s) => s.id == member.id);
    if (index >= 0) {
      _staffMemory[index] = member;
    } else {
      _staffMemory.insert(0, member);
    }
    _staffController.add(_staffMemory);
  }

  Future<void> deleteStaff(String staffId) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore.collection(_staff).doc(staffId).delete();
      return;
    }
    _staffMemory.removeWhere((s) => s.id == staffId);
    _staffController.add(_staffMemory);
  }

  void _seedDemo() {
    _serviceMemory
      ..add(const ClinicService(
          id: 'svc-1', name: 'Prenatal Checkup', price: 1200))
      ..add(const ClinicService(
          id: 'svc-2', name: 'Ultrasound', price: 2500))
      ..add(const ClinicService(
          id: 'svc-3', name: 'Family Planning', price: 1000))
      ..add(const ClinicService(
          id: 'svc-4', name: 'Vaccination', price: 600));

    _packageMemory
      ..add(const MaternityPackage(
          id: 'pkg-1', name: 'Birthing Package A', price: 25000))
      ..add(const MaternityPackage(
          id: 'pkg-2', name: 'Birthing Package B', price: 30000));

    _staffMemory.add(const StaffMember(
        id: 'staff-1',
        name: 'Mrs. Dionesia C. Telewik',
        role: 'Staff',
        specialty: 'Maternal Health'));
  }
}