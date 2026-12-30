import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'dart:typed_data';
import '../models/report.dart';
import '../utils/robust_file_picker.dart';
import '../utils/cloudinary_uploader.dart';
import '../utils/whatsapp_service.dart';
import '../models/patient.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/whatsapp_sender.dart';

class ReportDetailsDialog extends StatelessWidget {
  const ReportDetailsDialog({super.key, required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;
    
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 40,
        vertical: isMobile ? 8 : 40,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isMobile ? screenWidth * 0.95 : screenWidth * 0.7,
          maxHeight: isMobile ? screenHeight * 0.9 : screenHeight * 0.8,
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Report Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Row(children: [
                  IconButton(
                    tooltip: 'Send to Family via WhatsApp',
                    onPressed: () async {
                      final attachments = report.attachments ?? [];
                      final urls = attachments.map((a) => a.fileUrl).take(10).join('\n');
                      final msg = 'Report: ${report.title}\nType: ${report.reportType}\nDate: ${report.dateGenerated.day}/${report.dateGenerated.month}/${report.dateGenerated.year}\n${urls.isEmpty ? '' : '\nAttachments:\n$urls'}';
                      await WhatsAppSender.sendMessageToFamily(
                        context: context,
                        patientId: report.patientId,
                        message: msg,
                      );
                    },
                    icon: Icon(Icons.send, color: Colors.green),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ]),
              ],
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Title: ${report.title}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Type: ${report.reportType}'),
                    const SizedBox(height: 8),
                    Text('Date Generated: ${report.dateGenerated.day}/${report.dateGenerated.month}/${report.dateGenerated.year}'),
                    const SizedBox(height: 16),
                    const Text('Content:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(report.content),
                    if (report.observations != null) ...[
                      const SizedBox(height: 16),
                      const Text('Observations:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(report.observations!),
                    ],
                    if (report.recommendations != null) ...[
                      const SizedBox(height: 16),
                      const Text('Recommendations:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(report.recommendations!),
                    ],
                    if (report.labValues?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      const Text('Lab Values:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ...report.labValues!.entries.map((entry) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key),
                              Text(entry.value.toString()),
                            ],
                          ),
                        ),
                      )),
                    ],
                    if (report.attachments?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      const Text('Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...report.attachments!.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final attachment = entry.value;
                        final fileType = attachment.fileType.toLowerCase();
                        final fileName = attachment.fileName.toLowerCase();
                        final isImage = fileType == 'image' || 
                            ['jpg', 'jpeg', 'png', 'gif', 'webp'].any((ext) => fileName.endsWith('.$ext'));
                        final isVideo = fileType == 'video' || 
                            ['mp4', 'avi', 'mov', 'mkv', 'webm', '3gp'].any((ext) => fileName.endsWith('.$ext'));
                        final isPdf = fileType == 'pdf' || fileName.endsWith('.pdf');
                        final isWord = ['doc', 'docx'].any((ext) => fileName.endsWith('.$ext'));
                        
                        return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(_getFileIcon(attachment.fileType)),
                          title: Text(attachment.fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(isImage ? Icons.image : isVideo ? Icons.videocam : Icons.open_in_new),
                                  tooltip: isImage ? 'View Image' : isVideo ? 'Play Video' : 'Open File',
                                  onPressed: () => _viewMedia(context, attachment.fileUrl, attachment.fileName, isImage, isVideo, isPdf, isWord),
                                ),
                                IconButton(
                                  tooltip: 'Send via WhatsApp',
                                  icon: const Icon(Icons.share),
                                  onPressed: () => _shareViaWhatsApp(context, report.patientId, attachment.fileUrl, attachment.fileName, report.title, attachment.fileType),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () async {
                                    final nameCtrl = TextEditingController(text: attachment.fileName);
                                    final descCtrl = TextEditingController(text: attachment.description ?? '');
                                    final result = await showDialog<Map<String, String>>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Edit Attachment'),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'File name')),
                                            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)')),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                          ElevatedButton(onPressed: () => Navigator.pop(ctx, { 'name': nameCtrl.text.trim(), 'desc': descCtrl.text.trim() }), child: const Text('Save')),
                                        ],
                                      ),
                                    );
                                    if (result != null && (result['name']?.isNotEmpty ?? false)) {
                                      final updated = List<ReportAttachment>.from(report.attachments!);
                                      updated[idx] = ReportAttachment(
                                        fileName: result['name']!,
                                        fileUrl: attachment.fileUrl,
                                        fileType: attachment.fileType,
                                        uploadedAt: attachment.uploadedAt,
                                        fileSize: attachment.fileSize,
                                        description: (result['desc']?.isEmpty ?? true) ? null : result['desc'],
                                        cloudinaryPublicId: attachment.cloudinaryPublicId,
                                      );
                                      await FirebaseFirestore.instance.collection('reports').doc(report.reportId).update({
                                        'attachments': updated.map((a) => a.toMap()).toList(),
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attachment updated')));
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () async {
                                    try {
                                      if ((attachment.cloudinaryPublicId ?? '').isNotEmpty) {
                                        await CloudinaryDeletion.deleteByPublicId(attachment.cloudinaryPublicId!);
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to delete attachment: $e')),
                                        );
                                      }
                                      return;
                                    }
                                    final updated = List<ReportAttachment>.from(report.attachments!);
                                    updated.removeAt(idx);
                                    await FirebaseFirestore.instance.collection('reports').doc(report.reportId).update({
                                      'attachments': updated.map((a) => a.toMap()).toList(),
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attachment deleted')));
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getFileIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'image':
        return Icons.image;
      default:
        return Icons.attach_file;
    }
  }

  String _formatFileSize(int? size) {
    if (size == null) return 'Unknown size';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _viewMedia(BuildContext context, String url, String fileName, bool isImage, bool isVideo, bool isPdf, bool isWord) async {
    if (isImage) {
      // Show image in full-screen viewer
      _viewImage(context, url, fileName);
    } else if (isVideo) {
      // Open video in external player
      try {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          throw Exception('Cannot open video URL');
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error opening video: $e')),
          );
        }
      }
    } else {
      // For PDFs, Word docs, and other files - open in external browser
      try {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          // Use platformDefault mode which will open in browser on mobile
          await launchUrl(
            uri,
            mode: LaunchMode.platformDefault,
          );
        } else {
          throw Exception('Cannot open file URL');
        }
      } catch (e) {
        // Fallback: try external application mode
        try {
          final uri = Uri.parse(url);
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (e2) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error opening file: ${e2.toString()}')),
            );
          }
        }
      }
    }
  }

