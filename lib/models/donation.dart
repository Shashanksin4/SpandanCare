class Donation {
  Donation({
    required this.donorName,
    required this.address,
    required this.mobileNumber,
    required this.date,
    required this.amount,
    required this.paymentMode,
    this.chequeNumber,
    this.bankName,
    this.pan,
    this.purpose,
    this.id,
    this.createdAt,
    this.isOpen = true,
  });

  final String? id; // Firestore doc id
  final String donorName;
  final String address;
  final String mobileNumber;
  final DateTime date;
  final num amount;
  final String paymentMode; // Cash / UPI / Cheque / Other
  final String? chequeNumber;
  final String? bankName;
  final String? pan;
  final String? purpose;
  final DateTime? createdAt;
  final bool isOpen; // Whether donation collection is open

  Map<String, Object?> toMap() {
    return {
      'donorName': donorName,
      'address': address,
      'mobileNumber': mobileNumber,
      'date': date.toIso8601String(),
      'amount': amount,
      'paymentMode': paymentMode,
      'chequeNumber': chequeNumber,
      'bankName': bankName,
      'pan': pan,
      'purpose': purpose,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'isOpen': isOpen,
    };
  }

  static Donation fromMap(String id, Map<String, Object?> data) {
    return Donation(
      id: id,
      donorName: (data['donorName'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      mobileNumber: (data['mobileNumber'] as String?) ?? '',
      date: DateTime.tryParse((data['date'] as String?) ?? '') ?? DateTime.now(),
      amount: (data['amount'] as num?) ?? 0,
      paymentMode: (data['paymentMode'] as String?) ?? 'Other',
      chequeNumber: data['chequeNumber'] as String?,
      bankName: data['bankName'] as String?,
      pan: data['pan'] as String?,
      purpose: data['purpose'] as String?,
      createdAt: DateTime.tryParse((data['createdAt'] as String?) ?? ''),
      isOpen: (data['isOpen'] as bool?) ?? true,
    );
  }
}


