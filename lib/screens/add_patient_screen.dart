import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/patient.dart';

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
  final TextEditingController _familyName = TextEditingController();
  final TextEditingController _familyMobile = TextEditingController();
  final TextEditingController _familyEmail = TextEditingController();
  final TextEditingController _familyAddress = TextEditingController();
  final TextEditingController _emergencyContact = TextEditingController();
  final TextEditingController _emergencyMemberName = TextEditingController();
  final TextEditingController _presentComplaint = TextEditingController();
  final TextEditingController _pastHistory = TextEditingController();
  final TextEditingController _parental = TextEditingController();

  String _sex = 'Male';
  String _maritalStatus = 'Single';
  DateTime _dateOfArrival = DateTime.now();
  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _patients =>
      FirebaseFirestore.instance.collection('patients');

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
    _familyName.dispose();
    _familyMobile.dispose();
    _familyEmail.dispose();
    _familyAddress.dispose();
    _emergencyContact.dispose();
    _emergencyMemberName.dispose();
    _presentComplaint.dispose();
    _pastHistory.dispose();
    _parental.dispose();
    super.dispose();
  }

  // Family credentials generation removed (no longer used)

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // Family credentials no longer used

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
        kioskIp: null,
        kioskAddress: null,
        familyName: _familyName.text.trim().isEmpty
            ? null
            : _familyName.text.trim(),
        familyMobile: _familyMobile.text.trim().isEmpty
            ? null
            : _familyMobile.text.trim(),
        familyEmail: _familyEmail.text.trim().isEmpty
            ? null
            : _familyEmail.text.trim(),
        familyAddress: _familyAddress.text.trim().isEmpty
            ? null
            : _familyAddress.text.trim(),
        emergencyContact: _emergencyContact.text.trim().isEmpty
            ? null
            : _emergencyContact.text.trim(),
        emergencyMemberName: _emergencyMemberName.text.trim().isEmpty
            ? null
            : _emergencyMemberName.text.trim(),
        presentComplaint: _presentComplaint.text.trim(),
        pastHistory: _pastHistory.text.trim(),
        parental: _parental.text.trim(),
        familyUsername: null,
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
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
                      const Text(
                        'Patient Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Name *'),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final value = v.trim();
                          // Allow letters, spaces, hyphens and dots; at least 2 chars and at least one letter
                          final nameRegex = RegExp(
                            r"^(?=.{2,}$)(?=.*[A-Za-z])[A-Za-z][A-Za-z .'\-]*$",
                          );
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
                              decoration: const InputDecoration(
                                labelText: 'Weight (kg) *',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty)
                                  return 'Required';
                                final w = double.tryParse(v.trim());
                                if (w == null || w <= 0 || w > 500)
                                  return 'Enter valid weight';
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
                              decoration: const InputDecoration(
                                labelText: 'Age *',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                if (v == null) return 'Enter valid age';
                                final value = v.trim();
                                if (value.isEmpty) return 'Required';
                                final age = int.tryParse(value);
                                if (age == null || age <= 0 || age > 120)
                                  return 'Enter valid age (1-120)';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _sex,
                              decoration: const InputDecoration(
                                labelText: 'Sex *',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Male',
                                  child: Text('Male'),
                                ),
                                DropdownMenuItem(
                                  value: 'Female',
                                  child: Text('Female'),
                                ),
                                DropdownMenuItem(
                                  value: 'Other',
                                  child: Text('Other'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _sex = v ?? 'Male'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _address,
                        decoration: const InputDecoration(
                          labelText: 'Address *',
                        ),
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
                              decoration: const InputDecoration(
                                labelText: 'Occupation *',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty)
                                  return 'Required';
                                if (v.trim().length < 2)
                                  return 'Enter valid occupation';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _maritalStatus,
                              decoration: const InputDecoration(
                                labelText: 'Marital Status *',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'Single',
                                  child: Text('Single'),
                                ),
                                DropdownMenuItem(
                                  value: 'Married',
                                  child: Text('Married'),
                                ),
                                DropdownMenuItem(
                                  value: 'Divorced',
                                  child: Text('Divorced'),
                                ),
                                DropdownMenuItem(
                                  value: 'Widowed',
                                  child: Text('Widowed'),
                                ),
                              ],
                              onChanged: (v) => setState(
                                () => _maritalStatus = v ?? 'Single',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _telephoneNo,
                        decoration: const InputDecoration(
                          labelText: 'Telephone No. (10 digits) *',
                        ),
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final phoneRegex = RegExp(r'^[0-9]{10}$');
                          if (!phoneRegex.hasMatch(v.trim())) {
                            return 'Enter 10-digit phone number';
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
                          if (picked != null)
                            setState(() => _dateOfArrival = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date of Arrival *',
                          ),
                          child: Text(
                            '${_dateOfArrival.day}/${_dateOfArrival.month}/${_dateOfArrival.year}',
                          ),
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
                      const Text(
                        'Medical Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _diagnosis,
                        decoration: const InputDecoration(
                          labelText: 'Diagnosis *',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _doctorId,
                        decoration: const InputDecoration(
                          labelText: 'Doctor Name *',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _presentComplaint,
                        decoration: const InputDecoration(
                          labelText: 'Present Complaint *',
                        ),
                        maxLines: 2,
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pastHistory,
                        decoration: const InputDecoration(
                          labelText: 'Past History *',
                        ),
                        maxLines: 2,
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _parental,
                        decoration: const InputDecoration(
                          labelText: 'Parental History *',
                        ),
                        maxLines: 2,
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                      const Text(
                        'Family Member Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _familyName,
                        decoration: const InputDecoration(
                          labelText: 'Family Member Name',
                        ),
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _familyMobile,
                              decoration: const InputDecoration(
                                labelText: 'Family Mobile No. (10 digits)',
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return null;
                                final phoneRegex = RegExp(r'^[0-9]{10}$');
                                if (!phoneRegex.hasMatch(value))
                                  return 'Enter 10-digit phone';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _familyEmail,
                              decoration: const InputDecoration(
                                labelText: 'Family Email',
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return null;
                                final emailRegex = RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                );
                                if (!emailRegex.hasMatch(value))
                                  return 'Enter valid email';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _familyAddress,
                        decoration: const InputDecoration(
                          labelText: 'Family Address',
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _emergencyMemberName,
                              decoration: const InputDecoration(
                                labelText: 'Emergency Member Name',
                              ),
                              textCapitalization: TextCapitalization.words,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _emergencyContact,
                              decoration: const InputDecoration(
                                labelText: 'Emergency Contact No. (10 digits)',
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return null;
                                final phoneRegex = RegExp(r'^[0-9]{10}$');
                                if (!phoneRegex.hasMatch(value))
                                  return 'Enter 10-digit phone';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isLoading ? null : _submit,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add),
                label: Text(_isLoading ? 'Adding Patient...' : 'Add Patient'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
