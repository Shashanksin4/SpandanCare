import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import '../models/report.dart';

class ReportDetailsDialog extends StatelessWidget {
  const ReportDetailsDialog({super.key, required this.report});
  final Report report;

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
                const Text('Report Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                      ...report.attachments!.map((attachment) => Card(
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

class AddReportDialog extends StatefulWidget {
  const AddReportDialog({super.key, required this.patientId});
  final String patientId;

  @override
  State<AddReportDialog> createState() => _AddReportDialogState();
}

class _AddReportDialogState extends State<AddReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _content = TextEditingController();
  final TextEditingController _doctorId = TextEditingController();
  final TextEditingController _observations = TextEditingController();
  final TextEditingController _recommendations = TextEditingController();
  String _reportType = 'Lab Report';
  DateTime _dateGenerated = DateTime.now();
  final Map<String, dynamic> _labValues = {};
  final List<ReportAttachment> _attachments = [];
  bool _isLoading = false;

  final List<String> _reportTypes = [
    'Lab Report',
    'X-Ray',
    'CT Scan',
    'MRI',
    'Ultrasound',
    'Blood Test',
    'Urine Test',
    'Other',
  ];

  CollectionReference<Map<String, Object?>> get _reports =>
      FirebaseFirestore.instance.collection('reports');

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
                        onChanged: (value) => setState(() => _reportType = value!),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(labelText: 'Title'),
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _doctorId,
                        decoration: const InputDecoration(labelText: 'Doctor ID'),
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _content,
                        decoration: const InputDecoration(labelText: 'Content'),
                        maxLines: 4,
                        validator: (value) => value?.isEmpty == true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _observations,
                        decoration: const InputDecoration(labelText: 'Observations (Optional)'),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _recommendations,
                        decoration: const InputDecoration(labelText: 'Recommendations (Optional)'),
                        maxLines: 3,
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
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Lab Values (Optional):', style: TextStyle(fontWeight: FontWeight.bold)),
                          TextButton.icon(
                            onPressed: _addLabValue,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      ..._labValues.entries.map((entry) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  initialValue: entry.key,
                                  decoration: const InputDecoration(labelText: 'Parameter'),
                                  onChanged: (value) {
                                    if (value != entry.key) {
                                      _labValues.remove(entry.key);
                                      _labValues[value] = entry.value;
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  initialValue: entry.value.toString(),
                                  decoration: const InputDecoration(labelText: 'Value'),
                                  onChanged: (value) => _labValues[entry.key] = value,
                                ),
                              ),
                              IconButton(
                                onPressed: () => setState(() => _labValues.remove(entry.key)),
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
                          const Text('Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _pickFile,
                                icon: const Icon(Icons.attach_file),
                                tooltip: 'Pick File',
                              ),
                              IconButton(
                                onPressed: _pickImage,
                                icon: const Icon(Icons.image),
                                tooltip: 'Pick Image',
                              ),
                            ],
                          ),
                        ],
                      ),
                      ..._attachments.map((attachment) => Card(
                        child: ListTile(
                          leading: Icon(_getFileIcon(attachment.fileType)),
                          title: Text(attachment.fileName),
                          subtitle: Text('${attachment.fileType.toUpperCase()} • ${_formatFileSize(attachment.fileSize)}'),
                          trailing: IconButton(
                            onPressed: () => setState(() => _attachments.remove(attachment)),
                            icon: const Icon(Icons.delete),
                          ),
                        ),
                      )),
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

  void _addLabValue() {
    showDialog(
      context: context,
      builder: (context) {
        final parameterController = TextEditingController();
        final valueController = TextEditingController();
        
        return AlertDialog(
          title: const Text('Add Lab Value'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: parameterController,
                decoration: const InputDecoration(labelText: 'Parameter'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: valueController,
                decoration: const InputDecoration(labelText: 'Value'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (parameterController.text.isNotEmpty && valueController.text.isNotEmpty) {
                  setState(() {
                    _labValues[parameterController.text] = valueController.text;
                  });
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx'],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        await _uploadFile(file, result.files.single.name);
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
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      
      if (image != null) {
        final file = File(image.path);
        await _uploadFile(file, image.name);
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
      final storageRef = FirebaseStorage.instance.ref().child('reports/${widget.patientId}/${DateTime.now().millisecondsSinceEpoch}_$fileName');
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      final fileSize = await file.length();

      setState(() {
        _attachments.add(ReportAttachment(
          fileName: fileName,
          fileUrl: downloadUrl,
          fileType: fileName.toLowerCase().endsWith('.pdf') ? 'pdf' : 'image',
          uploadedAt: DateTime.now(),
          fileSize: fileSize,
        ));
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading file: $e')),
      );
    }
  }

  Future<void> _saveReport() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final report = Report(
        patientId: widget.patientId,
        doctorId: _doctorId.text.trim(),
        reportType: _reportType,
        title: _title.text.trim(),
        content: _content.text.trim(),
        dateGenerated: _dateGenerated,
        observations: _observations.text.trim().isEmpty ? null : _observations.text.trim(),
        recommendations: _recommendations.text.trim().isEmpty ? null : _recommendations.text.trim(),
        labValues: _labValues.isEmpty ? null : _labValues,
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
