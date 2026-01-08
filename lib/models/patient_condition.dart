class PatientCondition {
  PatientCondition({
    required this.patientId,
    required this.condition,
    required this.dateRecorded,
    this.conditionId,
    this.recordedBy,
    this.attachments,
    this.createdAt,
  });

  final String? conditionId; // Firestore doc id
  final String patientId;
  final String condition;
  final DateTime dateRecorded;
  final String? recordedBy;
  final List<PatientConditionAttachment>? attachments;
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'patientId': patientId,
      'condition': condition,
      'dateRecorded': dateRecorded.toIso8601String(),
      'recordedBy': recordedBy,
      'attachments': attachments?.map((a) => a.toMap()).toList(),
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static PatientCondition fromMap(String id, Map<String, Object?> data) {
    return PatientCondition(
      conditionId: id,
      patientId: (data['patientId'] as String?) ?? '',
      condition: (data['condition'] as String?) ?? '',
      dateRecorded: DateTime.tryParse((data['dateRecorded'] as String?) ?? '') ?? DateTime.now(),
      recordedBy: data['recordedBy'] as String?,
      attachments: (data['attachments'] as List<dynamic>?)
          ?.map((a) => PatientConditionAttachment.fromMap(a as Map<String, Object?>))
          .toList(),
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}

class PatientConditionAttachment {
  PatientConditionAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
    this.fileSize,
    this.isVideo,
  });

  final String fileName;
  final String fileUrl;
  final String fileType;
  final DateTime uploadedAt;
  final int? fileSize;
  final bool? isVideo;

  Map<String, Object?> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'fileSize': fileSize,
      'isVideo': isVideo,
    };
  }

  static PatientConditionAttachment fromMap(Map<String, Object?> data) {
    return PatientConditionAttachment(
      fileName: (data['fileName'] as String?) ?? '',
      fileUrl: (data['fileUrl'] as String?) ?? '',
      fileType: (data['fileType'] as String?) ?? '',
      uploadedAt: DateTime.tryParse((data['uploadedAt'] as String?) ?? '') ?? DateTime.now(),
      fileSize: data['fileSize'] as int?,
      isVideo: data['isVideo'] as bool?,
    );
  }
}







