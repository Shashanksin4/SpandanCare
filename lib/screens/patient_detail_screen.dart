import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/prescription.dart';
import '../models/report.dart';
import '../models/patient.dart';
import 'prescription_dialogs.dart';
import 'report_dialogs.dart';
import 'daily_vitals_tab.dart';
import 'patient_condition_tab.dart';
import '../utils/cloudinary_uploader.dart';
import 'edit_patient_screen.dart';

class PatientDetailArgs {
  const PatientDetailArgs({
    required this.patientId,
    this.isStaff = false,
    this.currentUsername,
  });
  final String patientId;
  final bool isStaff;
  final String? currentUsername;
}

class PatientDetailScreen extends StatelessWidget {
  const PatientDetailScreen({super.key, required this.args});

  static const String routeName = '/patient';
  final PatientDetailArgs args;

  @override
  Widget build(BuildContext context) {
    if (args.isStaff) {
      // Staff only sees daily vitals tab
      return Scaffold(
        appBar: AppBar(
          title: StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
            stream: FirebaseFirestore.instance.collection('patients').doc(args.patientId).snapshots(),
            builder: (context, snapshot) {
              final name = snapshot.data?.data()?['name'] as String?;
              return Text(name == null || name.isEmpty ? 'Patient' : name);
            },
          ),
          actions: args.isStaff ? null : [
            StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
              stream: FirebaseFirestore.instance.collection('patients').doc(args.patientId).snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data();
                final active = (data?['isActive'] as bool?) ?? true;
                return Row(
                  children: [
                    Text(active ? 'Active' : 'Inactive', style: const TextStyle(fontSize: 12)),
                    Switch.adaptive(
                      value: active,
                      onChanged: (v) async {
                        await FirebaseFirestore.instance.collection('patients').doc(args.patientId).update({'isActive': v});
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        body: DailyVitalsTab(
          patientId: args.patientId,
          isStaff: args.isStaff,
          currentUsername: args.currentUsername,
        ),
      );
    }
    
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
            stream: FirebaseFirestore.instance.collection('patients').doc(args.patientId).snapshots(),
            builder: (context, snapshot) {
              final name = snapshot.data?.data()?['name'] as String?;
              return Text(name == null || name.isEmpty ? 'Patient' : name);
            },
          ),
          actions: args.isStaff ? null : [
            StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
              stream: FirebaseFirestore.instance.collection('patients').doc(args.patientId).snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data();
                final active = (data?['isActive'] as bool?) ?? true;
                return Row(
                  children: [
                    Text(active ? 'Active' : 'Inactive', style: const TextStyle(fontSize: 12)),
                    Switch.adaptive(
                      value: active,
                      onChanged: (v) async {
                        await FirebaseFirestore.instance.collection('patients').doc(args.patientId).update({'isActive': v});
                      },
                    ),
                  ],
                );
              },
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Details', icon: Icon(Icons.person)),
              Tab(text: 'Daily Vitals', icon: Icon(Icons.monitor_heart)),
              Tab(text: 'Patient Condition', icon: Icon(Icons.healing)),
              Tab(text: 'Reports', icon: Icon(Icons.insert_drive_file)),
              Tab(text: 'Prescriptions', icon: Icon(Icons.description)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            PatientDetailsTab(patientId: args.patientId),
            DailyVitalsTab(
              patientId: args.patientId,
              isStaff: args.isStaff,
              currentUsername: args.currentUsername,
            ),
            PatientConditionTab(patientId: args.patientId),
            ReportsTab(patientId: args.patientId),
            PrescriptionsTab(patientId: args.patientId),
          ],
        ),
      ),
    );
  }
}

class PatientDetailsTab extends StatelessWidget {
  const PatientDetailsTab({super.key, required this.patientId});
  final String patientId;

  @override
  Widget build(BuildContext context) {
    final CollectionReference<Map<String, Object?>> patients =
        FirebaseFirestore.instance.collection('patients');

    return StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
      stream: patients.doc(patientId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 16),
                Text('Error loading patient details: ${snapshot.error}'),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(child: Text('Patient not found'));
        }

