import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class CloudinaryUploadResult {
  CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    required this.bytes,
  });

  final String secureUrl;
  final String publicId;
  final int bytes;
}

class CloudinaryUploader {
  static const String _cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );
  static const String _signingEndpoint = String.fromEnvironment(
    'CLOUDINARY_SIGNING_ENDPOINT',
  );
  static const String _deleteEndpoint = String.fromEnvironment(
    'CLOUDINARY_DELETE_ENDPOINT',
  );

  static Future<CloudinaryUploadResult> uploadFile({
    required File file,
    required String folder,
    String? publicId,
  }) async {
    final fileBytes = await file.readAsBytes();
    final fileName = file.path.split(Platform.pathSeparator).last;
    return uploadBytes(
      bytes: fileBytes,
      fileName: fileName,
      folder: folder,
      publicId: publicId,
    );
  }

  static Future<CloudinaryUploadResult> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String folder,
    String? publicId,
  }) async {
    if (_cloudName.isEmpty) {
      throw StateError('Set CLOUDINARY_CLOUD_NAME to enable file uploads.');
    }

    final paramsToSign = <String, String>{
      'folder': folder,
      if (publicId != null && publicId.isNotEmpty) 'public_id': publicId,
    };
    final signature = await _requestSignature(paramsToSign);
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              'https://api.cloudinary.com/v1_1/$_cloudName/auto/upload',
            ),
          )
          ..fields['api_key'] = signature.apiKey
          ..fields['timestamp'] = signature.timestamp
          ..fields['signature'] = signature.signature
          ..fields['folder'] = folder;

    if (publicId != null && publicId.isNotEmpty) {
      request.fields['public_id'] = publicId;
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode != 200) {
      throw Exception('Cloudinary upload failed: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final secureUrl =
        (json['secure_url'] as String?) ?? (json['url'] as String?);
    final uploadedPublicId = json['public_id'] as String?;
    if (secureUrl == null || secureUrl.isEmpty || uploadedPublicId == null) {
      throw Exception('Cloudinary upload returned incomplete file details.');
    }

    return CloudinaryUploadResult(
      secureUrl: secureUrl,
      publicId: uploadedPublicId,
      bytes: bytes.length,
    );
  }

  static Future<_CloudinarySignature> _requestSignature(
    Map<String, String> params,
  ) async {
    if (_signingEndpoint.isEmpty) {
      throw StateError(
        'Set CLOUDINARY_SIGNING_ENDPOINT to enable file uploads.',
      );
    }

    final response = await http.post(
      Uri.parse(_signingEndpoint),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(params),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Cloudinary signing request failed: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final apiKey = json['api_key'] as String?;
    final timestamp = json['timestamp']?.toString();
    final signature = json['signature'] as String?;
    if (apiKey == null ||
        apiKey.isEmpty ||
        timestamp == null ||
        timestamp.isEmpty ||
        signature == null ||
        signature.isEmpty) {
      throw Exception('Cloudinary signing service returned incomplete data.');
    }
    return _CloudinarySignature(
      apiKey: apiKey,
      timestamp: timestamp,
      signature: signature,
    );
  }
}

class _CloudinarySignature {
  const _CloudinarySignature({
    required this.apiKey,
    required this.timestamp,
    required this.signature,
  });

  final String apiKey;
  final String timestamp;
  final String signature;
}

extension CloudinaryDeletion on CloudinaryUploader {
  static Future<void> deleteByPublicId(String publicId) async {
    if (CloudinaryUploader._deleteEndpoint.isEmpty) {
      throw StateError(
        'Set CLOUDINARY_DELETE_ENDPOINT to enable attachment deletion.',
      );
    }
    if (publicId.isEmpty) {
      throw ArgumentError.value(publicId, 'publicId', 'Must not be empty.');
    }

    final response = await http.post(
      Uri.parse(CloudinaryUploader._deleteEndpoint),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'public_id': publicId}),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloudinary delete failed: ${response.statusCode}');
    }
  }
}
