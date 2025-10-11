import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/user_dashboard.dart';
import 'screens/admin_dashboard.dart';
import 'screens/patient_detail_screen.dart';
import 'screens/donations_screen.dart';
import 'screens/donation_detail_screen.dart';
import 'screens/donation_receipt_preview.dart';
import 'screens/patients_list_screen.dart';
import 'screens/add_patient_screen.dart';
import 'screens/change_password_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SpandanCareApp());
}

class SpandanCareApp extends StatelessWidget {
  const SpandanCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spandan Care',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C86)),
        useMaterial3: true,
      ),
      initialRoute: LoginScreen.routeName,
      routes: {
        LoginScreen.routeName: (_) => const LoginScreen(),
        UserDashboard.routeName: (_) => const UserDashboard(),
        AdminDashboard.routeName: (_) => const AdminDashboard(),
        PatientsListScreen.routeName: (_) => const PatientsListScreen(),
        AddPatientScreen.routeName: (_) => const AddPatientScreen(),
        DonationsScreen.routeName: (_) => const DonationsScreen(),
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
        if (settings.name == ChangePasswordScreen.routeName) {
          final args = settings.arguments as ChangePasswordArgs;
          return MaterialPageRoute(
            builder: (_) => ChangePasswordScreen(args: args),
          );
        }
        return null;
      },
    );
  }
}
