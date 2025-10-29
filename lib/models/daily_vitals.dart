class DailyVitals {
  DailyVitals({
    required this.patientId,
    required this.date,
    required this.recordedTime,
    required this.pulse,
    required this.systolicBP,
    required this.diastolicBP,
    required this.temperature,
    required this.bowelMovement,
    required this.respiration,
    required this.totalFeeding,
    required this.input,
    required this.urineOutput,
    this.vitalsId,
    this.notes,
    this.recordedBy,
    this.createdAt,
  });

  final String? vitalsId; // Firestore doc id
  final String patientId;
  final DateTime date;
  final DateTime recordedTime; // time of recording (hh:mm)
  final int pulse; // beats per minute
  final int systolicBP; // mmHg
  final int diastolicBP; // mmHg
  final double temperature; // °F
  final String bowelMovement; // Type of bowel movement
  final int respiration; // breaths per minute
  final double totalFeeding; // ml
  final double input; // ml
  final double urineOutput; // ml
  final String? notes;
  final String? recordedBy; // Doctor/Nurse ID
  final DateTime? createdAt;

  Map<String, Object?> toMap() {
    return {
      'patientId': patientId,
      'date': date.toIso8601String(),
      'recordedTime': recordedTime.toIso8601String(),
      'pulse': pulse,
      'systolicBP': systolicBP,
      'diastolicBP': diastolicBP,
      'temperature': temperature,
      'bowelMovement': bowelMovement,
      'respiration': respiration,
      'totalFeeding': totalFeeding,
      'input': input,
      'urineOutput': urineOutput,
      'notes': notes,
      'recordedBy': recordedBy,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static DailyVitals fromMap(String id, Map<String, Object?> data) {
    return DailyVitals(
      vitalsId: id,
      patientId: (data['patientId'] as String?) ?? '',
      date: DateTime.tryParse((data['date'] as String?) ?? '') ?? DateTime.now(),
      recordedTime: DateTime.tryParse((data['recordedTime'] as String?) ?? '') ??
          (DateTime.tryParse((data['createdAt'] as String?) ?? '') ?? DateTime.now()),
      pulse: (data['pulse'] as int?) ?? 0,
      systolicBP: (data['systolicBP'] as int?) ?? 0,
      diastolicBP: (data['diastolicBP'] as int?) ?? 0,
      temperature: (data['temperature'] as num?)?.toDouble() ?? 98.6,
      bowelMovement: (data['bowelMovement'] as String?) ?? 'Normal',
      respiration: (data['respiration'] as int?) ?? 0,
      totalFeeding: (data['totalFeeding'] as num?)?.toDouble() ?? 0.0,
      input: (data['input'] as num?)?.toDouble() ?? 0.0,
      urineOutput: (data['urineOutput'] as num?)?.toDouble() ?? 0.0,
      notes: data['notes'] as String?,
      recordedBy: data['recordedBy'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }

  // Helper methods for display
  String get bloodPressure => '$systolicBP/$diastolicBP mmHg';
  String get pulseDisplay => '$pulse bpm';
  String get temperatureDisplay => '${temperature.toStringAsFixed(1)}°F';
  String get bowelMovementDisplay => bowelMovement;
  String get respirationDisplay => '$respiration bpm';
  String get totalFeedingDisplay => '${totalFeeding.toStringAsFixed(1)} ml';
  String get inputDisplay => '${input.toStringAsFixed(1)} ml';
  String get urineOutputDisplay => '${urineOutput.toStringAsFixed(1)} ml';

  // Validation methods
  bool get isValidPulse => pulse >= 40 && pulse <= 200;
  bool get isValidBP => systolicBP >= 70 && systolicBP <= 250 &&
      diastolicBP >= 40 && diastolicBP <= 150;
  bool get isValidTemperature => temperature >= 95 && temperature <= 105;
  bool get isValidRespiration => respiration >= 12 && respiration <= 30;
  bool get isValidFluid => totalFeeding >= 0 && input >= 0 && urineOutput >= 0;
  bool get isValid => isValidPulse && isValidBP && isValidFluid && isValidTemperature && isValidRespiration;
}
