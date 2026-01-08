import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

class FileUploadHelper {
  static Future<FileUploadResult?> pickFile({
    required List<String> allowedExtensions,
    required String patientId,
    required String collectionType,
    required int maxFileSizeMB,
  }) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        // Try to get file path first
        if (file.path != null && file.path!.isNotEmpty) {
          final fileObj = File(file.path!);
          return await _processFileFromPath(fileObj, file.name, patientId, collectionType, maxFileSizeMB);
        }
        // Fallback to bytes if path is not available
        else if (file.bytes != null) {
          return await _processFileFromBytes(file.bytes!, file.name, patientId, collectionType, maxFileSizeMB);
        }
        else {
          throw Exception('Unable to access file data');
        }
      }
      return null;
    } catch (e) {
      throw Exception('Error picking file: $e');
    }
  }

  static Future<FileUploadResult?> pickImage({
    required String patientId,
    required String collectionType,
    required int maxFileSizeMB,
  }) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        // Try to get file path first
        if (image.path.isNotEmpty) {
          final file = File(image.path);
          return await _processFileFromPath(file, image.name, patientId, collectionType, maxFileSizeMB);
        }
        // Fallback to bytes
        else {
          final bytes = await image.readAsBytes();
          return await _processFileFromBytes(bytes, image.name, patientId, collectionType, maxFileSizeMB);
        }
      }
      return null;
    } catch (e) {
      throw Exception('Error picking image: $e');
    }
  }

  static Future<FileUploadResult> _processFileFromPath(
      File file,
      String fileName,
      String patientId,
      String collectionType,
      int maxFileSizeMB
      ) async {
    // Check file size
    final fileSize = await file.length();
    if (fileSize > maxFileSizeMB * 1024 * 1024) {
      throw Exception('File size must be less than ${maxFileSizeMB}MB');
    }

    // Validate file type
    final fileExtension = fileName.toLowerCase().split('.').last;
    if (!_isValidFileType(fileExtension)) {
      throw Exception('Invalid file type. Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed');
    }

    // Upload to Firebase Storage
    final storageRef = FirebaseStorage.instance.ref()
        .child('$collectionType/$patientId/${DateTime.now().millisecondsSinceEpoch}_$fileName');
    final uploadTask = storageRef.putFile(file);
    final snapshot = await uploadTask;
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return FileUploadResult(
      fileName: fileName,
      fileUrl: downloadUrl,
      fileType: _getFileType(fileExtension),
      fileSize: fileSize,
    );
  }

  static Future<FileUploadResult> _processFileFromBytes(
      Uint8List bytes,
      String fileName,
      String patientId,
      String collectionType,
      int maxFileSizeMB
      ) async {
    // Check file size
    final fileSize = bytes.length;
    if (fileSize > maxFileSizeMB * 1024 * 1024) {
      throw Exception('File size must be less than ${maxFileSizeMB}MB');
    }

    // Validate file type
    final fileExtension = fileName.toLowerCase().split('.').last;
    if (!_isValidFileType(fileExtension)) {
      throw Exception('Invalid file type. Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed');
    }

    // Upload to Firebase Storage
    final storageRef = FirebaseStorage.instance.ref()
        .child('$collectionType/$patientId/${DateTime.now().millisecondsSinceEpoch}_$fileName');
    final uploadTask = storageRef.putData(bytes);
    final snapshot = await uploadTask;
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return FileUploadResult(
      fileName: fileName,
      fileUrl: downloadUrl,
      fileType: _getFileType(fileExtension),
      fileSize: fileSize,
    );
  }

  static bool _isValidFileType(String extension) {
    return ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'gif'].contains(extension);
  }

  static String _getFileType(String extension) {
    if (['pdf', 'doc', 'docx'].contains(extension)) {
      return extension;
    }
    return 'image';
  }
}

class FileUploadResult {
  final String fileName;
  final String fileUrl;
  final String fileType;
  final int fileSize;

  FileUploadResult({
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.fileSize,
  });
}
