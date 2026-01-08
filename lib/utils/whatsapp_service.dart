import 'dart:convert';
import 'package:http/http.dart' as http;

class WhatsAppService {
  // WARNING: Do NOT hardcode real tokens in production apps. Use a secure backend.
  // Configure these with your WhatsApp Business Cloud API credentials
  static const String _phoneNumberId = 'YOUR_PHONE_NUMBER_ID';
  static const String _accessToken = 'YOUR_PERMANENT_ACCESS_TOKEN';
  static const String _defaultCountryCode = '91'; // e.g., India. Change as needed.

  static String _formatE164(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      // strip leading zero
      final noZero = digits.replaceFirst(RegExp(r'^0+'), '');
      return '+$_defaultCountryCode$noZero';
    }
    if (digits.length <= 12 && !digits.startsWith('0') && !digits.startsWith(_defaultCountryCode)) {
      return '+$_defaultCountryCode$digits';
    }
    return digits.startsWith('+') ? digits : '+$digits';
  }

  static Future<void> sendText({required String to, required String text}) async {
    await _send({
      'messaging_product': 'whatsapp',
      'to': _formatE164(to),
      'type': 'text',
      'text': { 'preview_url': true, 'body': text },
    });
  }

  static Future<void> sendImage({required String to, required String link, String? caption}) async {
    await _send({
      'messaging_product': 'whatsapp',
      'to': _formatE164(to),
      'type': 'image',
      'image': { 'link': link, if (caption != null && caption.isNotEmpty) 'caption': caption },
    });
  }

  static Future<void> sendVideo({required String to, required String link, String? caption}) async {
    await _send({
      'messaging_product': 'whatsapp',
      'to': _formatE164(to),
      'type': 'video',
      'video': { 'link': link, if (caption != null && caption.isNotEmpty) 'caption': caption },
    });
  }

  static Future<void> sendDocument({required String to, required String link, String? filename, String? caption}) async {
    await _send({
      'messaging_product': 'whatsapp',
      'to': _formatE164(to),
      'type': 'document',
      'document': { 'link': link, if (filename != null) 'filename': filename, if (caption != null && caption.isNotEmpty) 'caption': caption },
    });
  }

  static Future<void> _send(Map<String, dynamic> payload) async {
    final uri = Uri.parse('https://graph.facebook.com/v20.0/$_phoneNumberId/messages');
    final resp = await http.post(
      uri,
      headers: {
        'Authorization': 'Bearer $_accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('WhatsApp API error ${resp.statusCode}: ${resp.body}');
    }
  }
}