        final patient = Patient.fromMap(patientId, snapshot.data!.data()!);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildSection('Personal Information', [
                _buildInfoRow('Name', patient.name),
                _buildInfoRow('Age', '${patient.age} years'),
                _buildInfoRow('Sex', patient.sex),
                _buildInfoRow('Marital Status', patient.maritalStatus),
                _buildInfoRow('Occupation', patient.occupation),
                _buildInfoRow('Address', patient.address),
                _buildInfoRow('Telephone No.', patient.telephoneNo),
                _buildInfoRow('Weight', '${patient.weight.toStringAsFixed(1)} kg'),
                _buildInfoRow('Date of Arrival', _formatDate(patient.dateOfArrival)),
                if (patient.dateOfDeparture != null)
                  _buildInfoRow('Date of Departure', _formatDate(patient.dateOfDeparture!)),
              ]),
              const SizedBox(height: 24),
              _buildSection('Medical Information', [
                _buildInfoRow('Diagnosis', patient.diagnosis),
                _buildInfoRow('Doctor Name', patient.doctorId),
                _buildInfoRow('Present Complaint', patient.presentComplaint),
                _buildInfoRow('Past History', patient.pastHistory),
                _buildInfoRow('Parental History', patient.parental),
              ]),
              if ((patient.familyName ?? patient.familyMobile ?? patient.familyEmail ?? patient.familyAddress ?? patient.emergencyMemberName ?? patient.emergencyContact) != null) ...[
                const SizedBox(height: 24),
                _buildSection('Family Member Information', [
                  if ((patient.familyName ?? '').isNotEmpty)
                    _buildInfoRow('Family Member Name', patient.familyName!),
                  if ((patient.familyMobile ?? '').isNotEmpty)
                    _buildInfoRow('Family Mobile No.', patient.familyMobile!),
                  if ((patient.familyEmail ?? '').isNotEmpty)
                    _buildInfoRow('Family Email', patient.familyEmail!),
                  if ((patient.familyAddress ?? '').isNotEmpty)
                    _buildInfoRow('Family Address', patient.familyAddress!),
                  if ((patient.emergencyMemberName ?? '').isNotEmpty)
                    _buildInfoRow('Emergency Member Name', patient.emergencyMemberName!),
                  if ((patient.emergencyContact ?? '').isNotEmpty)
                    _buildInfoRow('Emergency Contact No.', patient.emergencyContact!),
                ]),
              ],
              if (patient.createdAt != null) ...[
                const SizedBox(height: 24),
                _buildSection('System Information', [
                  _buildInfoRow('Registered On', _formatDateTime(patient.createdAt!)),
                ]),
              ],
              const SizedBox(height: 24),
              _DischargeSection(patient: patient),
              const SizedBox(height: 24),
              _PatientActions(patient: patient),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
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

class _DischargeSection extends StatelessWidget {
  const _DischargeSection({required this.patient});
  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final isDischarged = (patient.isDischarged ?? false) || patient.dateOfDeparture != null;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Discharge', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (!isDischarged)
              const Text('Patient is currently admitted.')
            else ...[
              _info('Status', 'Discharged'),
              if (patient.dischargedAt != null)
                _info('Discharged At', _formatDateTime(patient.dischargedAt!)),
              if (patient.dischargeReason != null)
                _info('Reason', patient.dischargeReason!),
              if (patient.dischargeNotes != null)
                _info('Notes', patient.dischargeNotes!),
              if (patient.dischargedBy != null)
                _info('Updated By', patient.dischargedBy!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 140, child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final h = dateTime.hour.toString().padLeft(2, '0');
    final m = dateTime.minute.toString().padLeft(2, '0');
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at $h:$m';
  }

  void _showDischargeDialog(BuildContext context, String patientId) {
    final reasonController = TextEditingController();
    final notesController = TextEditingController();
    DateTime dischargeDate = DateTime.now();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Discharge Patient'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text('Discharge Date: ${dischargeDate.day}/${dischargeDate.month}/${dischargeDate.year}'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dischargeDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => dischargeDate = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(labelText: 'Reason'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
              TextButton(
                onPressed: () async {
                  try {
                    await FirebaseFirestore.instance.collection('patients').doc(patientId).update({
                      'isDischarged': true,
                      'dateOfDeparture': dischargeDate.toIso8601String(),
                      'dischargedAt': DateTime.now().toIso8601String(),
                      'dischargedBy': 'admin',
                      'dischargeReason': reasonController.text.trim().isEmpty ? null : reasonController.text.trim(),
                      'dischargeNotes': notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                    });
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Patient discharged')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e')),
                      );
                    }
                  }
                },
                child: const Text('Submit'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PatientActions extends StatelessWidget {
  const _PatientActions({required this.patient});
  final Patient patient;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: () => _onEdit(context),
          icon: const Icon(Icons.edit),
          label: const Text('Edit Patient'),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => _onDischarge(context),
          icon: const Icon(Icons.logout),
          label: const Text('Discharge'),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          onPressed: () => _onDelete(context),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete Patient'),
        ),
      ],
    );
  }

  void _onEdit(BuildContext context) {
    Navigator.pushNamed(context, EditPatientScreen.routeName,
      arguments: EditPatientArgs(patientId: patient.patientId!),
    );
  }

  Future<void> _onDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete patient?'),
        content: const Text('This will remove the patient record. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance.collection('patients').doc(patient.patientId).delete();
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient deleted')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _onDischarge(BuildContext context) async {
    final reasonController = TextEditingController();
    final notesController = TextEditingController();
    DateTime dischargeDate = DateTime.now();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Discharge Patient'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text('Discharge Date: ${dischargeDate.day}/${dischargeDate.month}/${dischargeDate.year}'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dischargeDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => dischargeDate = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(labelText: 'Reason'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
              TextButton(
                onPressed: () async {
                  try {
                    await FirebaseFirestore.instance.collection('patients').doc(patient.patientId).update({
                      'isDischarged': true,
                      'dateOfDeparture': dischargeDate.toIso8601String(),
                      'dischargedAt': DateTime.now().toIso8601String(),
                      'dischargedBy': 'admin',
                      'dischargeReason': reasonController.text.trim().isEmpty ? null : reasonController.text.trim(),
                      'dischargeNotes': notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                    });
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Patient discharged')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e')),
                      );
                    }
                  }
                },
                child: const Text('Submit'),
              ),
            ],
          ),
        );
      },
    );
  }
}
class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('$label (coming soon)'),
    );
  }
}

