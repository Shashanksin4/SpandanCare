import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EditPatientArgs {
  const EditPatientArgs({required this.patientId});
  final String patientId;
}

class EditPatientScreen extends StatefulWidget {
  const EditPatientScreen({super.key, required this.args});
  static const String routeName = '/edit-patient';
  final EditPatientArgs args;

  @override
  State<EditPatientScreen> createState() => _EditPatientScreenState();
}

class _EditPatientScreenState extends State<EditPatientScreen> {
  final _formKey = GlobalKey<FormState>();
  // Personal
  final _name = TextEditingController();
  final _weight = TextEditingController();
  final _age = TextEditingController();
  final _address = TextEditingController();
  final _occupation = TextEditingController();
  final _telephoneNo = TextEditingController();
  String _sex = 'Male';
  String _maritalStatus = 'Single';
  DateTime _dateOfArrival = DateTime.now();
  // Medical
  final _diagnosis = TextEditingController();
  final _doctorName = TextEditingController();
  final _presentComplaint = TextEditingController();
  final _pastHistory = TextEditingController();
  final _parental = TextEditingController();
  // Family
  final _familyName = TextEditingController();
  final _familyMobile = TextEditingController();
  final _familyEmail = TextEditingController();
  final _familyAddress = TextEditingController();
  final _emergencyMemberName = TextEditingController();
  final _emergencyContact = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('patients').doc(widget.args.patientId).get();
      final data = snap.data() ?? {};
      _name.text = (data['name'] as String?) ?? '';
      _weight.text = ((data['weight'] as num?)?.toString() ?? '');
      _age.text = ((data['age'] as num?)?.toString() ?? '');
      _telephoneNo.text = (data['telephoneNo'] as String?) ?? '';
      _address.text = (data['address'] as String?) ?? '';
      _occupation.text = (data['occupation'] as String?) ?? '';
      _sex = (data['sex'] as String?) ?? 'Male';
      _maritalStatus = (data['maritalStatus'] as String?) ?? 'Single';
      _dateOfArrival = DateTime.tryParse((data['dateOfArrival'] as String?) ?? '') ?? DateTime.now();
      _doctorName.text = (data['doctorId'] as String?) ?? '';
      _diagnosis.text = (data['diagnosis'] as String?) ?? '';
      _presentComplaint.text = (data['presentComplaint'] as String?) ?? '';
      _pastHistory.text = (data['pastHistory'] as String?) ?? '';
      _parental.text = (data['parental'] as String?) ?? '';
      _familyName.text = (data['familyName'] as String?) ?? '';
      _familyMobile.text = (data['familyMobile'] as String?) ?? '';
      _familyEmail.text = (data['familyEmail'] as String?) ?? '';
      _familyAddress.text = (data['familyAddress'] as String?) ?? '';
      _emergencyMemberName.text = (data['emergencyMemberName'] as String?) ?? '';
      _emergencyContact.text = (data['emergencyContact'] as String?) ?? '';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _weight.dispose();
    _age.dispose();
    _telephoneNo.dispose();
    _address.dispose();
    _occupation.dispose();
    _doctorName.dispose();
    _diagnosis.dispose();
    _presentComplaint.dispose();
    _pastHistory.dispose();
    _parental.dispose();
    _familyName.dispose();
    _familyMobile.dispose();
    _familyEmail.dispose();
    _familyAddress.dispose();
    _emergencyMemberName.dispose();
    _emergencyContact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Patient')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Patient Information
                    const Text('Patient Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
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
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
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
                    ]),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _telephoneNo,
                      decoration: const InputDecoration(labelText: 'Telephone No. (10 digits) *'),
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        final phoneRegex = RegExp(r'^[0-9]{10}$');
                        if (!phoneRegex.hasMatch(v.trim())) return 'Enter 10-digit phone number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      decoration: const InputDecoration(labelText: 'Address *'),
                      maxLines: 2,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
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
                    ]),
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

                    const SizedBox(height: 24),
                    const Text('Medical Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _doctorName,
                      decoration: const InputDecoration(labelText: 'Doctor Name *'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _diagnosis,
                      decoration: const InputDecoration(labelText: 'Diagnosis *'),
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

                    const SizedBox(height: 24),
                    const Text('Family Member Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _familyName,
                      decoration: const InputDecoration(labelText: 'Family Member Name'),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: TextFormField(
                          controller: _familyMobile,
                          decoration: const InputDecoration(labelText: 'Family Mobile No. (10 digits)'),
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return null;
                            final phoneRegex = RegExp(r'^[0-9]{10}$');
                            if (!phoneRegex.hasMatch(value)) return 'Enter 10-digit phone';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _familyEmail,
                          decoration: const InputDecoration(labelText: 'Family Email'),
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return null;
                            final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                            if (!emailRegex.hasMatch(value)) return 'Enter valid email';
                            return null;
                          },
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _familyAddress,
                      decoration: const InputDecoration(labelText: 'Family Address'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: TextFormField(
                          controller: _emergencyMemberName,
                          decoration: const InputDecoration(labelText: 'Emergency Member Name'),
                          textCapitalization: TextCapitalization.words,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _emergencyContact,
                          decoration: const InputDecoration(labelText: 'Emergency Contact No. (10 digits)'),
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return null;
                            final phoneRegex = RegExp(r'^[0-9]{10}$');
                            if (!phoneRegex.hasMatch(value)) return 'Enter 10-digit phone';
                            return null;
                          },
                        ),
                      ),
                    ]),

                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                      label: Text(_saving ? 'Saving...' : 'Save Changes'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('patients').doc(widget.args.patientId).update({
        // Personal
        'name': _name.text.trim(),
        'weight': double.tryParse(_weight.text.trim()) ?? 0.0,
        'age': int.tryParse(_age.text.trim()) ?? 0,
        'telephoneNo': _telephoneNo.text.trim(),
        'address': _address.text.trim(),
        'occupation': _occupation.text.trim(),
        'sex': _sex,
        'maritalStatus': _maritalStatus,
        'dateOfArrival': _dateOfArrival.toIso8601String(),
        // Medical
        'doctorId': _doctorName.text.trim(),
        'diagnosis': _diagnosis.text.trim(),
        'presentComplaint': _presentComplaint.text.trim(),
        'pastHistory': _pastHistory.text.trim(),
        'parental': _parental.text.trim(),
        // Family
        'familyName': _familyName.text.trim().isEmpty ? null : _familyName.text.trim(),
        'familyMobile': _familyMobile.text.trim().isEmpty ? null : _familyMobile.text.trim(),
        'familyEmail': _familyEmail.text.trim().isEmpty ? null : _familyEmail.text.trim(),
        'familyAddress': _familyAddress.text.trim().isEmpty ? null : _familyAddress.text.trim(),
        'emergencyMemberName': _emergencyMemberName.text.trim().isEmpty ? null : _emergencyMemberName.text.trim(),
        'emergencyContact': _emergencyContact.text.trim().isEmpty ? null : _emergencyContact.text.trim(),
      });
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient updated')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}


