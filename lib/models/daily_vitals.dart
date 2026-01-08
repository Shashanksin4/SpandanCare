class DailyVitals {
  DailyVitals({
    required this.patientId,
    required this.date,
    required this.recordedTime,
    this.pulse,
    this.systolicBP,
    this.diastolicBP,
    this.temperature,
    this.bowelMovement,
    this.respiration,
    this.totalFeeding,
    this.input,
    this.urineOutput,
    this.vitalsId,
    this.notes,
    this.recordedBy,
    this.createdAt,
  });

  final String? vitalsId; // Firestore doc id
  final String patientId;
  final DateTime date;
  final DateTime recordedTime; // time of recording (hh:mm)
  final int? pulse; // beats per minute
  final int? systolicBP; // mmHg
  final int? diastolicBP; // mmHg
  final double? temperature; // °F
  final String? bowelMovement; // Type of bowel movement
  final int? respiration; // breaths per minute
  final double? totalFeeding; // ml
  final double? input; // ml
  final double? urineOutput; // ml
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
      pulse: data['pulse'] as int?,
      systolicBP: data['systolicBP'] as int?,
      diastolicBP: data['diastolicBP'] as int?,
      temperature: (data['temperature'] as num?)?.toDouble(),
      bowelMovement: data['bowelMovement'] as String?,
      respiration: data['respiration'] as int?,
      totalFeeding: (data['totalFeeding'] as num?)?.toDouble(),
      input: (data['input'] as num?)?.toDouble(),
      urineOutput: (data['urineOutput'] as num?)?.toDouble(),
      notes: data['notes'] as String?,
      recordedBy: data['recordedBy'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
    );
  }

  // Helper methods for display
  String get bloodPressure {
    if (systolicBP == null || diastolicBP == null) return '—';
    return '$systolicBP/$diastolicBP mmHg';
  }
  String get pulseDisplay => pulse != null ? '$pulse bpm' : '—';
  String get temperatureDisplay => temperature != null ? '${temperature!.toStringAsFixed(1)}°F' : '—';
  String get bowelMovementDisplay => bowelMovement ?? '—';
  String get respirationDisplay => respiration != null ? '$respiration bpm' : '—';
  String get totalFeedingDisplay => totalFeeding != null ? '${totalFeeding!.toStringAsFixed(1)} ml' : '—';
  String get inputDisplay => input != null ? '${input!.toStringAsFixed(1)} ml' : '—';
  String get urineOutputDisplay => urineOutput != null ? '${urineOutput!.toStringAsFixed(1)} ml' : '—';

  // Validation methods
  bool get isValidPulse {
    if (pulse == null) return true;
    return pulse! >= 40 && pulse! <= 200;
  }
  bool get isValidBP {
    if (systolicBP == null && diastolicBP == null) return true;
    if (systolicBP != null && diastolicBP != null) {
      return systolicBP! >= 70 && systolicBP! <= 250 &&
          diastolicBP! >= 40 && diastolicBP! <= 150;
    }
    return false; // One is null but not both
  }
  bool get isValidTemperature {
    if (temperature == null) return true;
    return temperature! >= 95 && temperature! <= 105;
  }
  bool get isValidRespiration {
    if (respiration == null) return true;
    return respiration! >= 12 && respiration! <= 30;
  }
  bool get isValidFluid {
    if (totalFeeding != null && totalFeeding! < 0) return false;
    if (input != null && input! < 0) return false;
    if (urineOutput != null && urineOutput! < 0) return false;
    return true;
  }
  bool get isValid => isValidPulse && isValidBP && isValidFluid && isValidTemperature && isValidRespiration;
}
