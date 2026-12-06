import 'package:mommolife/domain/entities/appointment.dart';

/// Creates (or updates) an appointment, applying business rules such as
/// defaulting status for booking vs. editing.
class SaveAppointment {
  Future<void> call(
    dynamic repository,
    Appointment appointment, {
    bool isNew = false,
  }) async {
    if (isNew) {
      await repository.createAppointment(appointment);
    } else {
      await repository.updateAppointment(appointment);
    }
  }
}
