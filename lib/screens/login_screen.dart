import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import 'admin_dashboard.dart';
import 'staff_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static const String routeName = '/login';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String _role = 'Admin';
  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _users =>
      FirebaseFirestore.instance.collection('users');

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final uname = _username.text.trim().toLowerCase();
      final passHash = sha256
          .convert(utf8.encode(_password.text.trim()))
          .toString();
      final qs = await _users
          .where('username', isEqualTo: uname)
          .limit(1)
          .get();
      if (qs.docs.isEmpty) {
        _showError('User not found');
      } else {
        final doc = qs.docs.first;
        final user = AppUser.fromMap(doc.id, doc.data());
        if (user.passwordHash != passHash) {
          _showError('Incorrect password');
        } else if (!user.isActive) {
          _showError('Account is inactive. Please contact administrator.');
        } else {
          _routeByRole(user);
        }
      }
    } catch (e) {
      _showError('Login failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _routeByRole(AppUser user) {
    if (user.role == 'Admin') {
      Navigator.pushReplacementNamed(
        context,
        AdminDashboard.routeName,
        arguments: user.username,
      );
    } else if (user.role == 'Staff') {
      Navigator.pushReplacementNamed(
        context,
        StaffDashboard.routeName,
        arguments: user.username,
      );
    } else {
      // Fallback for legacy users
      _showError('Invalid user role');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 700;
          final width = isWide ? 480.0 : constraints.maxWidth;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Image.asset(
                        'Spandan_logo.jpg',
                        height: 96,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.favorite_border,
                          size: 64,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Spandan Care Center',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Login',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _username,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Enter username'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _password,
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                ),
                                obscureText: true,
                                validator: (v) =>
                                    (v == null || v.trim().length < 4)
                                    ? 'Min 4 chars'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _role,
                                decoration: const InputDecoration(
                                  labelText: 'Role',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Admin',
                                    child: Text('Admin Portal'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Staff',
                                    child: Text('Staff Portal'),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _role = v ?? 'Staff'),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _isLoading ? null : _login,
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Login'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
