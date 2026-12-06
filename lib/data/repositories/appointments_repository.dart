import 'package:mommolife/data/datasources/firestore_appointments_datasource.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/repositories/appointments_repository.dart';

class FirestoreAppointmentsRepository implements AppointmentsRepository {
  final FirestoreAppointmentsDataSource _dataSource;

  FirestoreAppointmentsRepository(this._dataSource);

  @override
  Stream<List<Appointment>> watchAppointments() =>
      _dataSource.watchAppointments();

  @override
  Stream<List<Appointment>> watchPatientAppointments(String patientId) =>
      _dataSource.watchPatientAppointments(patientId);

  @override
  Future<void> createAppointment(Appointment appointment) =>
      _dataSource.createAppointment(appointment);

  @override
  Future<void> updateAppointment(Appointment appointment) =>
      _dataSource.updateAppointment(appointment);

  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String patientId,
    required String reason,
  }) =>
      _dataSource.cancelAppointment(
        appointmentId: appointmentId,
        patientId: patientId,
        reason: reason,
      );
}