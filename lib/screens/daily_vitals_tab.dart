import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/daily_vitals.dart';

class DailyVitalsTab extends StatefulWidget {
  const DailyVitalsTab({super.key, required this.patientId, this.isStaff = false, this.currentUsername});
  final String patientId;
  final bool isStaff;
  final String? currentUsername;

  @override
  State<DailyVitalsTab> createState() => _DailyVitalsTabState();
}

class _DailyVitalsTabState extends State<DailyVitalsTab> {
  CollectionReference<Map<String, Object?>> get _vitals =>
      FirebaseFirestore.instance.collection('daily_vitals');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _vitals.where('patientId', isEqualTo: widget.patientId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text('Error loading vitals: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final vitals = snapshot.data?.docs
              .map((doc) => DailyVitals.fromMap(doc.id, doc.data()))
              .toList() ?? [];

          // Sort vitals by date in descending order (newest first)
          vitals.sort((a, b) => b.date.compareTo(a.date));

          if (vitals.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.monitor_heart, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No vitals recorded'),
                  Text('Tap + to add daily vitals'),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Summary Cards
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Latest Pulse',
                        vitals.first.pulseDisplay,
                        Icons.favorite,
                        Colors.red,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Latest BP',
                        vitals.first.bloodPressure,
                        Icons.speed,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Latest Output',
                        vitals.first.urineOutputDisplay,
                        Icons.water_drop,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              // Vitals Table
              Expanded(
                child: _buildVitalsTable(vitals),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddVitalsDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildVitalsTable(List<DailyVitals> vitals) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 20,
        headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
        columns: [
          const DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Time', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Pulse\n(bpm)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Blood Pressure\n(mmHg)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Temp\n(°F)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Respiration\n(bpm)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Bowel', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Total Feeding\n(ml)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Input\n(ml)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Urine Output\n(ml)', style: TextStyle(fontWeight: FontWeight.bold))),
          const DataColumn(label: Text('Recorded By', style: TextStyle(fontWeight: FontWeight.bold))),
          if (!widget.isStaff)
            const DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: vitals.map((vital) => DataRow(
          cells: [
            DataCell(Text('${vital.date.day}/${vital.date.month}/${vital.date.year}')),
            DataCell(Text(_formatTime(vital.recordedTime))),
            DataCell(Text(vital.pulseDisplay,
                style: TextStyle(color: vital.isValidPulse ? null : Colors.red))),
            DataCell(Text(vital.bloodPressure,
                style: TextStyle(color: vital.isValidBP ? null : Colors.red))),
            DataCell(Text(vital.temperatureDisplay,
                style: TextStyle(color: vital.isValidTemperature ? null : Colors.red))),
            DataCell(Text(vital.respirationDisplay,
                style: TextStyle(color: vital.isValidRespiration ? null : Colors.red))),
            DataCell(Text(vital.bowelMovementDisplay)),
            DataCell(Text(vital.totalFeedingDisplay)),
            DataCell(Text(vital.inputDisplay)),
            DataCell(Text(vital.urineOutputDisplay)),
            DataCell(Text(vital.recordedBy ?? 'Unknown')),
            if (!widget.isStaff)
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 16),
                    onPressed: () => _showEditVitalsDialog(context, vital),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                    onPressed: () => _deleteVitals(vital),
                  ),
                ],
              )),
          ],
        )).toList(),
      ),
    );
  }

  void _showAddVitalsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddVitalsDialog(
        patientId: widget.patientId,
        isStaff: widget.isStaff,
        currentUsername: widget.currentUsername,
      ),
    );
  }

  void _showEditVitalsDialog(BuildContext context, DailyVitals vital) {
    if (widget.isStaff) return; // Staff cannot edit
    showDialog(
      context: context,
      builder: (context) => AddVitalsDialog(
        patientId: widget.patientId,
        existingVital: vital,
        isStaff: widget.isStaff,
        currentUsername: widget.currentUsername,
      ),
    );
  }

  void _deleteVitals(DailyVitals vital) async {
    if (widget.isStaff) return; // Staff cannot delete
    try {
      await _vitals.doc(vital.vitalsId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vitals deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting vitals: $e')),
        );
      }
    }
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class AddVitalsDialog extends StatefulWidget {
  const AddVitalsDialog({super.key, required this.patientId, this.existingVital, this.isStaff = false, this.currentUsername});
  final String patientId;
  final DailyVitals? existingVital;
  final bool isStaff;
  final String? currentUsername;

  @override
  State<AddVitalsDialog> createState() => _AddVitalsDialogState();
}

