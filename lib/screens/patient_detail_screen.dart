import 'package:flutter/material.dart';

class PatientDetailArgs {
  const PatientDetailArgs({required this.patientId});
  final String patientId;
}

class PatientDetailScreen extends StatelessWidget {
  const PatientDetailScreen({super.key, required this.args});

  static const String routeName = '/patient';
  final PatientDetailArgs args;

  @override
  Widget build(BuildContext context) {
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
        body: const TabBarView(
          children: [
            _PlaceholderTab(label: 'Daily Vitals'),
            _PlaceholderTab(label: 'Medicine Log'),
            _PlaceholderTab(label: 'Prescriptions'),
            _PlaceholderTab(label: 'Reports'),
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


