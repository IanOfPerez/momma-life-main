import 'package:flutter_test/flutter_test.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';
import 'package:mommolife/web/screens/patients/patients_screen.dart';

void main() {
  test('patientDataFromPatient maps the selected Firestore patient', () {
    final patient = Patient(
      id: 'uid-123',
      name: 'Maria Santos',
      email: 'maria@example.com',
      phone: '0917 555 0110',
      address: 'New Matina, Davao City',
      dob: '12 May 1996',
      gender: 'Female',
      bloodType: 'O+',
      emergencyContact: '0918 555 0111',
      edd: DateTime(2026, 3, 15),
      lastVisited: DateTime(2026, 11, 30),
    );

    final data = patientDataFromPatient(patient);

    expect(data.id, 'uid-123');
    expect(data.name, 'Maria Santos');
    expect(data.email, 'maria@example.com');
    expect(data.edd, 'Mar 15, 2026');
    expect(data.age, isNotEmpty);
    expect(data.bloodType, 'O+');
    expect(data.address, 'New Matina, Davao City');
  });

  test('patientDataFromPatient handles a patient without an EDD', () {
    final patient = Patient(id: 'uid-456', name: 'Ana Reyes');

    final data = patientDataFromPatient(patient);

    expect(data.id, 'uid-456');
    expect(data.name, 'Ana Reyes');
    expect(data.edd, '—');
    expect(data.age, '');
  });

  test('clinic-created patient and pregnancy can be rekeyed to the Auth UID',
      () {
    final patient = Patient(
      id: 'p_1',
      name: 'Maria Santos',
      currentPregnancyId: 'p_1',
    );
    final pregnancy = Pregnancy(id: 'p_1', patientId: 'p_1');

    final rekeyedPatient = patient.copyWith(id: 'uid-123');
    final rekeyedPregnancy = pregnancy.copyWith(patientId: 'uid-123');

    expect(rekeyedPatient.id, 'uid-123');
    expect(rekeyedPatient.currentPregnancyId, 'p_1');
    expect(rekeyedPregnancy.patientId, 'uid-123');
    expect(rekeyedPregnancy.id, 'p_1');
  });
}
