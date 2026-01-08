class ClinicalNote {
  ClinicalNote({
    required this.patientId,
    required this.note,
    required this.dateCreated,
    this.noteId,
    this.doctorId,
    this.attachments,
    this.createdAt,
  });

  final String? noteId; // Firestore doc id
  final String patientId;
  final String? doctorId;
  final String note;
  final DateTime dateCreated;
  final List<ClinicalNoteAttachment>? attachments;
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'patientId': patientId,
      'doctorId': doctorId,
      'note': note,
      'dateCreated': dateCreated.toIso8601String(),
      'attachments': attachments?.map((a) => a.toMap()).toList(),
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static ClinicalNote fromMap(String id, Map<String, Object?> data) {
    return ClinicalNote(
      noteId: id,
      patientId: (data['patientId'] as String?) ?? '',
      doctorId: data['doctorId'] as String?,
      note: (data['note'] as String?) ?? '',
      dateCreated: DateTime.tryParse((data['dateCreated'] as String?) ?? '') ?? DateTime.now(),
      attachments: (data['attachments'] as List<dynamic>?)
          ?.map((a) => ClinicalNoteAttachment.fromMap(a as Map<String, Object?>))
          .toList(),
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}

class ClinicalNoteAttachment {
  ClinicalNoteAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
    this.fileSize,
    this.description,
  });

  final String fileName;
  final String fileUrl;
  final String fileType;
  final DateTime uploadedAt;
  final int? fileSize;
  final String? description;

  Map<String, Object?> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'fileSize': fileSize,
      'description': description,
    };
  }

  static ClinicalNoteAttachment fromMap(Map<String, Object?> data) {
    return ClinicalNoteAttachment(
      fileName: (data['fileName'] as String?) ?? '',
      fileUrl: (data['fileUrl'] as String?) ?? '',
      fileType: (data['fileType'] as String?) ?? '',
      uploadedAt: DateTime.tryParse((data['uploadedAt'] as String?) ?? '') ?? DateTime.now(),
      fileSize: data['fileSize'] as int?,
      description: data['description'] as String?,
    );
  }
}

