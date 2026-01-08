import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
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
      stream: FirebaseFirestore.instance.collection('patients').doc(widget.patientId).snapshots(),
      builder: (context, patientSnap) {
        final patientActive = (patientSnap.data?.data()?['isActive'] as bool?) ?? true;
        return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _conditions.where('patientId', isEqualTo: widget.patientId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final conditions = snapshot.data?.docs
              .map((doc) => PatientCondition.fromMap(doc.id, doc.data()))
              .toList() ?? [];
          conditions.sort((a, b) => b.dateRecorded.compareTo(a.dateRecorded));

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

          final screenWidth = MediaQuery.of(context).size.width;
          final isMobile = screenWidth < 600;
          
          if (isMobile) {
            // Mobile: Use card list layout
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: conditions.length,
              itemBuilder: (context, index) {
                final c = conditions[index];
                final mediaCount = c.attachments?.length ?? 0;
                final type = mediaCount > 0 ? 'Media' : 'Note';
                final date = '${c.dateRecorded.day}/${c.dateRecorded.month}/${c.dateRecorded.year} ${c.dateRecorded.hour.toString().padLeft(2,'0')}:${c.dateRecorded.minute.toString().padLeft(2,'0')}';
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => _showConditionDetails(context, c),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: mediaCount > 0 ? Colors.blue.shade100 : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  type,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: mediaCount > 0 ? Colors.blue.shade700 : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                              Text(
                                date,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (c.recordedBy != null) ...[
                            Text(
                              'Doctor: ${c.recordedBy}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            c.condition,
                            style: const TextStyle(fontSize: 14),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (mediaCount > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.attach_file, size: 16, color: Colors.blue),
                                const SizedBox(width: 4),
                                Text(
                                  '$mediaCount file${mediaCount > 1 ? 's' : ''}',
                                  style: const TextStyle(color: Colors.blue, fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          } else {
            // Desktop: Use table layout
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
                  final date = '${c.dateRecorded.day}/${c.dateRecorded.month}/${c.dateRecorded.year} ${c.dateRecorded.hour.toString().padLeft(2,'0')}:${c.dateRecorded.minute.toString().padLeft(2,'0')}';
                  return DataRow(cells: [
                    DataCell(Text(type)),
                    DataCell(Text(c.recordedBy ?? '-')),
                    DataCell(SizedBox(width: 320, child: Text(c.condition, maxLines: 2, overflow: TextOverflow.ellipsis))),
                    DataCell(
                      mediaCount == 0
                        ? const Text('-')
                        : InkWell(
                            onTap: () => _showConditionDetails(context, c),
                            child: Row(children: [const Icon(Icons.open_in_new, size: 16), const SizedBox(width: 6), Text('$mediaCount files')]),
                          ),
                    ),
                    DataCell(Text(date)),
                  ]);
                }).toList(),
              ),
            );
          }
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

  void _viewMedia(BuildContext context, PatientConditionAttachment attachment, List<PatientConditionAttachment> allAttachments, int currentIndex) {
    if (attachment.isVideo == true) {
      // Open video in external player
      launchUrl(Uri.parse(attachment.fileUrl), mode: LaunchMode.externalApplication).catchError((e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error opening video: $e')),
          );
        }
        return false;
      });
    } else {
      // Show image in full screen viewer
      showDialog(
        context: context,
        builder: (context) => _MediaViewerDialog(
          attachments: allAttachments,
          initialIndex: currentIndex,
        ),
      );
    }
  }

  void _showConditionDetails(BuildContext context, PatientCondition condition) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: isMobile ? 8 : 40,
          vertical: isMobile ? 8 : 40,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isMobile ? screenWidth * 0.95 : screenWidth * 0.7,
            maxHeight: isMobile ? screenHeight * 0.9 : screenHeight * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Condition Update - ${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Send to Family via WhatsApp',
                      onPressed: () async {
                        final urls = (condition.attachments ?? []).map((a) => a.fileUrl).take(10).join('\n');
                        final msg = 'Patient condition update\nDate: ${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}\n${condition.recordedBy != null ? 'Doctor: ${condition.recordedBy}\n' : ''}${condition.condition}${urls.isEmpty ? '' : '\n\nAttachments:\n$urls'}';
                        await WhatsAppSender.sendMessageToFamily(
                          context: context,
                          patientId: condition.patientId,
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
              ),
              const Divider(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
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
                        Text('Media Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: condition.attachments!.asMap().entries.map((entry) {
                    final index = entry.key;
                    final attachment = entry.value;
                    return SizedBox(
                      width: 100,
                      height: 100,
                      child: GestureDetector(
                        onTap: () => _viewMedia(context, attachment, condition.attachments!, index),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (attachment.isVideo == true)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black87,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.play_circle_filled, color: Colors.white, size: 30),
                                    const SizedBox(height: 4),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: Text(
                                        attachment.fileName,
                                        style: const TextStyle(color: Colors.white, fontSize: 9),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  attachment.fileUrl,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: Colors.grey.shade200,
                                      child: Center(
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            value: loadingProgress.expectedTotalBytes != null
                                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                : null,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey.shade200,
                                      child: const Icon(Icons.broken_image, color: Colors.grey, size: 30),
                                    );
                                  },
                                ),
                              ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Icon(
                                  attachment.isVideo == true ? Icons.videocam : Icons.image,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                        ),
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
              onTap: () { Navigator.pop(ctx); _showAddMediaDialog(context); },
            ),
            ListTile(
              leading: const Icon(Icons.note_add),
              title: const Text('Add Clinical Note'),
              onTap: () { Navigator.pop(ctx); _showAddClinicalNoteDialog(context); },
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
                  decoration: const InputDecoration(labelText: 'Doctor Name (optional)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: selected.length >= 4 ? null : () async {
                        final result = await RobustFilePicker.pickFile(
                          allowedExtensions: ['jpg','jpeg','png','gif','mp4','mov','mkv','avi'],
                          dialogTitle: 'Select image or video',
                        );
                        if (result != null && result.files.isNotEmpty) {
                          final file = result.files.first;
                          final name = RobustFilePicker.getFileName(file);
                          final bytes = await RobustFilePicker.getFileBytes(file);
                          final ext = name.toLowerCase().split('.').last;
                          final isImage = ['jpg','jpeg','png','gif'].contains(ext);
                          final maxMB = isImage ? 5 : 30;
                          if (!RobustFilePicker.isValidFileSize(bytes, maxMB)) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Max size: ${maxMB}MB for ${isImage ? 'images' : 'videos'}')),
                              );
                            }
                            return;
                          }
                          setState(() {
                            selected.add({'name': name, 'bytes': bytes, 'isImage': isImage});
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
                      children: selected.asMap().entries.map((e) => ListTile(
                        dense: true,
                        leading: Icon(e.value['isImage'] ? Icons.image : Icons.videocam),
                        title: Text(e.value['name']),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => setState(() { selected.removeAt(e.key); }),
                        ),
                      )).toList(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: selected.isEmpty ? null : () async {
                try {
                  final List<PatientConditionAttachment> atts = [];
                  for (final item in selected) {
                    final upload = await CloudinaryUploader.uploadBytes(
                      bytes: item['bytes'],
                      fileName: item['name'],
                      folder: 'conditions/${widget.patientId}',
                      publicId: '${DateTime.now().millisecondsSinceEpoch}_${item['name']}',
                    );
                    final ext = item['name'].toLowerCase().split('.').last;
                    final isImage = item['isImage'] as bool;
                    atts.add(PatientConditionAttachment(
                      fileName: item['name'],
                      fileUrl: upload.secureUrl,
                      fileType: isImage ? 'image' : ext,
                      uploadedAt: DateTime.now(),
                      fileSize: item['bytes'].length,
                      isVideo: !isImage,
                    ));
                  }
                  final pc = PatientCondition(
                    patientId: widget.patientId,
                    condition: noteCtrl.text.trim().isEmpty ? 'Media update' : noteCtrl.text.trim(),
                    dateRecorded: DateTime.now(),
                    recordedBy: doctorCtrl.text.trim().isEmpty ? null : doctorCtrl.text.trim(),
                    attachments: atts,
                  );
                  await _conditions.add(pc.toMap());
                  if (context.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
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
              TextField(controller: doctorCtrl, decoration: const InputDecoration(labelText: 'Doctor Name')),
              const SizedBox(height: 8),
              TextField(controller: noteCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Note')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                final pc = PatientCondition(
                  patientId: widget.patientId,
                  condition: noteCtrl.text.trim(),
                  dateRecorded: DateTime.now(),
                  recordedBy: doctorCtrl.text.trim().isEmpty ? null : doctorCtrl.text.trim(),
                  attachments: null,
                );
                await _conditions.add(pc.toMap());
                if (context.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _MediaViewerDialog extends StatefulWidget {
  const _MediaViewerDialog({
    required this.attachments,
    required this.initialIndex,
  });

  final List<PatientConditionAttachment> attachments;
  final int initialIndex;

  @override
  State<_MediaViewerDialog> createState() => _MediaViewerDialogState();
}

class _MediaViewerDialogState extends State<_MediaViewerDialog> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    // Filter only images for the viewer
    final imageAttachments = widget.attachments.where((a) => a.isVideo != true).toList();
    final initialAttachment = widget.attachments[widget.initialIndex];
    final initialImageIndex = imageAttachments.indexWhere((a) => a.fileUrl == initialAttachment.fileUrl);
    _currentIndex = initialImageIndex >= 0 ? initialImageIndex : 0;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Filter only images for the viewer
    final imageAttachments = widget.attachments.where((a) => a.isVideo != true).toList();

    if (imageAttachments.isEmpty) {
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline, size: 48),
              const SizedBox(height: 16),
              const Text('No images to display'),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(0),
      child: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: imageAttachments.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final attachment = imageAttachments[index];
                return InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(
                    child: Image.network(
                      attachment.fileUrl,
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
                );
              },
            ),
          // Close button
          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          // Image counter
          if (imageAttachments.length > 1)
            Positioned(
              top: 40,
              left: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentIndex + 1} / ${imageAttachments.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          // File name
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
                imageAttachments[_currentIndex].fileName,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}



