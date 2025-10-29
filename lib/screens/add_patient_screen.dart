import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../models/app_user.dart';

class AddPatientScreen extends StatefulWidget {
  const AddPatientScreen({super.key});
  static const String routeName = '/add-patient';

  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _age = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _occupation = TextEditingController();
  final TextEditingController _telephoneNo = TextEditingController();
  final TextEditingController _weight = TextEditingController();
  final TextEditingController _diagnosis = TextEditingController();
  final TextEditingController _doctorId = TextEditingController();
  final TextEditingController _kioskIp = TextEditingController();
  final TextEditingController _kioskAddress = TextEditingController();
  final TextEditingController _presentComplaint = TextEditingController();
  final TextEditingController _pastHistory = TextEditingController();
  final TextEditingController _parental = TextEditingController();
  
  String _sex = 'Male';
  String _maritalStatus = 'Single';
  DateTime _dateOfArrival = DateTime.now();
  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _patients =>
      FirebaseFirestore.instance.collection('patients');
  CollectionReference<Map<String, Object?>> get _users =>
      FirebaseFirestore.instance.collection('users');

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _address.dispose();
    _occupation.dispose();
    _telephoneNo.dispose();
    _weight.dispose();
    _diagnosis.dispose();
    _doctorId.dispose();
    _kioskIp.dispose();
    _kioskAddress.dispose();
    _presentComplaint.dispose();
    _pastHistory.dispose();
    _parental.dispose();
    super.dispose();
  }

  String _generateFamilyUsername(String patientName) {
    final cleanName = patientName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    return '${cleanName.substring(0, cleanName.length > 6 ? 6 : cleanName.length)}$timestamp';
  }

  String _generateFamilyPassword() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(8, (index) => chars[(random + index) % chars.length]).join();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    
    try {
      final familyUsername = _generateFamilyUsername(_name.text.trim());
      final familyPassword = _generateFamilyPassword();
      
      final patient = Patient(
        name: _name.text.trim(),
        age: int.tryParse(_age.text.trim()) ?? 0,
        address: _address.text.trim(),
        sex: _sex,
        maritalStatus: _maritalStatus,
        occupation: _occupation.text.trim(),
        dateOfArrival: _dateOfArrival,
        diagnosis: _diagnosis.text.trim(),
        doctorId: _doctorId.text.trim(),
        telephoneNo: _telephoneNo.text.trim(),
        weight: double.tryParse(_weight.text.trim()) ?? 0.0,
        kioskIp: _kioskIp.text.trim().isEmpty ? null : _kioskIp.text.trim(),
        kioskAddress: _kioskAddress.text.trim().isEmpty ? null : _kioskAddress.text.trim(),
        presentComplaint: _presentComplaint.text.trim(),
        pastHistory: _pastHistory.text.trim(),
        parental: _parental.text.trim(),
        familyUsername: null, // Family role removed
        familyPassword: null,
      );

      // Add patient to Firestore
      await _patients.add(patient.toMap());

      if (!mounted) return;
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Patient added successfully')),
      );
      
      // Go back to previous screen
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add New Patient')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Patient Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Name *'),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final value = v.trim();
                          // Allow letters, spaces, hyphens and dots; at least 2 chars and at least one letter
                          final nameRegex = RegExp(r"^(?=.{2,}$)(?=.*[A-Za-z])[A-Za-z][A-Za-z .'\-]*$");
                          if (!nameRegex.hasMatch(value)) {
                            return 'Enter a valid name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _weight,
                              decoration: const InputDecoration(labelText: 'Weight (kg) *'),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Required';
                                final w = double.tryParse(v.trim());
                                if (w == null || w <= 0 || w > 500) return 'Enter valid weight';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _age,
                              decoration: const InputDecoration(labelText: 'Age *'),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (v == null) return 'Enter valid age';
                                final value = v.trim();
                                if (value.isEmpty) return 'Required';
                                final age = int.tryParse(value);
                                if (age == null || age <= 0 || age > 120) return 'Enter valid age (1-120)';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _sex,
                              decoration: const InputDecoration(labelText: 'Sex *'),
                              items: const [
                                DropdownMenuItem(value: 'Male', child: Text('Male')),
                                DropdownMenuItem(value: 'Female', child: Text('Female')),
                                DropdownMenuItem(value: 'Other', child: Text('Other')),
                              ],
                              onChanged: (v) => setState(() => _sex = v ?? 'Male'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _address,
                        decoration: const InputDecoration(labelText: 'Address *'),
                        maxLines: 2,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          if (v.trim().length < 5) return 'Enter full address';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _occupation,
                              decoration: const InputDecoration(labelText: 'Occupation *'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Required';
                                if (v.trim().length < 2) return 'Enter valid occupation';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _maritalStatus,
                              decoration: const InputDecoration(labelText: 'Marital Status *'),
                              items: const [
                                DropdownMenuItem(value: 'Single', child: Text('Single')),
                                DropdownMenuItem(value: 'Married', child: Text('Married')),
                                DropdownMenuItem(value: 'Divorced', child: Text('Divorced')),
                                DropdownMenuItem(value: 'Widowed', child: Text('Widowed')),
                              ],
                              onChanged: (v) => setState(() => _maritalStatus = v ?? 'Single'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _telephoneNo,
                        decoration: const InputDecoration(labelText: 'Telephone No. *'),
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          // Validate phone number (digits only, 8-15 digits)
                          final phoneRegex = RegExp(r'^[0-9]{8,15}$');
                          if (!phoneRegex.hasMatch(v.trim())) {
                            return 'Enter valid phone number (8-15 digits)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                            initialDate: _dateOfArrival,
                          );
                          if (picked != null) setState(() => _dateOfArrival = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date of Arrival *'),
                          child: Text('${_dateOfArrival.day}/${_dateOfArrival.month}/${_dateOfArrival.year}'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Medical Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _diagnosis,
                        decoration: const InputDecoration(labelText: 'Diagnosis *'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _doctorId,
                        decoration: const InputDecoration(labelText: 'Doctor ID *'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _presentComplaint,
                        decoration: const InputDecoration(labelText: 'Present Complaint *'),
                        maxLines: 2,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pastHistory,
                        decoration: const InputDecoration(labelText: 'Past History *'),
                        maxLines: 2,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _parental,
                        decoration: const InputDecoration(labelText: 'Parental History *'),
                        maxLines: 2,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Kiosk Information (Optional)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _kioskIp,
                        decoration: const InputDecoration(labelText: 'Kiosk IP'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final value = v?.trim() ?? '';
                          if (value.isEmpty) return null; // optional
                          final ipRegex = RegExp(r'^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$');
                          if (!ipRegex.hasMatch(value)) return 'Enter valid IPv4 like 192.168.1.10';
                          final parts = value.split('.').map(int.parse).toList();
                          if (parts.any((p) => p < 0 || p > 255)) return 'Enter valid IPv4';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _kioskAddress,
                        decoration: const InputDecoration(labelText: 'Kiosk Address'),
                        maxLines: 2,
                        validator: (v) {
                          if ((v ?? '').isEmpty) return null; // optional
                          if (v!.trim().length < 3) return 'Enter valid kiosk address';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isLoading ? null : _submit,
                icon: _isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.person_add),
                label: Text(_isLoading ? 'Adding Patient...' : 'Add Patient'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