  void _viewImage(BuildContext context, String imageUrl, String fileName) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(0),
        child: SizedBox(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          child: Stack(
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Center(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image, color: Colors.white, size: 64),
                            SizedBox(height: 16),
                            Text('Failed to load image', style: TextStyle(color: Colors.white)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Positioned(
                bottom: 40,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    fileName,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareViaWhatsApp(BuildContext context, String patientId, String fileUrl, String fileName, String caption, String fileType) async {
    try {
      final snap = await FirebaseFirestore.instance.collection('patients').doc(patientId).get();
      final patient = Patient.fromMap(snap.id, snap.data() ?? {});
      final to = patient.familyMobile ?? patient.telephoneNo;
      if ((to ?? '').isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Family mobile number not set')),
          );
        }
        return;
      }

      final normalizedNumber = _normalizePhoneNumber(to!);
      final message = '$caption\n\n$fileUrl';
      final encodedMessage = Uri.encodeComponent(message);
      bool success = false;
      
      // On mobile, try WhatsApp app scheme first
      if (Platform.isAndroid || Platform.isIOS) {
        try {
          final appUri = Uri.parse('whatsapp://send?phone=$normalizedNumber&text=$encodedMessage');
          // Try to launch directly - canLaunchUrl may not work for custom schemes
          await launchUrl(appUri, mode: LaunchMode.externalApplication);
          success = true;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Opening WhatsApp...')),
            );
          }
        } catch (e) {
          // If app scheme fails, try wa.me
          print('WhatsApp app scheme failed, trying wa.me: $e');
        }
      }
      
      // Fallback to wa.me (works on mobile and web, redirects to app on mobile)
      if (!success) {
        try {
          final webUri = Uri.parse('https://wa.me/$normalizedNumber?text=$encodedMessage');
          if (await canLaunchUrl(webUri)) {
            await launchUrl(
              webUri,
              mode: Platform.isAndroid || Platform.isIOS 
                  ? LaunchMode.externalApplication 
                  : LaunchMode.platformDefault,
            );
            success = true;
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Opening WhatsApp...')),
              );
            }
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
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('WhatsApp send failed: $e')),
        );
      }
    }
  }

  String _normalizePhoneNumber(String raw) {
    // Remove all non-digit characters
    String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    // Remove leading zeros
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    return digits;
  }
}