class _AddVitalsDialogState extends State<AddVitalsDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _pulseController = TextEditingController();
  final TextEditingController _systolicBPController = TextEditingController();
  final TextEditingController _diastolicBPController = TextEditingController();
  final TextEditingController _temperatureController = TextEditingController();
  final TextEditingController _respirationController = TextEditingController();
  final TextEditingController _totalFeedingController = TextEditingController();
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _urineOutputController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _recordedByController = TextEditingController();
  
  String _bowelMovement = 'None';

  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _vitals =>
      FirebaseFirestore.instance.collection('daily_vitals');

  @override
  void initState() {
    super.initState();
    if (widget.existingVital != null) {
      _populateFields();
    } else if (widget.currentUsername != null) {
      // Pre-fill recordedBy with current username
      _recordedByController.text = widget.currentUsername!;
    }
  }

  void _populateFields() {
    final vital = widget.existingVital!;
    _pulseController.text = vital.pulse?.toString() ?? '';
    _systolicBPController.text = vital.systolicBP?.toString() ?? '';
    _diastolicBPController.text = vital.diastolicBP?.toString() ?? '';
    _temperatureController.text = vital.temperature?.toString() ?? '';
    _respirationController.text = vital.respiration?.toString() ?? '';
    _bowelMovement = vital.bowelMovement ?? 'None';
    _totalFeedingController.text = vital.totalFeeding?.toString() ?? '';
    _inputController.text = vital.input?.toString() ?? '';
    _urineOutputController.text = vital.urineOutput?.toString() ?? '';
    _notesController.text = vital.notes ?? '';
    _recordedByController.text = vital.recordedBy ?? '';
    _selectedDate = vital.date;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 600;
    
    return Dialog(
      child: Container(
        width: isMobile ? screenWidth * 0.95 : screenWidth * 0.8,
        height: isMobile ? screenHeight * 0.95 : screenHeight * 0.85,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.existingVital != null ? 'Edit Daily Vitals' : 'Add Daily Vitals',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Date Selection
                      ListTile(
                        title: Text('Date: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 365)),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _selectedDate = date);
                          }
                        },
                      ),
                      const Divider(),

                      // Vital Signs Input
                      const Text('Vital Signs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _pulseController,
                              decoration: const InputDecoration(
                                labelText: 'Pulse (bpm)',
                                hintText: 'e.g., 72',
                                suffixText: 'bpm',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final pulse = int.tryParse(value);
                                if (pulse == null) return 'Enter valid number';
                                if (pulse < 40 || pulse > 200) return 'Pulse should be 40-200 bpm';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _systolicBPController,
                              decoration: const InputDecoration(
                                labelText: 'Systolic BP',
                                hintText: 'e.g., 120',
                                suffixText: 'mmHg',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final bp = int.tryParse(value);
                                if (bp == null) return 'Enter valid number';
                                if (bp < 70 || bp > 250) return 'Systolic BP should be 70-250 mmHg';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _diastolicBPController,
                              decoration: const InputDecoration(
                                labelText: 'Diastolic BP',
                                hintText: 'e.g., 80',
                                suffixText: 'mmHg',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final bp = int.tryParse(value);
                                if (bp == null) return 'Enter valid number';
                                if (bp < 40 || bp > 150) return 'Diastolic BP should be 40-150 mmHg';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Temperature, Respiration, Bowel Movement
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _temperatureController,
                              decoration: const InputDecoration(
                                labelText: 'Temperature',
                                hintText: 'e.g., 98.6',
                                suffixText: '°F',
                              ),
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final temp = double.tryParse(value);
                                if (temp == null) return 'Enter valid number';
                                if (temp < 95 || temp > 105) return 'Temperature should be 95-105°F';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _respirationController,
                              decoration: const InputDecoration(
                                labelText: 'Respiration',
                                hintText: 'e.g., 18',
                                suffixText: 'bpm',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final resp = int.tryParse(value);
                                if (resp == null) return 'Enter valid number';
                                if (resp < 12 || resp > 30) return 'Respiration should be 12-30 bpm';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _bowelMovement,
                              decoration: const InputDecoration(
                                labelText: 'Bowel Movement',
                              ),
                              items: const [
                                DropdownMenuItem(value: 'Normal', child: Text('Normal')),
                                DropdownMenuItem(value: 'Loose', child: Text('Loose')),
                                DropdownMenuItem(value: 'Constipated', child: Text('Constipated')),
                                DropdownMenuItem(value: 'None', child: Text('None')),
                              ],
                              onChanged: (value) => setState(() => _bowelMovement = value ?? 'Normal'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Fluid Intake and Output
                      const Text('Fluid Intake & Output', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _totalFeedingController,
                              decoration: const InputDecoration(
                                labelText: 'Total Feeding',
                                hintText: 'e.g., 1500',
                                suffixText: 'ml',
                              ),
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final feeding = double.tryParse(value);
                                if (feeding == null) return 'Enter valid number';
                                if (feeding < 0) return 'Cannot be negative';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _inputController,
                              decoration: const InputDecoration(
                                labelText: 'Input',
                                hintText: 'e.g., 2000',
                                suffixText: 'ml',
                              ),
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final input = double.tryParse(value);
                                if (input == null) return 'Enter valid number';
                                if (input < 0) return 'Cannot be negative';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _urineOutputController,
                              decoration: const InputDecoration(
                                labelText: 'Urine Output',
                                hintText: 'e.g., 1800',
                                suffixText: 'ml',
                              ),
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value?.isEmpty == true || value == null) return null;
                                final output = double.tryParse(value);
                                if (output == null) return 'Enter valid number';
                                if (output < 0) return 'Cannot be negative';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Additional Information
                      const Text('Additional Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _recordedByController,
                        decoration: const InputDecoration(
                          labelText: 'Recorded By (Doctor/Nurse ID)',
                          hintText: 'e.g., Dr. Smith',
                        ),
                        enabled: !widget.isStaff,
                        validator: (value) => null,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Notes (Optional)',
                          hintText: 'Additional observations...',
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveVitals,
                  child: _isLoading ? const CircularProgressIndicator() : const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveVitals() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final vital = DailyVitals(
        patientId: widget.patientId,
        date: _selectedDate,
        pulse: _pulseController.text.trim().isEmpty ? null : int.tryParse(_pulseController.text.trim()),
        systolicBP: _systolicBPController.text.trim().isEmpty ? null : int.tryParse(_systolicBPController.text.trim()),
        diastolicBP: _diastolicBPController.text.trim().isEmpty ? null : int.tryParse(_diastolicBPController.text.trim()),
        temperature: _temperatureController.text.trim().isEmpty ? null : double.tryParse(_temperatureController.text.trim()),
        bowelMovement: _bowelMovement,
        respiration: _respirationController.text.trim().isEmpty ? null : int.tryParse(_respirationController.text.trim()),
        totalFeeding: _totalFeedingController.text.trim().isEmpty ? null : double.tryParse(_totalFeedingController.text.trim()),
        input: _inputController.text.trim().isEmpty ? null : double.tryParse(_inputController.text.trim()),
        urineOutput: _urineOutputController.text.trim().isEmpty ? null : double.tryParse(_urineOutputController.text.trim()),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        recordedBy: _recordedByController.text.trim().isEmpty ? null : _recordedByController.text.trim(),
        recordedTime: widget.existingVital?.recordedTime ?? DateTime.now(),
      );

      if (widget.existingVital != null && !widget.isStaff) {
        // Update existing vital (only admin can edit)
        await _vitals.doc(widget.existingVital!.vitalsId).update(vital.toMap());
      } else if (!widget.isStaff) {
        // Add new vital as admin
        await _vitals.add(vital.toMap());
      } else {
        // Staff can only add new vitals
        await _vitals.add(vital.toMap());
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.existingVital != null
            ? 'Vitals updated successfully'
            : 'Vitals saved successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving vitals: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _systolicBPController.dispose();
    _diastolicBPController.dispose();
    _temperatureController.dispose();
    _respirationController.dispose();
    _totalFeedingController.dispose();
    _inputController.dispose();
    _urineOutputController.dispose();
    _notesController.dispose();
    _recordedByController.dispose();
    super.dispose();
  }
}
