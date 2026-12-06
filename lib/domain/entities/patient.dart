/// Clinic patient profile.
///
/// Mirrors the Firestore `patients/{patientId}` doc (holds only time-invariant
/// person data). `id` doubles as the primary key; when a patient signs in, `id`
/// equals the Auth uid. Pregnancy-scoped data lives in 1:N
/// `patients/{id}/pregnancies/*`; `currentPregnancyId` points at the active
/// one, and `edd`/`riskLevel` are convenience mirrors of that pregnancy.
library;

class Patient {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String dob;
  final String gender;
  final String bloodType;
  final String emergencyContact;
  final String? currentPregnancyId;
  final DateTime? edd; // = current pregnancy edd (mirror)
  final String? riskLevel; // = current pregnancy risk (mirror)
  final DateTime? lastVisited;

  const Patient({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.dob = '',
    this.gender = '',
    this.bloodType = '',
    this.emergencyContact = '',
    this.currentPregnancyId,
    this.edd,
    this.riskLevel,
    this.lastVisited,
  });

  Patient copyWith({String? id}) => Patient(
        id: id ?? this.id,
        name: name,
        email: email,
        phone: phone,
        address: address,
        dob: dob,
        gender: gender,
        bloodType: bloodType,
        emergencyContact: emergencyContact,
        currentPregnancyId: currentPregnancyId,
        edd: edd,
        riskLevel: riskLevel,
        lastVisited: lastVisited,
      );

  String get initials => name
      .split(' ')
      .where((n) => n.isNotEmpty)
      .map((n) => n[0])
      .take(2)
      .join()
      .toUpperCase();

  factory Patient.fromMap(String id, Map<String, dynamic> map) {
    return Patient(
      id: id,
      name: map['name']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      dob: map['dob']?.toString() ?? '',
      gender: map['gender']?.toString() ?? '',
      bloodType: map['bloodType']?.toString() ?? '',
      emergencyContact: map['emergencyContact']?.toString() ?? '',
      currentPregnancyId: map['currentPregnancyId']?.toString(),
      edd: _toDateTime(map['edd'] ?? map['currentEdd']),
      riskLevel: map['riskLevel']?.toString(),
      lastVisited: _toDateTime(map['lastVisited']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'dob': dob,
        'gender': gender,
        'bloodType': bloodType,
        'emergencyContact': emergencyContact,
        'currentPregnancyId': currentPregnancyId,
        'edd': edd,
        'riskLevel': riskLevel,
        'lastVisited': lastVisited,
      };
}

DateTime? _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return null;
  try {
    return value.toDate() as DateTime;
  } catch (_) {
    return DateTime.tryParse(value.toString());
  }
}