class AddReportDialog extends StatefulWidget {
  const AddReportDialog({super.key, required this.patientId});
  final String patientId;

  @override
  State<AddReportDialog> createState() => _AddReportDialogState();
}

class _AddReportDialogState extends State<AddReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _doctorId = TextEditingController();
  final TextEditingController _customTypeController = TextEditingController();
  String _reportType = 'Lab Report';
  DateTime _dateGenerated = DateTime.now();
  final List<ReportAttachment> _attachments = [];
  bool _isLoading = false;
  bool _isUploading = false;
  double? _uploadProgress; // 0.0 - 1.0

  List<String> _reportTypes = [
    'Lab Report',
    'X-Ray',
    'CT Scan',
    'MRI',
    'Ultrasound',
    'Blood Test',
    'Urine Test',
    'Other',
  ];

  bool get _hasPdf => _attachments.any((att) => att.fileType == 'pdf' || att.fileType == 'doc' || att.fileType == 'docx');
  int get _imageCount => _attachments.where((att) => att.fileType == 'image').length;

  CollectionReference<Map<String, Object?>> get _reports =>
      FirebaseFirestore.instance.collection('reports');
  
  CollectionReference<Map<String, Object?>> get _customTypes =>
      FirebaseFirestore.instance.collection('custom_report_types');

  @override
  void initState() {
    super.initState();
    _loadCustomTypes();
  }

  Future<void> _loadCustomTypes() async {
    try {
      final snapshot = await _customTypes.get();
      final customTypes = snapshot.docs
          .map((doc) => doc.data()['type'] as String)
          .where((type) => type.isNotEmpty)
          .toList();
      
      if (customTypes.isNotEmpty) {
        setState(() {
          // Remove "Other" temporarily, add custom types, then add "Other" back
          _reportTypes.remove('Other');
          _reportTypes.addAll(customTypes);
          _reportTypes.add('Other');
        });
      }
    } catch (e) {
      // Ignore errors, use default types
    }
  }

  Future<void> _addCustomType(String customType) async {
    if (customType.trim().isEmpty) return;
    
    final trimmedType = customType.trim();
    
    // Check if type already exists
    if (_reportTypes.contains(trimmedType)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report type "$trimmedType" already exists')),
      );
      return;
    }

    try {
      // Add to Firestore
      await _customTypes.add({
        'type': trimmedType,
        'createdAt': DateTime.now().toIso8601String(),
      });

      // Update local list
      setState(() {
        _reportTypes.remove('Other');
        _reportTypes.add(trimmedType);
        _reportTypes.add('Other');
        _reportType = trimmedType;
        _customTypeController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report type "$trimmedType" added successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error adding custom type: $e')),
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _doctorId.dispose();
    _customTypeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;
    
    return Dialog(
      child: Container(
        width: isMobile ? screenWidth * 0.95 : screenWidth * 0.7,
        height: isMobile ? screenHeight * 0.9 : screenHeight * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Add Report', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _reportType,
                        decoration: const InputDecoration(labelText: 'Report Type'),
                        items: _reportTypes.map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        )).toList(),
                        onChanged: (value) => setState(() {
                          _reportType = value!;
                          if (value != 'Other') {
                            _customTypeController.clear();
                          }
                        }),
                      ),
                      if (_reportType == 'Other') ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _customTypeController,
                                decoration: const InputDecoration(
                                  labelText: 'Enter Custom Report Type',
                                  hintText: 'e.g., ECG, Echo, etc.',
                                ),
                                validator: (value) {
                                  if (_reportType == 'Other' && (value?.isEmpty ?? true)) {
                                    return 'Please enter a custom report type';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.add),
                              tooltip: 'Add Custom Type',
                              onPressed: () {
                                if (_customTypeController.text.trim().isNotEmpty) {
                                  _addCustomType(_customTypeController.text);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please enter a report type')),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _doctorId,
                        decoration: const InputDecoration(labelText: 'Doctor Name'),
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        title: Text('Date Generated: ${_dateGenerated.day}/${_dateGenerated.month}/${_dateGenerated.year}'),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _dateGenerated,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _dateGenerated = date);
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Upload Documents',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _hasPdf 
                                ? 'PDF/DOC uploaded. No images allowed.'
                                : 'Maximum 5 images allowed (5MB each)',
                              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Files:', style: TextStyle(fontWeight: FontWeight.bold)),
                              if (_hasPdf)
                                Text('PDF: 1/1', style: TextStyle(fontSize: 12, color: Colors.blue[700]))
                              else
                                Text('Images: $_imageCount/5', style: TextStyle(fontSize: 12, color: Colors.blue[700])),
                            ],
                          ),
                          Row(
                            children: [
                              if (!_hasPdf) ...[
                                IconButton(
                                  onPressed: _imageCount >= 5 ? null : _pickImage,
                                  icon: const Icon(Icons.image),
                                  tooltip: 'Pick Image (max 5, 5MB each)',
                                ),
                                IconButton(
                                  onPressed: _imageCount >= 5 ? null : _captureImage,
                                  icon: const Icon(Icons.camera_alt),
                                  tooltip: 'Capture Image (Camera)',
                                ),
                              ],
                              if (_imageCount == 0) ...[
                                IconButton(
                                  onPressed: _pickFile,
                                  icon: const Icon(Icons.attach_file),
                                  tooltip: 'Pick PDF/DOC (1 file, 10MB)',
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      if (_attachments.isNotEmpty)
                        ..._attachments.asMap().entries.map((entry) {
                          final attachment = entry.value;
                          return Card(
                            key: ValueKey('${attachment.fileName}_${entry.key}'),
                            child: ListTile(
                              leading: Icon(_getFileIcon(attachment.fileType)),
                              title: Text(attachment.fileName),
                              subtitle: Text('${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.open_in_new),
                                    onPressed: () async {
                                      final uri = Uri.parse(attachment.fileUrl);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: () async {
                                      final controller = TextEditingController(text: attachment.fileName);
                                      final descController = TextEditingController(text: attachment.description ?? '');
                                      final result = await showDialog<Map<String, String>>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Edit Attachment'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TextField(controller: controller, decoration: const InputDecoration(labelText: 'File name')), 
                                              TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description (optional)')),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                            ElevatedButton(onPressed: () => Navigator.pop(ctx, { 'name': controller.text.trim(), 'desc': descController.text.trim() }), child: const Text('Save')),
                                          ],
                                        ),
                                      );
                                      if (result != null && result['name'] != null && result['name']!.isNotEmpty) {
                                        setState(() {
                                          _attachments[entry.key] = ReportAttachment(
                                            fileName: result['name']!,
                                            fileUrl: attachment.fileUrl,
                                            fileType: attachment.fileType,
                                            uploadedAt: attachment.uploadedAt,
                                            fileSize: attachment.fileSize,
                                            description: (result['desc']?.isEmpty ?? true) ? null : result['desc'],
                                            cloudinaryPublicId: attachment.cloudinaryPublicId,
                                          );
                                        });
                                      }
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      try {
                                        if ((attachment.cloudinaryPublicId ?? '').isNotEmpty) {
                                          await CloudinaryDeletion.deleteByPublicId(attachment.cloudinaryPublicId!);
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Failed to delete attachment: $e')),
                                          );
                                        }
                                        return;
                                      }
                                  setState(() {
                                    _attachments.removeAt(entry.key);
                                  });
                                },
                                icon: const Icon(Icons.delete),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    if (_isUploading) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: _uploadProgress),
                      const SizedBox(height: 4),
                      Text(
                        _uploadProgress == null
                            ? 'Uploading...'
                            : 'Uploading ${(100 * (_uploadProgress ?? 0)).toStringAsFixed(0)}%',
                        style: TextStyle(color: Colors.grey[700], fontSize: 12),
                      ),
                    ],
                      if (_attachments.isEmpty) ...[
                        const SizedBox(height: 40),
                        Center(
                          child: Column(
                            children: [
                              Icon(Icons.upload_file, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text('No files uploaded', style: TextStyle(color: Colors.grey[600])),
                              const SizedBox(height: 8),
                              Text('Upload 1 PDF (10MB) or up to 5 images (5MB each)', 
                                style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveReport,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _pickFile() async {
    // Check if PDF already exists
    if (_hasPdf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only one PDF/DOC file allowed')),
      );
      return;
    }

    // Check if images are already uploaded
    if (_imageCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot upload PDF when images are present')),
      );
      return;
    }

    try {
      final result = await RobustFilePicker.pickFile(
        allowedExtensions: ['pdf', 'doc', 'docx'],
        dialogTitle: 'Select PDF or DOC file',
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final fileName = RobustFilePicker.getFileName(file);

        // Validate file type
        if (!RobustFilePicker.isValidFileType(fileName, ['pdf', 'doc', 'docx'])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a PDF, DOC, or DOCX file')),
          );
          return;
        }

        // Get file bytes
        final bytes = await RobustFilePicker.getFileBytes(file);

        // Validate file size
        if (!RobustFilePicker.isValidFileSize(bytes, 10)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File size must be less than 10MB')),
          );
          return;
        }

        await _uploadFileFromBytes(bytes, fileName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: $e')),
        );
      }
    }
  }

  void _pickImage() async {
    // Check if PDF already exists
    if (_hasPdf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot upload images when PDF is present')),
      );
      return;
    }

    // Check image count limit
    if (_imageCount >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 images allowed')),
      );
      return;
    }

    try {
      final image = await RobustFilePicker.pickImage();

      if (image != null) {
        final fileName = RobustFilePicker.getFileName(image);

        // Validate file type
        if (!RobustFilePicker.isValidFileType(fileName, ['jpg', 'jpeg', 'png', 'gif'])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a JPG, PNG, or GIF image')),
          );
          return;
        }

        // Get file bytes
        final bytes = await RobustFilePicker.getFileBytes(image);

        // Validate file size (5MB for images)
        if (!RobustFilePicker.isValidFileSize(bytes, 5)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image size must be less than 5MB')),
          );
          return;
        }

        await _uploadFileFromBytes(bytes, fileName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  void _captureImage() async {
    if (_hasPdf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot upload images when PDF is present')),
      );
      return;
    }
    if (_imageCount >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 images allowed')),
      );
      return;
    }
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        final fileName = photo.name;
        if (!RobustFilePicker.isValidFileType(fileName, ['jpg', 'jpeg', 'png', 'gif'])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please capture JPG, PNG, or GIF')),
          );
          return;
        }
        if (!RobustFilePicker.isValidFileSize(bytes, 5)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image size must be less than 5MB')),
          );
          return;
        }
        await _uploadFileFromBytes(bytes, fileName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error capturing image: $e')),
        );
      }
    }
  }

  String _contentTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _uploadFile(File file, String fileName, {bool retried = false}) async {
    try {
      setState(() { _isUploading = true; _uploadProgress = null; });
      // Check file size (10MB limit)
      final fileSize = await file.length();
      if (fileSize > 10 * 1024 * 1024) { // 10MB in bytes
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File size must be less than 10MB')),
        );
        return;
      }

      // Validate file type
      final fileExtension = fileName.toLowerCase().split('.').last;
      if (!['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'gif'].contains(fileExtension)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed')),
        );
        return;
      }

      final ext = fileName.toLowerCase().split('.').last;
      final cloudFolder = 'reports/${widget.patientId}';
      final result = await CloudinaryUploader.uploadFile(
        file: file,
        folder: cloudFolder,
        publicId: '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      final downloadUrl = result.secureUrl;

      setState(() {
        _attachments.add(ReportAttachment(
          fileName: fileName,
          fileUrl: downloadUrl,
          fileType: ['pdf', 'doc', 'docx'].contains(fileExtension) ? fileExtension : 'image',
          uploadedAt: DateTime.now(),
          fileSize: fileSize,
          cloudinaryPublicId: result.publicId,
        ));
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File uploaded successfully')),
      );
    } catch (e) {
      if (!retried) {
        // Retry once with a fresh path to avoid stale resumable session
        final retryName = 'retry_${DateTime.now().millisecondsSinceEpoch}_$fileName';
        await _uploadFile(file, retryName, retried: true);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading file: $e')),
      );
    } finally {
      if (mounted) setState(() { _isUploading = false; _uploadProgress = null; });
    }
  }

  Future<void> _uploadFileFromBytes(Uint8List bytes, String fileName, {bool retried = false}) async {
    try {
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected file is empty')),
        );
        return;
      }
      setState(() { _isUploading = true; _uploadProgress = null; });
      final fileSize = bytes.length;
      final fileExtension = fileName.toLowerCase().split('.').last;
      
      // Different size limits based on file type
      final bool isPdf = ['pdf', 'doc', 'docx'].contains(fileExtension);
      final maxSizeMB = isPdf ? 10 : 5;
      
      if (fileSize > maxSizeMB * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('File size must be less than ${maxSizeMB}MB')),
          );
        }
        return;
      }

      // Validate file type
      if (!['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'gif'].contains(fileExtension)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed')),
          );
        }
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Uploading file...'), duration: Duration(seconds: 2)),
        );
      }

      final result = await CloudinaryUploader.uploadBytes(
        bytes: bytes,
        fileName: fileName,
        folder: 'reports/${widget.patientId}',
        publicId: '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      final downloadUrl = result.secureUrl;

      if (mounted) {
        // Add to attachments immediately
        final newAttachment = ReportAttachment(
          fileName: fileName,
          fileUrl: downloadUrl,
          fileType: ['pdf', 'doc', 'docx'].contains(fileExtension) ? fileExtension : 'image',
          uploadedAt: DateTime.now(),
          fileSize: fileSize,
          cloudinaryPublicId: result.publicId,
        );
        
        setState(() {
          _attachments.add(newAttachment);
        });
        
        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File uploaded successfully')),
          );
        }
      }
    } catch (e) {
      if (!retried) {
        final retryName = 'retry_${DateTime.now().millisecondsSinceEpoch}_$fileName';
        await _uploadFileFromBytes(bytes, retryName, retried: true);
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading file: $e')),
        );
      }
    } finally {
      if (mounted) setState(() { _isUploading = false; _uploadProgress = null; });
    }
  }

  Future<void> _saveReport() async {
    if (!_formKey.currentState!.validate()) return;

    if (_attachments.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload at least one file (PDF or images)')),
        );
      }
      return;
    }

    // If "Other" is selected, use custom type if provided
    String reportTypeToSave = _reportType;
    if (_reportType == 'Other') {
      if (_customTypeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a custom report type')),
        );
        return;
      }
      final customType = _customTypeController.text.trim();
      
      // Add custom type if it doesn't exist
      if (!_reportTypes.contains(customType)) {
        await _addCustomType(customType);
        // After adding, the type is already set in _reportType by _addCustomType
        reportTypeToSave = customType;
      } else {
        reportTypeToSave = customType;
      }
    }

    setState(() => _isLoading = true);

    try {
      // Generate a title from report type and date if title is not provided
      final generatedTitle = '${reportTypeToSave} - ${_dateGenerated.day}/${_dateGenerated.month}/${_dateGenerated.year}';
      
      final report = Report(
        patientId: widget.patientId,
        doctorId: _doctorId.text.trim(),
        reportType: reportTypeToSave,
        title: generatedTitle,
        content: 'File-based report',
        dateGenerated: _dateGenerated,
        observations: null,
        recommendations: null,
        labValues: null,
        attachments: _attachments.isEmpty ? null : _attachments,
      );

      await _reports.add(report.toMap());

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report saved successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving report: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  IconData _getFileIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'image':
        return Icons.image;
      default:
        return Icons.attach_file;
    }
  }

  String _formatFileSize(int? size) {
    if (size == null) return 'Unknown size';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}