class PrescriptionsTab extends StatefulWidget {
  const PrescriptionsTab({super.key, required this.patientId});
  final String patientId;

  @override
  State<PrescriptionsTab> createState() => _PrescriptionsTabState();
}

class _PrescriptionsTabState extends State<PrescriptionsTab> {
  CollectionReference<Map<String, Object?>> get _prescriptions =>
      FirebaseFirestore.instance.collection('prescriptions');

  Future<void> _deletePrescription(BuildContext context, Prescription prescription) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete prescription?'),
        content: const Text('This will delete the prescription and all its attachments. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deleting prescription...')),
    );

    try {
      final attachments = prescription.attachments ?? const [];
      for (final att in attachments) {
        final pid = att.cloudinaryPublicId;
        if (pid != null && pid.isNotEmpty) {
          try {
            await CloudinaryDeletion.deleteByPublicId(pid);
          } catch (_) {
            // ignore individual attachment deletion errors
          }
        }
      }

      if ((prescription.prescriptionId ?? '').isNotEmpty) {
        await _prescriptions.doc(prescription.prescriptionId).delete();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prescription deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete prescription: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
      stream: FirebaseFirestore.instance.collection('patients').doc(widget.patientId).snapshots(),
      builder: (context, patientSnap) {
        final patientActive = (patientSnap.data?.data()?['isActive'] as bool?) ?? true;
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _prescriptions.where('patientId', isEqualTo: widget.patientId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // Enhanced error handling for index issues
            String errorMessage = 'Error loading prescriptions';
            if (snapshot.error.toString().contains('index')) {
              errorMessage = 'Database index required. Please contact administrator.';
            }
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text(errorMessage, textAlign: TextAlign.center),
                  SizedBox(height: 8),
                  Text('Error: ${snapshot.error}',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final prescriptions = snapshot.data?.docs
              .map((doc) => Prescription.fromMap(doc.id, doc.data()))
              .toList() ?? [];

          // Sort prescriptions by date in descending order (newest first)
          prescriptions.sort((a, b) => b.datePrescribed.compareTo(a.datePrescribed));  // ← Added this line

          if (prescriptions.isEmpty) {
            // ... rest of your code
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.description, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No prescriptions found'),
                  Text('Tap + to add a new prescription'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: prescriptions.length,
            itemBuilder: (context, index) {
              final prescription = prescriptions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  isThreeLine: true,
                  title: Text('Prescription ${index + 1}', softWrap: true, maxLines: 2),
                  subtitle: Text(
                    'Date: ${prescription.datePrescribed.day}/${prescription.datePrescribed.month}/${prescription.datePrescribed.year}\n'
                        'Medications: ${prescription.medications.length}',
                    softWrap: true,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (prescription.attachments?.isNotEmpty == true)
                        Icon(Icons.attach_file, color: Colors.blue),
                      IconButton(
                        icon: const Icon(Icons.visibility),
                        onPressed: () => _showPrescriptionDetails(context, prescription),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deletePrescription(context, prescription),
                      ),
                    ],
                  ),
                  onTap: () => _showPrescriptionDetails(context, prescription),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: patientActive ? () => _showAddPrescriptionDialog(context) : null,
        child: const Icon(Icons.add),
      ),
    );
      },
    );
  }

  void _showPrescriptionDetails(BuildContext context, Prescription prescription) {
    showDialog(
      context: context,
      builder: (context) => PrescriptionDetailsDialog(prescription: prescription),
    );
  }

  void _showAddPrescriptionDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddPrescriptionDialog(patientId: widget.patientId),
    );
  }

}

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key, required this.patientId});
  final String patientId;

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  CollectionReference<Map<String, Object?>> get _reports =>
      FirebaseFirestore.instance.collection('reports');

  Future<void> _deleteReport(BuildContext context, Report report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete report?'),
        content: const Text('This will delete the report and all its attachments. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Deleting report...')),
    );

    try {
      final attachments = report.attachments ?? const [];
      for (final att in attachments) {
        final pid = att.cloudinaryPublicId;
        if (pid != null && pid.isNotEmpty) {
          try {
            await CloudinaryDeletion.deleteByPublicId(pid);
          } catch (_) {
            // ignore individual attachment deletion errors
          }
        }
      }

      if ((report.reportId ?? '').isNotEmpty) {
        await _reports.doc(report.reportId).delete();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete report: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, Object?>>>(
      stream: FirebaseFirestore.instance.collection('patients').doc(widget.patientId).snapshots(),
      builder: (context, patientSnap) {
        final patientActive = (patientSnap.data?.data()?['isActive'] as bool?) ?? true;
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _reports.where('patientId', isEqualTo: widget.patientId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // Enhanced error handling for index issues
            String errorMessage = 'Error loading reports';
            if (snapshot.error.toString().contains('index')) {
              errorMessage = 'Database index required. Please contact administrator.';
            }
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text(errorMessage, textAlign: TextAlign.center),
                  SizedBox(height: 8),
                  Text('Error: ${snapshot.error}',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reports = snapshot.data?.docs
              .map((doc) => Report.fromMap(doc.id, doc.data()))
              .toList() ?? [];

          // Sort reports by date in descending order (newest first)
          reports.sort((a, b) => b.dateGenerated.compareTo(a.dateGenerated));

          if (reports.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.insert_drive_file, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No reports found'),
                  Text('Tap + to add a new report'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  isThreeLine: true,
                  title: Text(report.title, softWrap: true, maxLines: 2),
                  subtitle: Text(
                    'Type: ${report.reportType}\n'
                        'Date: ${report.dateGenerated.day}/${report.dateGenerated.month}/${report.dateGenerated.year}',
                    softWrap: true,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (report.attachments?.isNotEmpty == true)
                        Icon(Icons.attach_file, color: Colors.blue),
                      IconButton(
                        icon: const Icon(Icons.visibility),
                        onPressed: () => _showReportDetails(context, report),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteReport(context, report),
                      ),
                    ],
                  ),
                  onTap: () => _showReportDetails(context, report),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: patientActive ? () => _showAddReportDialog(context) : null,
        child: const Icon(Icons.add),
      ),
    );
      },
    );
  }

  void _showReportDetails(BuildContext context, Report report) {
    showDialog(
      context: context,
      builder: (context) => ReportDetailsDialog(report: report),
    );
  }

  void _showAddReportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddReportDialog(patientId: widget.patientId),
    );
  }
}


