import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/user_dashboard.dart';
import 'screens/admin_dashboard.dart';
import 'screens/staff_dashboard.dart';
import 'screens/patient_detail_screen.dart';
import 'screens/donations_screen.dart';
import 'screens/donation_detail_screen.dart';
import 'screens/donation_receipt_preview.dart';
import 'screens/patients_list_screen.dart';
import 'screens/add_patient_screen.dart';
import 'screens/staff_list_screen.dart';
import 'screens/add_staff_screen.dart';
import 'screens/staff_detail_screen.dart';
import 'screens/patient_donations_screen.dart';
import 'screens/edit_patient_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      Firebase.app();
    }
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      // Another automatic initializer created the default app; use it.
      Firebase.app();
    } else {
      rethrow;
    }
  }

  runApp(const SpandanCareApp());
}

class SpandanCareApp extends StatelessWidget {
  const SpandanCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spandan Care Center',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C86)),
        useMaterial3: true,
      ),
      initialRoute: LoginScreen.routeName,
      routes: {
        LoginScreen.routeName: (_) => const LoginScreen(),
        UserDashboard.routeName: (_) => const UserDashboard(),
        AdminDashboard.routeName: (_) => const AdminDashboard(),
        StaffDashboard.routeName: (_) => const StaffDashboard(),
        PatientsListScreen.routeName: (_) => const PatientsListScreen(),
        AddPatientScreen.routeName: (_) => const AddPatientScreen(),
        StaffListScreen.routeName: (_) => const StaffListScreen(),
        AddStaffScreen.routeName: (_) => const AddStaffScreen(),
        DonationsScreen.routeName: (_) => const DonationsScreen(),
        PatientDonationsScreen.routeName: (_) => const PatientDonationsScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == PatientDetailScreen.routeName) {
          final args = settings.arguments as PatientDetailArgs?;
          return MaterialPageRoute(
            builder: (_) => PatientDetailScreen(
              args: args ?? const PatientDetailArgs(patientId: 'demo'),
            ),
          );
        }
        if (settings.name == EditPatientScreen.routeName) {
          final args = settings.arguments as EditPatientArgs;
          return MaterialPageRoute(
            builder: (_) => EditPatientScreen(args: args),
          );
        }
        if (settings.name == DonationDetailScreen.routeName) {
          final args = settings.arguments as DonationDetailArgs;
          return MaterialPageRoute(
            builder: (_) => DonationDetailScreen(args: args),
          );
        }
        if (settings.name == DonationReceiptPreviewScreen.routeName) {
          final args = settings.arguments as DonationReceiptPreviewArgs;
          return MaterialPageRoute(
            builder: (_) => DonationReceiptPreviewScreen(args: args),
          );
        }
        if (settings.name == StaffDetailScreen.routeName) {
          final args = settings.arguments as StaffDetailArgs?;
          return MaterialPageRoute(
            builder: (_) => StaffDetailScreen(
              args: args ?? const StaffDetailArgs(staffId: 'demo'),
            ),
          );
        }
        return null;
      },
    );
  }
}





