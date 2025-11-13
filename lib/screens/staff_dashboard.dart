import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'patients_list_screen.dart';
import 'change_password_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StaffDashboard extends StatelessWidget {
  const StaffDashboard({super.key});

  static const String routeName = '/staff';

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
    final String? username = ModalRoute.of(context)?.settings.arguments as String?;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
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
                  _StaffCard(
                    title: 'Patients',
                    icon: Icons.people,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PatientsListScreen(
                          isStaff: true,
                          username: username,
                        ),
                      ),
                    ),
                    subtitle: 'View patient list and add daily vitals',
                  ),
                  const SizedBox(height: 12),
                  _StaffCard(
                    title: 'Change Password',
                    icon: Icons.lock_reset,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChangePasswordScreen(
                          currentUsername: username ?? '',
                        ),
                      ),
                    ),
                    subtitle: 'Update your password',
                  ),
                ],
              ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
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
