import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/patient_condition.dart';
import '../utils/robust_file_picker.dart';
import '../utils/cloudinary_uploader.dart';
import '../utils/whatsapp_sender.dart';

class PatientConditionTab extends StatefulWidget {
  const PatientConditionTab({super.key, required this.patientId});
  final String patientId;

  @override
  State<PatientConditionTab> createState() => _PatientConditionTabState();
}

class _PatientConditionTabState extends State<PatientConditionTab> {
  CollectionReference<Map<String, Object?>> get _conditions =>
      FirebaseFirestore.instance.collection('patient_conditions');

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
      stream: FirebaseFirestore.instance
          .collection('patients')
          .doc(widget.patientId)
          .snapshots(),
      builder: (context, patientSnap) {
        final patientActive =
            (patientSnap.data?.data()?['isActive'] as bool?) ?? true;
        return Scaffold(
          body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
            stream: _conditions
                .where('patientId', isEqualTo: widget.patientId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final conditions =
                  snapshot.data?.docs
                      .map(
                        (doc) => PatientCondition.fromMap(doc.id, doc.data()),
                      )
                      .toList() ??
                  [];
              conditions.sort(
                (a, b) => b.dateRecorded.compareTo(a.dateRecorded),
              );

              if (conditions.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.healing, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No condition updates'),
                      Text('Tap + to record condition'),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Doctor')),
                    DataColumn(label: Text('Notes')),
                    DataColumn(label: Text('Media')),
                    DataColumn(label: Text('Date/Time')),
                  ],
                  rows: conditions.map((c) {
                    final mediaCount = c.attachments?.length ?? 0;
                    final type = mediaCount > 0 ? 'Media' : 'Note';
                    final date =
                        '${c.dateRecorded.day}/${c.dateRecorded.month}/${c.dateRecorded.year} ${c.dateRecorded.hour.toString().padLeft(2, '0')}:${c.dateRecorded.minute.toString().padLeft(2, '0')}';
                    return DataRow(
                      cells: [
                        DataCell(Text(type)),
                        DataCell(Text(c.recordedBy ?? '-')),
                        DataCell(
                          SizedBox(
                            width: 320,
                            child: Text(
                              c.condition,
                              maxLines: 3,
                              softWrap: true,
                            ),
                          ),
                        ),
                        DataCell(
                          mediaCount == 0
                              ? const Text('-')
                              : InkWell(
                                  onTap: () =>
                                      _showConditionDetails(context, c),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.open_in_new, size: 16),
                                      const SizedBox(width: 6),
                                      Text('$mediaCount files'),
                                    ],
                                  ),
                                ),
                        ),
                        DataCell(Text(date)),
                      ],
                    );
                  }).toList(),
                ),
              );
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: patientActive ? () => _showAddMenu(context) : null,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _showConditionDetails(BuildContext context, PatientCondition condition) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Condition Update - ${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}',
              softWrap: true,
            ),
            IconButton(
              tooltip: 'Send to Family via WhatsApp',
              onPressed: () async {
                final urls = (condition.attachments ?? [])
                    .map((a) => a.fileUrl)
                    .take(10)
                    .join('\n');
                final msg =
                    'Patient condition update\nDate: ${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}\n${condition.recordedBy != null ? 'Doctor: ${condition.recordedBy}\n' : ''}${condition.condition}${urls.isEmpty ? '' : '\n\nAttachments:\n$urls'}';
                await WhatsAppSender.sendMessageToFamily(
                  context: context,
                  patientId: condition.patientId,
                  message: msg,
                );
              },
              icon: Icon(Icons.send, color: Colors.green),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(condition.condition),
              if (condition.recordedBy != null) ...[
                const SizedBox(height: 8),
                Text('Recorded by: ${condition.recordedBy}'),
              ],
              if (condition.attachments?.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Text(
                  'Media Attachments:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                ...condition.attachments!.map(
                  (a) => ListTile(
                    leading: Icon(
                      a.isVideo == true ? Icons.videocam : Icons.image,
                    ),
                    title: Text(a.fileName),
                    subtitle: Text(a.fileType.toUpperCase()),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddMenu(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Add Photo/Video'),
              onTap: () {
                Navigator.pop(ctx);
                _showAddMediaDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.note_add),
              title: const Text('Add Clinical Note'),
              onTap: () {
                Navigator.pop(ctx);
                _showAddClinicalNoteDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddMediaDialog(BuildContext context) async {
    final doctorCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final List<Map<String, dynamic>> selected = [];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Photo/Video'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: doctorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Doctor Name (optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: selected.length >= 4
                          ? null
                          : () async {
                              final result = await RobustFilePicker.pickFile(
                                allowedExtensions: [
                                  'jpg',
                                  'jpeg',
                                  'png',
                                  'gif',
                                  'mp4',
                                  'mov',
                                  'mkv',
                                  'avi',
                                ],
                                dialogTitle: 'Select image or video',
                              );
                              if (result != null && result.files.isNotEmpty) {
                                final file = result.files.first;
                                final name = RobustFilePicker.getFileName(file);
                                final bytes =
                                    await RobustFilePicker.getFileBytes(file);
                                final ext = name.toLowerCase().split('.').last;
                                final isImage = [
                                  'jpg',
                                  'jpeg',
                                  'png',
                                  'gif',
                                ].contains(ext);
                                final maxMB = isImage ? 5 : 30;
                                if (!RobustFilePicker.isValidFileSize(
                                  bytes,
                                  maxMB,
                                )) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Max size: ${maxMB}MB for ${isImage ? 'images' : 'videos'}',
                                        ),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                setState(() {
                                  selected.add({
                                    'name': name,
                                    'bytes': bytes,
                                    'isImage': isImage,
                                  });
                                });
                              }
                            },
                      icon: const Icon(Icons.add),
                      label: Text('Add media (${selected.length}/4)'),
                    ),
                    const SizedBox(width: 12),
                    const Text('Images ≤5MB, Videos ≤30MB'),
                  ],
                ),
                const SizedBox(height: 12),
                if (selected.isNotEmpty)
                  SizedBox(
                    width: 420,
                    child: Column(
                      children: selected
                          .asMap()
                          .entries
                          .map(
                            (e) => ListTile(
                              dense: true,
                              leading: Icon(
                                e.value['isImage']
                                    ? Icons.image
                                    : Icons.videocam,
                              ),
                              title: Text(e.value['name']),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => setState(() {
                                  selected.removeAt(e.key);
                                }),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selected.isEmpty
                  ? null
                  : () async {
                      try {
                        final List<PatientConditionAttachment> atts = [];
                        for (final item in selected) {
                          final upload = await CloudinaryUploader.uploadBytes(
                            bytes: item['bytes'],
                            fileName: item['name'],
                            folder: 'conditions/${widget.patientId}',
                            publicId:
                                '${DateTime.now().millisecondsSinceEpoch}_${item['name']}',
                          );
                          final ext = item['name']
                              .toLowerCase()
                              .split('.')
                              .last;
                          final isImage = item['isImage'] as bool;
                          atts.add(
                            PatientConditionAttachment(
                              fileName: item['name'],
                              fileUrl: upload.secureUrl,
                              fileType: isImage ? 'image' : ext,
                              uploadedAt: DateTime.now(),
                              fileSize: item['bytes'].length,
                              isVideo: !isImage,
                            ),
                          );
                        }
                        final pc = PatientCondition(
                          patientId: widget.patientId,
                          condition: noteCtrl.text.trim().isEmpty
                              ? 'Media update'
                              : noteCtrl.text.trim(),
                          dateRecorded: DateTime.now(),
                          recordedBy: doctorCtrl.text.trim().isEmpty
                              ? null
                              : doctorCtrl.text.trim(),
                          attachments: atts,
                        );
                        await _conditions.add(pc.toMap());
                        if (context.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        if (context.mounted)
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddClinicalNoteDialog(BuildContext context) async {
    final doctorCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Clinical Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: doctorCtrl,
                decoration: const InputDecoration(labelText: 'Doctor Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final pc = PatientCondition(
                  patientId: widget.patientId,
                  condition: noteCtrl.text.trim(),
                  dateRecorded: DateTime.now(),
                  recordedBy: doctorCtrl.text.trim().isEmpty
                      ? null
                      : doctorCtrl.text.trim(),
                  attachments: null,
                );
                await _conditions.add(pc.toMap());
                if (context.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
