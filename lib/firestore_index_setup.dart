import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreIndexSetup {
  static Future<void> createPrescriptionIndex() async {
    try {
      // This will trigger Firestore to suggest creating the required index
      // when the query is first executed
      final query = FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: 'dummy_id')
          .orderBy('datePrescribed', descending: true)
          .limit(1);

      // Execute the query to trigger index suggestion
      await query.get();

      print('Index creation triggered. Check Firebase Console for index suggestions.');
    } catch (e) {
      if (e.toString().contains('index')) {
        print('Index required. The error message will contain the index creation link.');
        print('Error: $e');
      } else {
        print('Other error: $e');
      }
    }
  }

  static Future<void> createReportIndex() async {
    try {
      // This will trigger Firestore to suggest creating the required index
      // when the query is first executed
      final query = FirebaseFirestore.instance
          .collection('reports')
          .where('patientId', isEqualTo: 'dummy_id')
          .orderBy('dateGenerated', descending: true)
          .limit(1);

      // Execute the query to trigger index suggestion
      await query.get();

      print('Index creation triggered. Check Firebase Console for index suggestions.');
    } catch (e) {
      if (e.toString().contains('index')) {
        print('Index required. The error message will contain the index creation link.');
        print('Error: $e');
      } else {
        print('Other error: $e');
      }
    }
  }
}
