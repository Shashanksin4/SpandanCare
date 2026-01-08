import 'package:flutter/material.dart';
import 'patient_detail_screen.dart';
import 'login_screen.dart';
import 'change_password_screen.dart';
import 'patient_donations_screen.dart';

class UserDashboard extends StatelessWidget {
  const UserDashboard({super.key});

  static const String routeName = '/user';

  void _logout(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      LoginScreen.routeName,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? username = ModalRoute.of(context)?.settings.arguments as String?;
    final List<_TileSpec> tiles = [
      _TileSpec('Donations', Icons.volunteer_activism),
      _TileSpec('View Receipts', Icons.receipt_long),
      _TileSpec('Medicines', Icons.medication),
      _TileSpec('Daily Logs', Icons.event_note),
      _TileSpec('Post', Icons.post_add),
      _TileSpec('Reports', Icons.insert_drive_file),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Dashboard'),
        actions: [
          if (username != null)
            IconButton(
              onPressed: () => Navigator.pushNamed(
                context,
                ChangePasswordScreen.routeName,
                arguments: username,
              ),
              icon: const Icon(Icons.lock_reset),
              tooltip: 'Change Password',
            ),
          IconButton(
            onPressed: () => Navigator.pushNamed(
              context,
              PatientDetailScreen.routeName,
              arguments: const PatientDetailArgs(patientId: 'demo-user'),
            ),
            icon: const Icon(Icons.person_search),
            tooltip: 'Open a sample patient',
          ),
          IconButton(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        children: [
          for (final tile in tiles)
            Card(
              child: InkWell(
                onTap: () {
                  if (tile.title == 'Donations') {
                    Navigator.pushNamed(context, PatientDonationsScreen.routeName);
                  }
                },
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tile.icon, size: 36),
                      const SizedBox(height: 8),
                      Text(tile.title, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: const _Footer(),
    );
  }
}

class _TileSpec {
  const _TileSpec(this.title, this.icon);
  final String title;
  final IconData icon;
}

class _Footer extends StatelessWidget {
  const _Footer();
  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: const [
            Icon(Icons.info_outline),
            SizedBox(width: 8),
            Text('Spandan Care • Prototype')
          ],
        ),
      ),
    );
  }
}


