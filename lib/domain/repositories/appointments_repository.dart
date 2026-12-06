import 'package:mommolife/domain/entities/appointment.dart';

abstract interface class AppointmentsRepository {
  Stream<List<Appointment>> watchAppointments();

  Stream<List<Appointment>> watchPatientAppointments(String patientId);

  Future<void> createAppointment(Appointment appointment);

  Future<void> updateAppointment(Appointment appointment);

  Future<void> cancelAppointment({
    required String appointmentId,
    required String patientId,
    required String reason,
  });
}