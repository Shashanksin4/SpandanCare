import 'dart:io';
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
    // Remove all non-digit characters
    String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    // Remove leading zeros
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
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
    
    final encodedMessage = Uri.encodeComponent(message);
    bool success = false;
    
    // On mobile, try WhatsApp app scheme first
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        // WhatsApp app scheme - phone number should be in international format without +
        final appUri = Uri.parse('whatsapp://send?phone=$number&text=$encodedMessage');
        // Try to launch directly - canLaunchUrl may not work for custom schemes
        await launchUrl(appUri, mode: LaunchMode.externalApplication);
        success = true;
      } catch (e) {
        // If app scheme fails, try wa.me
        print('WhatsApp app scheme failed, trying wa.me: $e');
      }
    }
    
    // Fallback to wa.me (works on mobile and web, redirects to app on mobile)
    if (!success) {
      try {
        final webUri = Uri.parse('https://wa.me/$number?text=$encodedMessage');
        if (await canLaunchUrl(webUri)) {
          await launchUrl(
            webUri,
            mode: Platform.isAndroid || Platform.isIOS 
                ? LaunchMode.externalApplication 
                : LaunchMode.platformDefault,
          );
          success = true;
        } else {
          throw Exception('Cannot launch wa.me URL');
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error opening WhatsApp: $e')),
          );
        }
      }
    }
    
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open WhatsApp. Please install WhatsApp.')),
      );
    }
  }
}


