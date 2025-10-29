import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/patient.dart';
import 'patient_detail_screen.dart';
import 'add_patient_screen.dart';

class PatientsListScreen extends StatefulWidget {
  const PatientsListScreen({super.key, this.isStaff = false, this.username});
  final bool isStaff;
  final String? username;
  static const String routeName = '/patients';

  @override
  State<PatientsListScreen> createState() => _PatientsListScreenState();
}

class _PatientsListScreenState extends State<PatientsListScreen> {
  bool _isStaff = false;
  String? _username;

  CollectionReference<Map<String, Object?>> get _patients =>
      FirebaseFirestore.instance.collection('patients');

  @override
  void initState() {
    super.initState();
    _isStaff = widget.isStaff;
    _username = widget.username;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patients'),
        actions: _isStaff ? null : [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, AddPatientScreen.routeName),
            icon: const Icon(Icons.person_add),
            tooltip: 'Add New Patient',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _patients.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people_outline, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('No patients yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                    SizedBox(height: 8),
                    Text('Add a new patient to get started'),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final patient = Patient.fromMap(docs[index].id, docs[index].data());
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: patient.sex == 'Male' ? Colors.blue : Colors.pink,
                    child: Text(patient.name.isNotEmpty ? patient.name[0].toUpperCase() : '?'),
                  ),
                  title: Text(patient.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${patient.age} years • ${patient.sex}'),
                      Text('${patient.diagnosis} • Admitted: ${_formatDate(patient.dateOfArrival)}'),
                      if (patient.createdAt != null)
                        Text('Added: ${_formatDateTime(patient.createdAt!)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      if (patient.familyUsername != null)
                        Text('Family: ${patient.familyUsername}', style: const TextStyle(fontSize: 12, color: Colors.green)),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      PatientDetailScreen.routeName,
                      arguments: PatientDetailArgs(
                        patientId: patient.patientId ?? docs[index].id,
                        isStaff: _isStaff,
                        currentUsername: _username,
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: _isStaff ? null : FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AddPatientScreen.routeName),
        child: const Icon(Icons.person_add),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
