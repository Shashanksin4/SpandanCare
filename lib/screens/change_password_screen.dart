import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

class ChangePasswordArgs {
  const ChangePasswordArgs({required this.username});
  final String username;
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.args});
  static const String routeName = '/change-password';
  final ChangePasswordArgs args;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _users =>
      FirebaseFirestore.instance.collection('users');

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final uname = widget.args.username.trim().toLowerCase();
      final currentHash = sha256.convert(utf8.encode(_current.text.trim())).toString();
      final nextHash = sha256.convert(utf8.encode(_next.text.trim())).toString();

      final qs = await _users.where('username', isEqualTo: uname).limit(1).get();
      if (qs.docs.isEmpty) {
        _show('User not found');
        return;
      }
      final doc = qs.docs.first;
      final data = doc.data();
      if (data['passwordHash'] != currentHash) {
        _show('Current password is incorrect');
        return;
      }
      await _users.doc(doc.id).update({'passwordHash': nextHash});
      if (!mounted) return;
      _show('Password changed successfully');
      Navigator.pop(context);
    } catch (e) {
      _show('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _current,
                decoration: const InputDecoration(labelText: 'Current Password'),
                obscureText: true,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _next,
                decoration: const InputDecoration(labelText: 'New Password'),
                obscureText: true,
                validator: (v) => (v == null || v.trim().length < 6) ? 'Min 6 chars' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                decoration: const InputDecoration(labelText: 'Confirm New Password'),
                obscureText: true,
                validator: (v) => (v != _next.text) ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isLoading ? null : _updatePassword,
                child: _isLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Update Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
