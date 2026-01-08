import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/clinical_note.dart';

class ClinicalNotesTab extends StatefulWidget {
  const ClinicalNotesTab({super.key, required this.patientId});
  final String patientId;

  @override
  State<ClinicalNotesTab> createState() => _ClinicalNotesTabState();
}

class _ClinicalNotesTabState extends State<ClinicalNotesTab> {
  CollectionReference<Map<String, Object?>> get _notes =>
      FirebaseFirestore.instance.collection('clinical_notes');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _notes.where('patientId', isEqualTo: widget.patientId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final notes = snapshot.data?.docs
              .map((doc) => ClinicalNote.fromMap(doc.id, doc.data()))
              .toList() ?? [];
          notes.sort((a, b) => b.dateCreated.compareTo(a.dateCreated));

          if (notes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No clinical notes'),
                  Text('Tap + to add a note'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(child: Icon(Icons.note)),
                  title: Text(note.note.length > 50 ? '${note.note.substring(0, 50)}...' : note.note),
                  subtitle: Text('${note.dateCreated.day}/${note.dateCreated.month}/${note.dateCreated.year}'),
                  trailing: note.attachments?.isNotEmpty == true
                      ? Icon(Icons.attach_file, color: Colors.blue)
                      : null,
                  onTap: () => _showNoteDetails(context, note),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddNoteDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showNoteDetails(BuildContext context, ClinicalNote note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clinical Note - ${note.dateCreated.day}/${note.dateCreated.month}/${note.dateCreated.year}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Doctor ID: ${note.doctorId}'),
              const SizedBox(height: 8),
              Text('Note:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(note.note),
              if (note.attachments?.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                Text('Attachments:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...note.attachments!.map((a) => ListTile(
                  leading: Icon(Icons.attach_file),
                  title: Text(a.fileName),
                  trailing: Text('${a.fileType.toUpperCase()}'),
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

  void _showAddNoteDialog(BuildContext context) {
    // Placeholder - you can implement this later
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add note feature coming soon')),
    );
  }
}







