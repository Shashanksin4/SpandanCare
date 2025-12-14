import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppSender {
  static Future<String?> _getFamilyNumber(String patientId) async {
    try {
      final snap = await FirebaseFirestore.instance.collection('patients').doc(patientId).get();
      final num = snap.data()?['familyMobile'] as String?;
      if (num == null || num.trim().isEmpty) return null;
      return _normalizeNumber(num);
    } catch (_) {
      return null;
    }
  }

  static String _normalizeNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    return digits;
  }

  static Future<void> sendMessageToFamily({
    required BuildContext context,
    required String patientId,
    required String message,
  }) async {
    final number = await _getFamilyNumber(patientId);
    if (number == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Family mobile number not set')),
        );
      }
      return;
    }
    final uri = Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open WhatsApp')),
        );
      }
    }
  }
}


