import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/patient_condition.dart';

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

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: conditions.length,
            itemBuilder: (context, index) {
              final condition = conditions[index];
              final hasMedia = condition.attachments?.any((a) => a.fileType == 'image' || a.isVideo == true) == true;
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade100,
                    child: Icon(Icons.healing, color: Colors.green),
                  ),
                  title: Text(condition.condition.length > 50 ? '${condition.condition.substring(0, 50)}...' : condition.condition),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}'),
                      if (condition.recordedBy != null)
                        Text('By: ${condition.recordedBy}', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                  trailing: hasMedia ? Icon(Icons.photo_library, color: Colors.blue) : null,
                  onTap: () => _showConditionDetails(context, condition),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddConditionDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showConditionDetails(BuildContext context, PatientCondition condition) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Condition Update - ${condition.dateRecorded.day}/${condition.dateRecorded.month}/${condition.dateRecorded.year}'),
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
                Text('Media Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...condition.attachments!.map((a) => ListTile(
                  leading: Icon(a.isVideo == true ? Icons.videocam : Icons.image),
                  title: Text(a.fileName),
                  subtitle: Text('${a.fileType.toUpperCase()}'),
                )),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Close')),
        ],
      ),
    );
  }

  void _showAddConditionDialog(BuildContext context) {
    // Placeholder - you can implement this later
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add condition feature coming soon')),
    );
  }
}







