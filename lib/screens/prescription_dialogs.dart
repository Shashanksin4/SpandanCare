import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'dart:typed_data';
import '../models/prescription.dart';
import '../models/report.dart';
import '../utils/robust_file_picker.dart';

class PrescriptionDetailsDialog extends StatelessWidget {
  const PrescriptionDetailsDialog({super.key, required this.prescription});
  final Prescription prescription;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Prescription Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Date Prescribed: ${prescription.datePrescribed.day}/${prescription.datePrescribed.month}/${prescription.datePrescribed.year}'),
                    const SizedBox(height: 8),
                    Text('Instructions: ${prescription.instructions}'),
                    if (prescription.notes != null) ...[
                      const SizedBox(height: 8),
                      Text('Notes: ${prescription.notes}'),
                    ],
                    if (prescription.followUpDate != null) ...[
                      const SizedBox(height: 8),
                      Text('Follow-up Date: ${prescription.followUpDate!.day}/${prescription.followUpDate!.month}/${prescription.followUpDate!.year}'),
                    ],
                    const SizedBox(height: 16),
                    const Text('Medications:', style: TextStyle(fontWeight: FontWeight.bold)),
                    ...prescription.medications.map((med) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Name: ${med.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('Dosage: ${med.dosage}'),
                            Text('Frequency: ${med.frequency}'),
                            Text('Duration: ${med.duration}'),
                            if (med.notes != null) Text('Notes: ${med.notes}'),
                          ],
                        ),
                      ),
                    )),
                    if (prescription.attachments?.isNotEmpty == true) ...[
                      const SizedBox(height: 16),
                      const Text('Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ...prescription.attachments!.map((attachment) => Card(
                        child: ListTile(
                          leading: Icon(_getFileIcon(attachment.fileType)),
                          title: Text(attachment.fileName),
                          subtitle: Text('${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.download),
                            onPressed: () => _downloadFile(attachment.fileUrl, attachment.fileName),
                          ),
                        ),
                      )),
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
      await OpenFile.open(url);
    } catch (e) {
      // Handle error
    }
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

  CollectionReference<Map<String, Object?>> get _prescriptions =>
      FirebaseFirestore.instance.collection('prescriptions');

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Add Prescription', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                        decoration: const InputDecoration(labelText: 'Doctor ID'),
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _instructions,
                        decoration: const InputDecoration(labelText: 'Instructions'),
                        maxLines: 3,
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notes,
                        decoration: const InputDecoration(labelText: 'Notes (Optional)'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ListTile(
                              title: Text('Date Prescribed: ${_datePrescribed.day}/${_datePrescribed.month}/${_datePrescribed.year}'),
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
                              title: Text(_followUpDate == null
                                  ? 'Follow-up Date (Optional)'
                                  : 'Follow-up: ${_followUpDate!.day}/${_followUpDate!.month}/${_followUpDate!.year}'),
                              trailing: const Icon(Icons.calendar_today),
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _followUpDate ?? DateTime.now().add(const Duration(days: 7)),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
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
                          const Text('Medications:', style: TextStyle(fontWeight: FontWeight.bold)),
                          TextButton.icon(
                            onPressed: _addMedication,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      ..._medications.asMap().entries.map((entry) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Text('Medication ${entry.key + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              TextFormField(
                                decoration: const InputDecoration(labelText: 'Name'),
                                initialValue: entry.value['name'] ?? '',
                                onChanged: (value) => entry.value['name'] = value,
                              ),
                              TextFormField(
                                decoration: const InputDecoration(labelText: 'Dosage'),
                                initialValue: entry.value['dosage'] ?? '',
                                onChanged: (value) => entry.value['dosage'] = value,
                              ),
                              TextFormField(
                                decoration: const InputDecoration(labelText: 'Frequency'),
                                initialValue: entry.value['frequency'] ?? '',
                                onChanged: (value) => entry.value['frequency'] = value,
                              ),
                              TextFormField(
                                decoration: const InputDecoration(labelText: 'Duration'),
                                initialValue: entry.value['duration'] ?? '',
                                onChanged: (value) => entry.value['duration'] = value,
                              ),
                              IconButton(
                                onPressed: () => setState(() => _medications.removeAt(entry.key)),
                                icon: const Icon(Icons.delete),
                              ),
                            ],
                          ),
                        ),
                      )),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                'Files: ${_attachments.where((att) => att.fileType == 'pdf' || att.fileType == 'doc').length}/2 • Images: ${_attachments.where((att) => att.fileType == 'image').length}/2',
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _attachments.where((att) => att.fileType == 'pdf' || att.fileType == 'doc').length >= 2 ? null : _pickFile,
                                icon: const Icon(Icons.attach_file),
                                tooltip: 'Pick File (PDF/DOC, max 2, 10MB)',
                              ),
                              IconButton(
                                onPressed: _attachments.where((att) => att.fileType == 'image').length >= 2 ? null : _pickImage,
                                icon: const Icon(Icons.image),
                                tooltip: 'Pick Image (max 2, 10MB)',
                              ),
                            ],
                          ),
                        ],
                      ),
                      ..._attachments.map((attachment) {
                        print('DEBUG: Displaying attachment: ${attachment.fileName} (${attachment.fileType})');
                        return Card(
                          child: ListTile(
                            leading: Icon(_getFileIcon(attachment.fileType)),
                            title: Text(attachment.fileName),
                            subtitle: Text('${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}'),
                            trailing: IconButton(
                              onPressed: () => setState(() => _attachments.remove(attachment)),
                              icon: const Icon(Icons.delete),
                            ),
                          ),
                        );
                      }),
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
                  onPressed: _isLoading ? null : _savePrescription,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Save'),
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
        'frequency': '',
        'duration': '',
      });
    });
  }

  void _pickFile() async {
    // Check file count limit
    if (_attachments.where((att) => att.fileType == 'pdf' || att.fileType == 'doc').length >= 2) {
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
    // Check image count limit
    if (_attachments.where((att) => att.fileType == 'image').length >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 2 images allowed')),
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

        // Validate file size
        if (!RobustFilePicker.isValidFileSize(bytes, 10)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image size must be less than 10MB')),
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

  Future<void> _uploadFile(File file, String fileName) async {
    try {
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

      final storageRef = FirebaseStorage.instance.ref().child('prescriptions/${widget.patientId}/${DateTime.now().millisecondsSinceEpoch}_$fileName');
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _attachments.add(PrescriptionAttachment(
          fileName: fileName,
          fileUrl: downloadUrl,
          fileType: _getFileTypeFromExtension(fileExtension),
          uploadedAt: DateTime.now(),
          fileSize: fileSize,
        ));
      });

      print('DEBUG: File uploaded successfully. Attachments count: ${_attachments.length}');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File uploaded successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading file: $e')),
      );
    }
  }

  Future<void> _uploadFileFromBytes(Uint8List bytes, String fileName) async {
    try {
      // Check file size (10MB limit)
      final fileSize = bytes.length;
      if (fileSize > 10 * 1024 * 1024) { // 10MB in bytes
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File size must be less than 10MB')),
          );
        }
        return;
      }

      // Validate file type
      final fileExtension = fileName.toLowerCase().split('.').last;
      if (!['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'gif'].contains(fileExtension)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Only PDF, DOC, DOCX, JPG, PNG, GIF files are allowed')),
          );
        }
        return;
      }

      final storageRef = FirebaseStorage.instance.ref().child('prescriptions/${widget.patientId}/${DateTime.now().millisecondsSinceEpoch}_$fileName');
      final uploadTask = storageRef.putData(bytes);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      if (mounted) {
        setState(() {
          _attachments.add(PrescriptionAttachment(
            fileName: fileName,
            fileUrl: downloadUrl,
            fileType: _getFileTypeFromExtension(fileExtension),
            uploadedAt: DateTime.now(),
            fileSize: fileSize,
          ));
        });

        print('DEBUG: File uploaded successfully. Attachments count: ${_attachments.length}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File uploaded successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading file: $e')),
        );
      }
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
          SnackBar(content: Text('Please fill all fields for medication ${i + 1}')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final medications = _medications.map((medData) => Medication(
        name: medData['name'] ?? '',
        dosage: medData['dosage'] ?? '',
        frequency: medData['frequency'] ?? '',
        duration: medData['duration'] ?? '',
      )).toList();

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving prescription: $e')),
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
