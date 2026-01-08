import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';

class RobustFilePicker {
  static Future<FilePickerResult?> pickFile({
    required List<String> allowedExtensions,
    String? dialogTitle,
  }) async {
    try {
      // Try different file picker configurations based on platform
      FilePickerResult? result;

      // First attempt: Standard file picker
      try {
        result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: allowedExtensions,
          allowMultiple: false,
          dialogTitle: dialogTitle ?? 'Select File',
        );
      } catch (e) {
        // Fallback: Try with different configuration
        result = await FilePicker.platform.pickFiles(
          type: FileType.any,
          allowMultiple: false,
          dialogTitle: dialogTitle ?? 'Select File',
        );

        // Filter by extension manually
        if (result != null && result.files.isNotEmpty) {
          final file = result.files.first;
          final extension = file.extension?.toLowerCase() ?? '';
          if (!allowedExtensions.contains(extension)) {
            throw Exception('File type not allowed. Please select a ${allowedExtensions.join(', ')} file.');
          }
        }
      }

      return result;
    } catch (e) {
      throw Exception('Error picking file: $e');
    }
  }

  static Future<XFile?> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final ImagePicker picker = ImagePicker();
      return await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } catch (e) {
      throw Exception('Error picking image: $e');
    }
  }

  static Future<Uint8List> getFileBytes(dynamic file) async {
    try {
      if (file is PlatformFile) {
        if (file.bytes != null) {
          return file.bytes!;
        } else if (file.path != null) {
          final fileObj = File(file.path!);
          return await fileObj.readAsBytes();
        } else {
          throw Exception('Unable to access file data');
        }
      } else if (file is XFile) {
        return await file.readAsBytes();
      } else if (file is File) {
        return await file.readAsBytes();
      } else {
        throw Exception('Unsupported file type');
      }
    } catch (e) {
      throw Exception('Error reading file: $e');
    }
  }

  static String getFileName(dynamic file) {
    if (file is PlatformFile) {
      return file.name;
    } else if (file is XFile) {
      return file.name;
    } else if (file is File) {
      return file.path.split('/').last;
    } else {
      return 'unknown_file';
    }
  }

  static String getFileExtension(String fileName) {
    return fileName.toLowerCase().split('.').last;
  }

  static bool isValidFileType(String fileName, List<String> allowedExtensions) {
    final extension = getFileExtension(fileName);
    return allowedExtensions.contains(extension);
  }

  static bool isValidFileSize(Uint8List bytes, int maxSizeMB) {
    return bytes.length <= maxSizeMB * 1024 * 1024;
  }
}
