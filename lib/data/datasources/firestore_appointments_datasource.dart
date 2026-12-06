import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mommolife/domain/entities/appointment.dart';

/// Firestore datasource for appointments stored at
/// `patients/{patientId}/appointments/{id}`, with an in-memory demo seed
/// (mock-data mode) matching the existing admin rows. Appointments live at
/// the patient level (not under a pregnancy) so they can exist without a
/// pregnancy; `pregnancyId` remains an optional field on the document.
class FirestoreAppointmentsDataSource {
  static const _patients = 'patients';
  static const _appointments = 'appointments';

  FirebaseFirestore? _firestore;
  final List<Appointment> _memory = [];
  final _controller = StreamController<List<Appointment>>.broadcast();

  FirestoreAppointmentsDataSource() {
    try {
      _firestore = FirebaseFirestore.instance;
    } catch (_) {
      _firestore = null;
    }
    _seedDemo();
  }

  bool get isFirestoreAvailable => _firestore != null;

  Appointment _appointmentFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data());
    final parts = doc.reference.path.split('/');
    var patientId = data['patientId']?.toString() ?? '';
    if (parts.length >= 4 && parts[0] == _patients && patientId.isEmpty) {
      patientId = parts[1];
    }
    return Appointment.fromMap(doc.id, patientId, data);
  }

  Stream<List<Appointment>> watchAppointments() async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore.collectionGroup(_appointments).snapshots().map((snap) {
        final list = <Appointment>[];
        for (final doc in snap.docs) {
          list.add(_appointmentFromDoc(doc));
        }
        list.sort((a, b) => b.startAt.compareTo(a.startAt));
        return list;
      });
      return;
    }
    yield _memory;
    yield* _controller.stream.map((_) => _memory);
  }

  Stream<List<Appointment>> watchPatientAppointments(String patientId) async* {
    final firestore = _firestore;
    if (firestore != null) {
      yield* firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_appointments)
          .orderBy('startAt', descending: true)
          .snapshots()
          .map((snap) => snap.docs
              .map((d) => Appointment.fromMap(d.id, patientId, d.data()))
              .toList());
      return;
    }
    final list = (patientId == 'demo-user')
        ? _memory
        : _memory.where((a) => a.patientId == patientId || a.patientId == '1').toList();
    yield list;
    yield* _controller.stream
        .map((_) => (patientId == 'demo-user') ? _memory : _memory.where((a) => a.patientId == patientId || a.patientId == '1').toList());
  }

  Future<void> createAppointment(Appointment appointment) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(appointment.patientId)
          .collection(_appointments)
          .add(appointment.toMap());
      return;
    }
    _memory.insert(0, appointment);
    _controller.add(_memory);
  }

  Future<void> updateAppointment(Appointment appointment) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(appointment.patientId)
          .collection(_appointments)
          .doc(appointment.id)
          .set(appointment.toMap(), SetOptions(merge: true));
      return;
    }
    final index = _memory.indexWhere((a) => a.id == appointment.id);
    if (index >= 0) {
      _memory[index] = appointment;
    } else {
      _memory.insert(0, appointment);
    }
    _controller.add(_memory);
  }

  Future<void> cancelAppointment({
    required String appointmentId,
    required String patientId,
    required String reason,
  }) async {
    final firestore = _firestore;
    if (firestore != null) {
      await firestore
          .collection(_patients)
          .doc(patientId)
          .collection(_appointments)
          .doc(appointmentId)
          .update({'status': 'Cancelled', 'reason': reason});
      return;
    }
    final index = _memory.indexWhere((a) => a.id == appointmentId);
    if (index >= 0) {
      _memory[index] = _memory[index]
          .copyWith(status: 'Cancelled', reason: reason);
    }
    _controller.add(_memory);
  }

  void _seedDemo() {
    final now = DateTime.now();
    Appointment a(String id, String patientId, DateTime startAt, String service,
            String status,
            {String mode = 'In-Person', String? reason, bool walkIn = false}) =>
        Appointment(
          id: id,
          patientId: patientId,
          startAt: startAt,
          service: service,
          mode: mode,
          status: status,
          reason: reason,
          walkIn: walkIn,
        );

    _memory
      ..add(a('appt-1', '1', now.add(const Duration(days: 3, hours: 8)),
          'Prenatal Checkup', 'Inpatient'))
      ..add(a('appt-2', '2', now.add(const Duration(days: 5, hours: 4)),
          'Ultrasound', 'Outpatient', mode: 'Online'))
      ..add(a('appt-3', '3', now.subtract(const Duration(days: 2)),
          'Prenatal Checkup', 'Confirmed'))
      ..add(a('appt-4', '4', now.add(const Duration(days: 1, hours: 6)),
          'Family Planning', 'Schedule', mode: 'Online'));

    _controller.add(_memory);
  }
}