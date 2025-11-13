import 'package:flutter/material.dart';
import 'donations_screen.dart';
import 'patients_list_screen.dart';
import 'add_patient_screen.dart';
import 'staff_list_screen.dart';
import 'login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  static const String routeName = '/admin';

  void _logout(BuildContext context) {
    SharedPreferences.getInstance().then((p) => p.remove('logged_in_role'));
    SharedPreferences.getInstance().then((p) => p.remove('logged_in_username'));
    Navigator.pushNamedAndRemoveUntil(
      context,
      LoginScreen.routeName,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AdminCard(
            title: 'Patients',
            icon: Icons.people,
            onTap: () =>
                Navigator.pushNamed(context, PatientsListScreen.routeName),
            subtitle: 'View list and open records',
          ),
          const SizedBox(height: 12),
          _AdminCard(
            title: 'New Admission',
            icon: Icons.person_add_alt_1,
            onTap: () =>
                Navigator.pushNamed(context, AddPatientScreen.routeName),
            subtitle: 'Register new patient',
          ),
          const SizedBox(height: 12),
          _AdminCard(
            title: 'Staff Management',
            icon: Icons.medical_services,
            onTap: () =>
                Navigator.pushNamed(context, StaffListScreen.routeName),
            subtitle: 'View and manage staff members',
          ),
          const SizedBox(height: 12),
          _AdminCard(
            title: 'Donations',
            icon: Icons.volunteer_activism,
            onTap: () =>
                Navigator.pushNamed(context, DonationsScreen.routeName),
            subtitle: 'Post & manage donations',
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle!) : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
