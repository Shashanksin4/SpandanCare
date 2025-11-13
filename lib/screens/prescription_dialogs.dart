import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'dart:typed_data';
import '../models/prescription.dart';
import '../models/report.dart';
import '../utils/robust_file_picker.dart';
import '../utils/cloudinary_uploader.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/whatsapp_sender.dart';

class PrescriptionDetailsDialog extends StatelessWidget {
  const PrescriptionDetailsDialog({super.key, required this.prescription});
  final Prescription prescription;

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Prescription Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Send to Family via WhatsApp',
                      onPressed: () async {
                        final urls = (prescription.attachments ?? [])
                            .map((a) => a.fileUrl)
                            .take(10)
                            .join('\n');
                        final meds = prescription.medications
                            .map(
                              (m) =>
                                  '- ${m.name} ${m.dosage} ${m.frequency} ${m.duration}',
                            )
                            .join('\n');
                        final msg =
                            'Prescription ${prescription.datePrescribed.day}/${prescription.datePrescribed.month}/${prescription.datePrescribed.year}\nMedications:\n$meds${urls.isEmpty ? '' : '\n\nAttachments:\n$urls'}';
                        await WhatsAppSender.sendMessageToFamily(
                          context: context,
                          patientId: prescription.patientId,
                          message: msg,
                        );
                      },
                      icon: Icon(Icons.send, color: Colors.green),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date Prescribed: ${prescription.datePrescribed.day}/${prescription.datePrescribed.month}/${prescription.datePrescribed.year}',
                    ),
                    const SizedBox(height: 8),
                    Text('Instructions: ${prescription.instructions}'),
                    if (prescription.notes != null) ...[
                      const SizedBox(height: 8),
                      Text('Notes: ${prescription.notes}'),
                    ],
                    if (prescription.followUpDate != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Follow-up Date: ${prescription.followUpDate!.day}/${prescription.followUpDate!.month}/${prescription.followUpDate!.year}',
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Medications:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 20,
                          headingRowColor: WidgetStateProperty.all(
                            Colors.grey[100],
                          ),
                          columns: const [
                            DataColumn(
                              label: Text(
                                'Medicine',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'Dosage',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'Frequency',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            DataColumn(
                              label: Text(
                                'Duration',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                          rows: prescription.medications
                              .map(
                                (med) => DataRow(
                                  cells: [
                                    DataCell(Text(med.name)),
                                    DataCell(Text(med.dosage)),
                                    DataCell(Text(med.frequency)),
                                    DataCell(Text(med.duration)),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    if (prescription.attachments?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Attachments:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ...prescription.attachments!.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final attachment = entry.value;
                        return Card(
                          child: ListTile(
                            leading: Icon(_getFileIcon(attachment.fileType)),
                            title: Text(attachment.fileName),
                            subtitle: Text(
                              '${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}',
                              softWrap: true,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.open_in_new),
                                  onPressed: () => _downloadFile(
                                    attachment.fileUrl,
                                    attachment.fileName,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () async {
                                    final nameCtrl = TextEditingController(
                                      text: attachment.fileName,
                                    );
                                    final newName = await showDialog<String>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Rename Attachment'),
                                        content: TextField(
                                          controller: nameCtrl,
                                          decoration: const InputDecoration(
                                            labelText: 'File name',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Cancel'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () => Navigator.pop(
                                              ctx,
                                              nameCtrl.text.trim(),
                                            ),
                                            child: const Text('Save'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (newName != null && newName.isNotEmpty) {
                                      final updated =
                                          List<PrescriptionAttachment>.from(
                                            prescription.attachments!,
                                          );
                                      updated[idx] = PrescriptionAttachment(
                                        fileName: newName,
                                        fileUrl: attachment.fileUrl,
                                        fileType: attachment.fileType,
                                        uploadedAt: attachment.uploadedAt,
                                        fileSize: attachment.fileSize,
                                        cloudinaryPublicId:
                                            attachment.cloudinaryPublicId,
                                      );
                                      await FirebaseFirestore.instance
                                          .collection('prescriptions')
                                          .doc(prescription.prescriptionId)
                                          .update({
                                            'attachments': updated
                                                .map((a) => a.toMap())
                                                .toList(),
                                          });
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Attachment updated'),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () async {
                                    try {
                                      if ((attachment.cloudinaryPublicId ?? '')
                                          .isNotEmpty) {
                                        await CloudinaryDeletion.deleteByPublicId(
                                          attachment.cloudinaryPublicId!,
                                        );
                                      }
                                    } catch (_) {}
                                    final updated =
                                        List<PrescriptionAttachment>.from(
                                          prescription.attachments!,
                                        );
                                    updated.removeAt(idx);
                                    await FirebaseFirestore.instance
                                        .collection('prescriptions')
                                        .doc(prescription.prescriptionId)
                                        .update({
                                          'attachments': updated
                                              .map((a) => a.toMap())
                                              .toList(),
                                        });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Attachment deleted'),
                                      ),
                                    );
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

  void _downloadFile(String url, String fileName) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await OpenFile.open(url);
      }
    } catch (e) {}
  }
}

class AddPrescriptionDialog extends StatefulWidget {
  const AddPrescriptionDialog({super.key, required this.patientId});
  final String patientId;

  @override
  State<AddPrescriptionDialog> createState() => _AddPrescriptionDialogState();
}

class _AddPrescriptionDialogState extends State<AddPrescriptionDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _instructions = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _doctorId = TextEditingController();
  DateTime _datePrescribed = DateTime.now();
  DateTime? _followUpDate;
  final List<Map<String, String>> _medications = [];
  final List<PrescriptionAttachment> _attachments = [];
  bool _isLoading = false;
  bool _isUploading = false;
  double? _uploadProgress;

  CollectionReference<Map<String, Object?>> get _prescriptions =>
      FirebaseFirestore.instance.collection('prescriptions');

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
                const Text(
                  'Add Prescription',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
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
                      TextFormField(
                        controller: _doctorId,
                        decoration: const InputDecoration(
                          labelText: 'Doctor Name',
                        ),
                        validator: (value) =>
                            value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _instructions,
                        decoration: const InputDecoration(
                          labelText: 'Instructions',
                        ),
                        maxLines: 3,
                        validator: (value) =>
                            value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notes,
                        decoration: const InputDecoration(
                          labelText: 'Notes (Optional)',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ListTile(
                              title: Text(
                                'Date Prescribed: ${_datePrescribed.day}/${_datePrescribed.month}/${_datePrescribed.year}',
                              ),
                              trailing: const Icon(Icons.calendar_today),
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _datePrescribed,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (date != null) {
                                  setState(() => _datePrescribed = date);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ListTile(
                              title: Text(
                                _followUpDate == null
                                    ? 'Follow-up Date (Optional)'
                                    : 'Follow-up: ${_followUpDate!.day}/${_followUpDate!.month}/${_followUpDate!.year}',
                              ),
                              trailing: const Icon(Icons.calendar_today),
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      _followUpDate ??
                                      DateTime.now().add(
                                        const Duration(days: 7),
                                      ),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
                                );
                                if (date != null) {
                                  setState(() => _followUpDate = date);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Medications:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: _addMedication,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      ..._medications.asMap().entries.map(
                        (entry) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              children: [
                                Text(
                                  'Medication ${entry.key + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'Name',
                                  ),
                                  initialValue: entry.value['name'] ?? '',
                                  onChanged: (value) =>
                                      entry.value['name'] = value,
                                ),
                                TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'Dosage',
                                  ),
                                  initialValue: entry.value['dosage'] ?? '',
                                  onChanged: (value) =>
                                      entry.value['dosage'] = value,
                                ),
                                DropdownButtonFormField<String>(
                                  initialValue:
                                      entry.value['frequency'] ?? 'Once daily',
                                  decoration: const InputDecoration(
                                    labelText: 'Frequency',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Once daily',
                                      child: Text('Once daily'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Four times daily',
                                      child: Text('Four times daily'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Every 8 hours',
                                      child: Text('Every 8 hours'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Every 12 hours',
                                      child: Text('Every 12 hours'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'As needed',
                                      child: Text('As needed'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Before meals',
                                      child: Text('Before meals'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'After meals',
                                      child: Text('After meals'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'With food',
                                      child: Text('With food'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'On empty stomach',
                                      child: Text('On empty stomach'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'At bedtime',
                                      child: Text('At bedtime'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      entry.value['frequency'] =
                                          value ?? 'Once daily';
                                    });
                                  },
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: entry.value['meal'] ?? 'None',
                                  decoration: const InputDecoration(
                                    labelText: 'Meal (optional)',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'None',
                                      child: Text('None'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Breakfast',
                                      child: Text('Breakfast'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Lunch',
                                      child: Text('Lunch'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Dinner',
                                      child: Text('Dinner'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      entry.value['meal'] = value ?? 'None';
                                    });
                                  },
                                ),
                                TextFormField(
                                  decoration: const InputDecoration(
                                    labelText: 'Duration (e.g., 7 days)',
                                  ),
                                  initialValue: entry.value['duration'] ?? '',
                                  onChanged: (value) =>
                                      entry.value['duration'] = value,
                                ),
                                IconButton(
                                  onPressed: () => setState(
                                    () => _medications.removeAt(entry.key),
                                  ),
                                  icon: const Icon(Icons.delete),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Attachments:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Files: ${_attachments.where((att) => att.fileType == 'pdf' || att.fileType == 'doc').length}/2 • Images: ${_attachments.where((att) => att.fileType == 'image').length}/2',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed:
                                    _attachments
                                            .where(
                                              (att) =>
                                                  att.fileType == 'pdf' ||
                                                  att.fileType == 'doc',
                                            )
                                            .length >=
                                        2
                                    ? null
                                    : _pickFile,
                                icon: const Icon(Icons.attach_file),
                                tooltip:
                                    'Pick File (PDF/DOC, max 2, 10MB each)',
                              ),
                              IconButton(
                                onPressed:
                                    _attachments
                                            .where(
                                              (att) => att.fileType == 'image',
                                            )
                                            .length >=
                                        2
                                    ? null
                                    : _pickImage,
                                icon: const Icon(Icons.image),
                                tooltip: 'Pick Image (max 2, 5MB each)',
                              ),
                              IconButton(
                                onPressed:
                                    _attachments
                                            .where(
                                              (att) => att.fileType == 'image',
                                            )
                                            .length >=
                                        2
                                    ? null
                                    : _captureImage,
                                icon: const Icon(Icons.camera_alt),
                                tooltip: 'Capture Image (Camera)',
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (_attachments.isNotEmpty)
                        ..._attachments.asMap().entries.map((entry) {
                          final attachment = entry.value;
                          return Card(
                            key: ValueKey(
                              '${attachment.fileName}_${entry.key}',
                            ),
                            child: ListTile(
                              leading: Icon(_getFileIcon(attachment.fileType)),
                              title: Text(attachment.fileName),
                              subtitle: Text(
                                '${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.open_in_new),
                                    onPressed: () async {
                                      final uri = Uri.parse(attachment.fileUrl);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    onPressed: () async {
                                      final controller = TextEditingController(
                                        text: attachment.fileName,
                                      );
                                      final result = await showDialog<String>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text(
                                            'Rename Attachment',
                                          ),
                                          content: TextField(
                                            controller: controller,
                                            decoration: const InputDecoration(
                                              labelText: 'File name',
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () => Navigator.pop(
                                                ctx,
                                                controller.text.trim(),
                                              ),
                                              child: const Text('Save'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (result != null && result.isNotEmpty) {
                                        setState(() {
                                          _attachments[entry
                                              .key] = PrescriptionAttachment(
                                            fileName: result,
                                            fileUrl: attachment.fileUrl,
                                            fileType: attachment.fileType,
                                            uploadedAt: attachment.uploadedAt,
                                            fileSize: attachment.fileSize,
                                            cloudinaryPublicId:
                                                attachment.cloudinaryPublicId,
                                          );
                                        });
                                      }
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      try {
                                        if ((attachment.cloudinaryPublicId ??
                                                '')
                                            .isNotEmpty) {
                                          await CloudinaryDeletion.deleteByPublicId(
                                            attachment.cloudinaryPublicId!,
                                          );
                                        }
                                      } catch (_) {}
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
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 12,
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
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _savePrescription,
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _addMedication() {
    setState(() {
      _medications.add({
        'name': '',
        'dosage': '',
        'frequency': 'Once daily',
        'meal': 'None',
        'duration': '',
      });
    });
  }

  void _pickFile() async {
    // Check file count limit
    if (_attachments
            .where((att) => att.fileType == 'pdf' || att.fileType == 'doc')
            .length >=
        2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 2 files allowed (PDF or DOC)')),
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
        if (!RobustFilePicker.isValidFileType(fileName, [
          'pdf',
          'doc',
          'docx',
        ])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select a PDF, DOC, or DOCX file'),
            ),
          );
          return;
        }

        // Get file bytes
        final bytes = await RobustFilePicker.getFileBytes(file);

        // Validate file size (10MB for PDFs)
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
      }
    }
  }

  void _pickImage() async {
    // Check image count limit
    if (_attachments.where((att) => att.fileType == 'image').length >= 2) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Maximum 2 images allowed')));
      return;
    }

    try {
      final image = await RobustFilePicker.pickImage();

      if (image != null) {
        final fileName = RobustFilePicker.getFileName(image);

        // Validate file type
        if (!RobustFilePicker.isValidFileType(fileName, [
          'jpg',
          'jpeg',
          'png',
          'gif',
        ])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select a JPG, PNG, or GIF image'),
            ),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  void _captureImage() async {
    if (_attachments.where((att) => att.fileType == 'image').length >= 2) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Maximum 2 images allowed')));
      return;
    }
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        final fileName = photo.name;
        if (!RobustFilePicker.isValidFileType(fileName, [
          'jpg',
          'jpeg',
          'png',
          'gif',
        ])) {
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error capturing image: $e')));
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

  Future<void> _uploadFile(
    File file,
    String fileName, {
    bool retried = false,
  }) async {
    try {
      setState(() {
        _isUploading = true;
        _uploadProgress = null;
      });
      // Check file size (10MB limit)
      final fileSize = await file.length();
      if (fileSize > 10 * 1024 * 1024) {
        // 10MB in bytes
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File size must be less than 10MB')),
        );
        return;
      }

      // Validate file type
      final fileExtension = fileName.toLowerCase().split('.').last;
      if (![
        'pdf',
        'doc',
        'docx',
        'jpg',
        'jpeg',
        'png',
        'gif',
      ].contains(fileExtension)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed',
            ),
          ),
        );
        return;
      }

      final ext = fileName.toLowerCase().split('.').last;
      final result = await CloudinaryUploader.uploadFile(
        file: file,
        folder: 'prescriptions/${widget.patientId}',
        publicId: '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      final downloadUrl = result.secureUrl;

      setState(() {
        _attachments.add(
          PrescriptionAttachment(
            fileName: fileName,
            fileUrl: downloadUrl,
            fileType: _getFileTypeFromExtension(fileExtension),
            uploadedAt: DateTime.now(),
            fileSize: fileSize,
            cloudinaryPublicId: result.publicId,
          ),
        );
      });

      print(
        'DEBUG: File uploaded successfully. Attachments count: ${_attachments.length}',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File uploaded successfully')),
      );
    } catch (e) {
      if (!retried) {
        final retryName =
            'retry_${DateTime.now().millisecondsSinceEpoch}_$fileName';
        await _uploadFile(file, retryName, retried: true);
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error uploading file: $e')));
    } finally {
      if (mounted)
        setState(() {
          _isUploading = false;
          _uploadProgress = null;
        });
    }
  }

  Future<void> _uploadFileFromBytes(
    Uint8List bytes,
    String fileName, {
    bool retried = false,
  }) async {
    try {
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Selected file is empty')));
        return;
      }
      setState(() {
        _isUploading = true;
        _uploadProgress = null;
      });
      final fileSize = bytes.length;
      final fileExtension = fileName.toLowerCase().split('.').last;

      // Different size limits based on file type
      final bool isPdf = ['pdf', 'doc', 'docx'].contains(fileExtension);
      final maxSizeMB = isPdf ? 10 : 5;

      if (fileSize > maxSizeMB * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File size must be less than ${maxSizeMB}MB'),
            ),
          );
        }
        return;
      }

      // Validate file type
      if (![
        'pdf',
        'doc',
        'docx',
        'jpg',
        'jpeg',
        'png',
        'gif',
      ].contains(fileExtension)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed',
              ),
            ),
          );
        }
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Uploading file...'),
            duration: Duration(seconds: 2),
          ),
        );
      }

      final result = await CloudinaryUploader.uploadBytes(
        bytes: bytes,
        fileName: fileName,
        folder: 'prescriptions/${widget.patientId}',
        publicId: '${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );
      final downloadUrl = result.secureUrl;

      if (mounted) {
        // Add to attachments immediately
        final newAttachment = PrescriptionAttachment(
          fileName: fileName,
          fileUrl: downloadUrl,
          fileType: _getFileTypeFromExtension(fileExtension),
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
        final retryName =
            'retry_${DateTime.now().millisecondsSinceEpoch}_$fileName';
        await _uploadFileFromBytes(bytes, retryName, retried: true);
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error uploading file: $e')));
      }
    } finally {
      if (mounted)
        setState(() {
          _isUploading = false;
          _uploadProgress = null;
        });
    }
  }

  Future<void> _savePrescription() async {
    if (!_formKey.currentState!.validate()) return;
    if (_medications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one medication')),
      );
      return;
    }

    // Validate that all medications have required fields
    for (int i = 0; i < _medications.length; i++) {
      final med = _medications[i];
      if (med['name']?.isEmpty == true ||
          med['dosage']?.isEmpty == true ||
          med['frequency']?.isEmpty == true ||
          med['duration']?.isEmpty == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please fill all fields for medication ${i + 1}'),
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final medications = _medications.map((medData) {
        final baseFreq = medData['frequency'] ?? '';
        final meal = medData['meal'] ?? 'None';
        final combinedFreq =
            ((baseFreq == 'Before meals' || baseFreq == 'After meals') &&
                meal != 'None')
            ? '$baseFreq ($meal)'
            : baseFreq;
        return Medication(
          name: medData['name'] ?? '',
          dosage: medData['dosage'] ?? '',
          frequency: combinedFreq,
          duration: medData['duration'] ?? '',
        );
      }).toList();

      final prescription = Prescription(
        patientId: widget.patientId,
        doctorId: _doctorId.text.trim(),
        medications: medications,
        instructions: _instructions.text.trim(),
        datePrescribed: _datePrescribed,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        followUpDate: _followUpDate,
        attachments: _attachments.isEmpty ? null : _attachments,
      );

      await _prescriptions.add(prescription.toMap());

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prescription saved successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving prescription: $e')));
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

  String _getFileTypeFromExtension(String extension) {
    final ext = extension.toLowerCase();
    if (['pdf', 'doc', 'docx'].contains(ext)) {
      return ext;
    } else if (['jpg', 'jpeg', 'png', 'gif'].contains(ext)) {
      return 'image';
    } else {
      return 'unknown';
    }
  }
}
