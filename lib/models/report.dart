class Report {
  Report({
    required this.patientId,
    required this.doctorId,
    required this.reportType,
    required this.title,
    required this.content,
    required this.dateGenerated,
    this.reportId,
    this.attachments,
    this.labValues,
    this.observations,
    this.recommendations,
    this.createdAt,
  });

  final String? reportId; // Firestore doc id
  final String patientId;
  final String doctorId;
  final String reportType; // Lab Report, X-Ray, CT Scan, MRI, etc.
  final String title;
  final String content;
  final DateTime dateGenerated;
  final List<ReportAttachment>? attachments; // File attachments
  final Map<String, dynamic>? labValues; // Key-value pairs for lab results
  final String? observations;
  final String? recommendations;
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'patientId': patientId,
      'doctorId': doctorId,
      'reportType': reportType,
      'title': title,
      'content': content,
      'dateGenerated': dateGenerated.toIso8601String(),
      'attachments': attachments?.map((a) => a.toMap()).toList(),
      'labValues': labValues,
      'observations': observations,
      'recommendations': recommendations,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static Report fromMap(String id, Map<String, Object?> data) {
    return Report(
      reportId: id,
      patientId: (data['patientId'] as String?) ?? '',
      doctorId: (data['doctorId'] as String?) ?? '',
      reportType: (data['reportType'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      content: (data['content'] as String?) ?? '',
      dateGenerated: DateTime.tryParse((data['dateGenerated'] as String?) ?? '') ?? DateTime.now(),
      attachments: (data['attachments'] as List<dynamic>?)
          ?.map((a) => ReportAttachment.fromMap(a as Map<String, Object?>))
          .toList(),
      labValues: data['labValues'] as Map<String, dynamic>?,
      observations: data['observations'] as String?,
      recommendations: data['recommendations'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }
}

class ReportAttachment {
  ReportAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
    this.fileSize,
    this.description,
    this.cloudinaryPublicId,
  });

  final String fileName;
  final String fileUrl;
  final String fileType; // 'pdf', 'image', etc.
  final DateTime uploadedAt;
  final int? fileSize; // in bytes
  final String? description;
  final String? cloudinaryPublicId;

  Map<String, Object?> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedAt': uploadedAt.toIso8601String(),
      'fileSize': fileSize,
      'description': description,
      'cloudinaryPublicId': cloudinaryPublicId,
    };
  }

  static ReportAttachment fromMap(Map<String, Object?> data) {
    return ReportAttachment(
      fileName: (data['fileName'] as String?) ?? '',
      fileUrl: (data['fileUrl'] as String?) ?? '',
      fileType: (data['fileType'] as String?) ?? '',
      uploadedAt: DateTime.tryParse((data['uploadedAt'] as String?) ?? '') ?? DateTime.now(),
      fileSize: data['fileSize'] as int?,
      description: data['description'] as String?,
      cloudinaryPublicId: data['cloudinaryPublicId'] as String?,
    );
  }
}
