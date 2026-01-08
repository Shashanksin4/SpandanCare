class Prescription {
  Prescription({
    required this.patientId,
    required this.doctorId,
    required this.medications,
    required this.instructions,
    required this.datePrescribed,
    this.prescriptionId,
    this.notes,
    this.followUpDate,
    this.attachments,
    this.createdAt,
  });

  final String? prescriptionId; // Firestore doc id
  final String patientId;
  final String doctorId;
  final List<Medication> medications;
  final String instructions;
  final DateTime datePrescribed;
  final String? notes;
  final DateTime? followUpDate;
  final List<PrescriptionAttachment>? attachments;
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'patientId': patientId,
      'doctorId': doctorId,
      'medications': medications.map((m) => m.toMap()).toList(),
      'instructions': instructions,
      'datePrescribed': datePrescribed.toIso8601String(),
      'notes': notes,
      'followUpDate': followUpDate?.toIso8601String(),
      'attachments': attachments?.map((a) => a.toMap()).toList(),
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static Prescription fromMap(String id, Map<String, Object?> data) {
    return Prescription(
      prescriptionId: id,
      patientId: (data['patientId'] as String?) ?? '',
      doctorId: (data['doctorId'] as String?) ?? '',
      medications: (data['medications'] as List<dynamic>?)
          ?.map((m) => Medication.fromMap(m as Map<String, Object?>))
          .toList() ?? [],
      instructions: (data['instructions'] as String?) ?? '',
      datePrescribed: DateTime.tryParse((data['datePrescribed'] as String?) ?? '') ?? DateTime.now(),
      notes: data['notes'] as String?,
      followUpDate: DateTime.tryParse((data['followUpDate'] as String?) ?? ''),
      attachments: (data['attachments'] as List<dynamic>?)
          ?.map((a) => PrescriptionAttachment.fromMap(a as Map<String, Object?>))
          .toList(),
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}

class Medication {
  Medication({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.notes,
  });

  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String? notes;

  Map<String, Object?> toMap() {
    return {
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'duration': duration,
      'notes': notes,
    };
  }

  static Medication fromMap(Map<String, Object?> data) {
    return Medication(
      name: (data['name'] as String?) ?? '',
      dosage: (data['dosage'] as String?) ?? '',
      frequency: (data['frequency'] as String?) ?? '',
      duration: (data['duration'] as String?) ?? '',
      notes: data['notes'] as String?,
    );
  }
}

class PrescriptionAttachment {
  PrescriptionAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
    this.fileSize,
    this.cloudinaryPublicId,
  });

  final String fileName;
  final String fileUrl;
  final String fileType; // 'pdf', 'image', etc.
  final DateTime uploadedAt;
  final int? fileSize; // in bytes
  final String? cloudinaryPublicId;

  Map<String, Object?> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'fileSize': fileSize,
      'cloudinaryPublicId': cloudinaryPublicId,
    };
  }

  static PrescriptionAttachment fromMap(Map<String, Object?> data) {
    return PrescriptionAttachment(
      fileName: (data['fileName'] as String?) ?? '',
      fileUrl: (data['fileUrl'] as String?) ?? '',
      fileType: (data['fileType'] as String?) ?? '',
      uploadedAt: DateTime.tryParse((data['uploadedAt'] as String?) ?? '') ?? DateTime.now(),
      fileSize: data['fileSize'] as int?,
      cloudinaryPublicId: data['cloudinaryPublicId'] as String?,
    );
  }
}
