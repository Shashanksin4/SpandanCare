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

  static String _normalizeNumber(String raw, {String defaultCountryCode = '91'}) {
    // Keep only digits and '+'
    String t = raw.trim();
    // Remove spaces, hyphens, parentheses
    t = t.replaceAll(RegExp(r'[^0-9+]+'), '');
    // Convert 00xx... to +xx...
    if (t.startsWith('00')) t = '+${t.substring(2)}';
    // If there is no leading plus, try to infer country code
    if (!t.startsWith('+')) {
      // If it's a plain 10-digit Indian-style number, prefix +91 by default
      final onlyDigits = t.replaceAll(RegExp(r'\D'), '');
      if (onlyDigits.length == 10) {
        t = '+$defaultCountryCode$onlyDigits';
      } else {
        t = '+$onlyDigits';
      }
    }
    return t;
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
    // Prefer native whatsapp:// scheme; fall back to wa.me on failure
    final native = Uri.parse('whatsapp://send?phone=$number&text=${Uri.encodeComponent(message)}');
    final web = Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(native)) {
      await launchUrl(native, mode: LaunchMode.externalApplication);
      return;
    }
    if (await canLaunchUrl(web)) {
      await launchUrl(web, mode: LaunchMode.externalApplication);
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp is not available on this device')),
      );
    }
  }
}


