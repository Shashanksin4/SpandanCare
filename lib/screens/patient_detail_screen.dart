import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/prescription.dart';
import '../models/report.dart';
import 'prescription_dialogs.dart';
import 'report_dialogs.dart';
import 'daily_vitals_tab.dart';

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
          title: Text('Patient ${args.patientId}'),
        ),
        body: DailyVitalsTab(
          patientId: args.patientId,
          isStaff: args.isStaff,
          currentUsername: args.currentUsername,
        ),
      );
    }
    
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Patient ${args.patientId}'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Daily Vitals', icon: Icon(Icons.monitor_heart)),
              Tab(text: 'Medicine Log', icon: Icon(Icons.medication)),
              Tab(text: 'Prescriptions', icon: Icon(Icons.description)),
              Tab(text: 'Reports', icon: Icon(Icons.insert_drive_file)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            DailyVitalsTab(
              patientId: args.patientId,
              isStaff: args.isStaff,
              currentUsername: args.currentUsername,
            ),
            const _PlaceholderTab(label: 'Medicine Log'),
            PrescriptionsTab(patientId: args.patientId),
            ReportsTab(patientId: args.patientId),
          ],
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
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
                  title: Text('Prescription ${index + 1}'),
                  subtitle: Text(
                    'Date: ${prescription.datePrescribed.day}/${prescription.datePrescribed.month}/${prescription.datePrescribed.year}\n'
                        'Medications: ${prescription.medications.length}',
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
        onPressed: () => _showAddPrescriptionDialog(context),
        child: const Icon(Icons.add),
      ),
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

  @override
  Widget build(BuildContext context) {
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
                  title: Text(report.title),
                  subtitle: Text(
                    'Type: ${report.reportType}\n'
                        'Date: ${report.dateGenerated.day}/${report.dateGenerated.month}/${report.dateGenerated.year}',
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
        onPressed: () => _showAddReportDialog(context),
        child: const Icon(Icons.add),
      ),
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


