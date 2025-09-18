import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/donation.dart';
import 'donation_detail_screen.dart';

class DonationsScreen extends StatefulWidget {
  const DonationsScreen({super.key});
  static const String routeName = '/donations';

  @override
  State<DonationsScreen> createState() => _DonationsScreenState();
}

class _DonationsScreenState extends State<DonationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _donorName = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _mobile = TextEditingController();
  DateTime _date = DateTime.now();
  final TextEditingController _amount = TextEditingController();
  String _paymentMode = 'Cash';
  final TextEditingController _cheque = TextEditingController();
  final TextEditingController _pan = TextEditingController();
  String? _purpose;

  CollectionReference<Map<String, Object?>> get _donations =>
      FirebaseFirestore.instance.collection('donations');

  @override
  void dispose() {
    _tabController.dispose();
    _donorName.dispose();
    _address.dispose();
    _mobile.dispose();
    _amount.dispose();
    _cheque.dispose();
    _pan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final donation = Donation(
      donorName: _donorName.text.trim(),
      address: _address.text.trim(),
      mobileNumber: _mobile.text.trim(),
      date: _date,
      amount: num.tryParse(_amount.text.trim()) ?? 0,
      paymentMode: _paymentMode,
      chequeNumber: _paymentMode == 'Cheque' ? _cheque.text.trim() : null,
      pan: _pan.text.trim().isEmpty ? null : _pan.text.trim(),
      purpose: _purpose,
    );
    await _donations.add(donation.toMap());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Donation added')),
    );
    _formKey.currentState!.reset();
    setState(() {
      _paymentMode = 'Cash';
      _date = DateTime.now();
      _purpose = null;
    });
    _donorName.clear();
    _address.clear();
    _mobile.clear();
    _amount.clear();
    _cheque.clear();
    _pan.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'New Donation'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isWide = constraints.maxWidth > 700;
          final double maxContentWidth = isWide ? 720 : constraints.maxWidth;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _SummaryRow(collection: _donations),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildFormCard(),
                          _buildListCard(),
                        ],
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

  Widget _buildListCard() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: _donations.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No donations yet'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final d = Donation.fromMap(docs[index].id, docs[index].data());
              return ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text('${d.donorName.isEmpty ? 'Anonymous' : d.donorName} • ₹${d.amount}'),
                subtitle: Text('${d.paymentMode} • ${_fmtDate(d.date)}${d.purpose != null ? ' • ${d.purpose}' : ''}'),
                trailing: d.chequeNumber != null ? Text('Chq: ${d.chequeNumber}') : null,
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    DonationDetailScreen.routeName,
                    arguments: DonationDetailArgs(donation: d),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFormCard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: const [
                  Icon(Icons.add, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Record New Donation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _donorName,
                  decoration: const InputDecoration(labelText: 'Donor Name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mobile,
                  decoration: const InputDecoration(labelText: 'Mobile Number'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _amount,
                        decoration: const InputDecoration(labelText: 'Amount (₹)'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (v == null || (num.tryParse(v) ?? 0) <= 0)
                            ? 'Enter amount'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                            initialDate: _date,
                          );
                          if (picked != null) setState(() => _date = picked);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date'),
                          child: Text(_fmtDate(_date)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _paymentMode,
                  decoration: const InputDecoration(labelText: 'Payment Mode'),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'Cheque', child: Text('Cheque')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _paymentMode = v ?? 'Cash'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _purpose,
                  decoration: const InputDecoration(labelText: 'Purpose'),
                  items: const [
                    DropdownMenuItem(value: 'General', child: Text('General')),
                    DropdownMenuItem(value: 'Medication', child: Text('Medication')),
                    DropdownMenuItem(value: 'Equipment', child: Text('Equipment')),
                    DropdownMenuItem(value: 'Patient Support', child: Text('Patient Support')),
                  ],
                  onChanged: (v) => setState(() => _purpose = v),
                ),
                const SizedBox(height: 12),
                if (_paymentMode == 'Cheque')
                  TextFormField(
                    controller: _cheque,
                    decoration: const InputDecoration(labelText: 'Cheque No.'),
                  ),
                if (_paymentMode == 'Cheque') const SizedBox(height: 12),
                TextFormField(
                  controller: _pan,
                  decoration: const InputDecoration(labelText: 'PAN'),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.save),
                  label: const Text('Record Donation'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.collection});
  final CollectionReference<Map<String, Object?>> collection;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
      stream: collection.snapshots(),
      builder: (context, snapshot) {
        num total = 0;
        num monthTotal = 0;
        if (snapshot.hasData) {
          final docs = snapshot.data!.docs;
          final now = DateTime.now();
          for (final doc in docs) {
            final d = Donation.fromMap(doc.id, doc.data());
            total += d.amount;
            if (d.date.year == now.year && d.date.month == now.month) {
              monthTotal += d.amount;
            }
          }
        }
        return Row(
          children: [
            Expanded(child: _SummaryCard(title: 'Total Donations', amount: total, color: Colors.green)),
            const SizedBox(width: 12),
            Expanded(child: _SummaryCard(title: 'This Month', amount: monthTotal, color: Colors.blue)),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.amount, required this.color});
  final String title;
  final num amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withOpacity(0.9),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            Text('₹${_formatAmount(amount)}',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  String _formatAmount(num a) {
    if (a >= 1000) {
      final k = (a / 1000).toStringAsFixed(0);
      return '${k}K';
    }
    return a.toString();
  }
}


