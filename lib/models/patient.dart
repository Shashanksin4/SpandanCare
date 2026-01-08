class Patient {
  Patient({
    required this.name,
    required this.age,
    required this.address,
    required this.sex,
    required this.maritalStatus,
    required this.occupation,
    required this.dateOfArrival,
    required this.diagnosis,
    required this.doctorId,
    required this.telephoneNo,
    required this.weight,
    required this.presentComplaint,
    required this.pastHistory,
    required this.parental,
    this.patientId,
    this.dateOfDeparture,
    this.isDischarged,
    this.dischargedAt,
    this.dischargedBy,
    this.dischargeReason,
    this.dischargeNotes,
    this.kioskIp,
    this.kioskAddress,
    this.isActive,
    this.familyName,
    this.familyMobile,
    this.familyEmail,
    this.familyAddress,
    this.emergencyContact,
    this.emergencyMemberName,
    this.familyUsername,
    this.familyPassword,
    this.createdAt,
  });

  final String? patientId; // Firestore doc id
  final String name;
  final int age;
  final String address;
  final String sex; // Male/Female/Other
  final String maritalStatus; // Single/Married/Divorced/Widowed
  final String occupation;
  final DateTime dateOfArrival;
  final DateTime? dateOfDeparture;
  final bool? isDischarged;
  final DateTime? dischargedAt;
  final String? dischargedBy;
  final String? dischargeReason;
  final String? dischargeNotes;
  final String diagnosis;
  final String doctorId;
  final String telephoneNo;
  final double weight;
  final String? kioskIp;
  final String? kioskAddress;
  final bool? isActive; // whether patient is active for further additions
  final String? familyName;
  final String? familyMobile;
  final String? familyEmail;
  final String? familyAddress;
  final String? emergencyContact;
  final String? emergencyMemberName;
  final String presentComplaint;
  final String pastHistory;
  final String parental;
  final String? familyUsername; // Auto-generated
  final String? familyPassword; // Auto-generated, to be changed by family
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'name': name,
      'age': age,
      'address': address,
      'sex': sex,
      'maritalStatus': maritalStatus,
      'occupation': occupation,
      'dateOfArrival': dateOfArrival.toIso8601String(),
      'dateOfDeparture': dateOfDeparture?.toIso8601String(),
      'isDischarged': isDischarged,
      'dischargedAt': dischargedAt?.toIso8601String(),
      'dischargedBy': dischargedBy,
      'dischargeReason': dischargeReason,
      'dischargeNotes': dischargeNotes,
      'diagnosis': diagnosis,
      'doctorId': doctorId,
      'telephoneNo': telephoneNo,
      'weight': weight,
      'kioskIp': kioskIp,
      'kioskAddress': kioskAddress,
      'isActive': isActive ?? true,
      'familyName': familyName,
      'familyMobile': familyMobile,
      'familyEmail': familyEmail,
      'familyAddress': familyAddress,
      'emergencyContact': emergencyContact,
      'emergencyMemberName': emergencyMemberName,
      'presentComplaint': presentComplaint,
      'pastHistory': pastHistory,
      'parental': parental,
      'familyUsername': familyUsername,
      'familyPassword': familyPassword,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static Patient fromMap(String id, Map<String, Object?> data) {
    return Patient(
      patientId: id,
      name: (data['name'] as String?) ?? '',
      age: (data['age'] as int?) ?? 0,
      address: (data['address'] as String?) ?? '',
      sex: (data['sex'] as String?) ?? 'Other',
      maritalStatus: (data['maritalStatus'] as String?) ?? 'Single',
      occupation: (data['occupation'] as String?) ?? '',
      dateOfArrival: DateTime.tryParse((data['dateOfArrival'] as String?) ?? '') ?? DateTime.now(),
      dateOfDeparture: DateTime.tryParse((data['dateOfDeparture'] as String?) ?? ''),
      isDischarged: data['isDischarged'] as bool?,
      dischargedAt: DateTime.tryParse((data['dischargedAt'] as String?) ?? ''),
      dischargedBy: data['dischargedBy'] as String?,
      dischargeReason: data['dischargeReason'] as String?,
      dischargeNotes: data['dischargeNotes'] as String?,
      diagnosis: (data['diagnosis'] as String?) ?? '',
      doctorId: (data['doctorId'] as String?) ?? '',
      telephoneNo: (data['telephoneNo'] as String?) ?? '',
      weight: (data['weight'] as num?)?.toDouble() ?? 0.0,
      kioskIp: data['kioskIp'] as String?,
      kioskAddress: data['kioskAddress'] as String?,
      isActive: (data['isActive'] as bool?) ?? true,
      familyName: data['familyName'] as String?,
      familyMobile: data['familyMobile'] as String?,
      familyEmail: data['familyEmail'] as String?,
      familyAddress: data['familyAddress'] as String?,
      emergencyContact: data['emergencyContact'] as String?,
      emergencyMemberName: data['emergencyMemberName'] as String?,
      presentComplaint: (data['presentComplaint'] as String?) ?? '',
      pastHistory: (data['pastHistory'] as String?) ?? '',
      parental: (data['parental'] as String?) ?? '',
      familyUsername: data['familyUsername'] as String?,
      familyPassword: data['familyPassword'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}
