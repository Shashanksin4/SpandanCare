import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/donation.dart';
import 'donation_receipt_preview.dart';

class DonateDialog extends StatefulWidget {
  const DonateDialog({super.key, required this.donation});
  final Donation donation;

  @override
  State<DonateDialog> createState() => _DonateDialogState();
}

class _DonateDialogState extends State<DonateDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _donorName = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _mobile = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  String _paymentMode = 'UPI'; // Default for patient donations
  final TextEditingController _chequeNumber = TextEditingController();
  final TextEditingController _bankName = TextEditingController();
  final TextEditingController _pan = TextEditingController();

  bool _isLoading = false;

  CollectionReference<Map<String, Object?>> get _donations =>
      FirebaseFirestore.instance.collection('donations');

  @override
  void dispose() {
    _donorName.dispose();
    _address.dispose();
    _mobile.dispose();
    _amount.dispose();
    _chequeNumber.dispose();
    _bankName.dispose();
    _pan.dispose();
    super.dispose();
  }

  Future<void> _submitDonation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final donation = Donation(
        donorName: _donorName.text.trim(),
        address: _address.text.trim(),
        mobileNumber: _mobile.text.trim(),
        date: DateTime.now(),
        amount: num.tryParse(_amount.text.trim()) ?? 0,
        paymentMode: _paymentMode,
        chequeNumber: _paymentMode == 'Cheque' ? (_chequeNumber.text.trim().isEmpty ? null : _chequeNumber.text.trim()) : null,
        bankName: _paymentMode != 'Cash' ? (_bankName.text.trim().isEmpty ? null : _bankName.text.trim()) : null,
        pan: _pan.text.trim().isEmpty ? null : _pan.text.trim(),
        purpose: widget.donation.purpose,
        isOpen: false, // Donation from patient is closed
      );

      await _donations.add(donation.toMap());

      if (!mounted) return;

      final savedDonation = Donation(
        donorName: donation.donorName,
        address: donation.address,
        mobileNumber: donation.mobileNumber,
        date: donation.date,
        amount: donation.amount,
        paymentMode: donation.paymentMode,
        chequeNumber: donation.chequeNumber,
        bankName: donation.bankName,
        pan: donation.pan,
        purpose: donation.purpose,
        isOpen: donation.isOpen,
      );

      Navigator.of(context).pop(); // Close donate dialog
      
      // Show receipt preview
      Navigator.pushNamed(
        context,
        DonationReceiptPreviewScreen.routeName,
        arguments: DonationReceiptPreviewArgs(donation: savedDonation),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you for your donation!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting donation: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Make a Donation', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Divider(),
                Text('Purpose: ${widget.donation.purpose ?? 'General Donation'}', 
                  style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 16),
                TextFormField(
                  controller: _donorName,
                  decoration: InputDecoration(labelText: 'Your Name *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  decoration: InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: _mobile,
                  decoration: InputDecoration(labelText: 'Mobile Number'),
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v != null && v.trim().isNotEmpty) {
                      final phoneRegex = RegExp(r'^[0-9]{8,15}$');
                      if (!phoneRegex.hasMatch(v.trim())) {
                        return 'Enter valid phone number (8-15 digits)';
                      }
                    }
                    return null;
                  },
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  decoration: InputDecoration(labelText: 'Amount (₹) *'),
                  keyboardType: TextInputType.number,
                  validator: (v) => (v == null || (num.tryParse(v) ?? 0) <= 0)
                      ? 'Enter amount'
                      : null,
                ),
                SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _paymentMode,
                  decoration: InputDecoration(labelText: 'Payment Mode'),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'Cheque', child: Text('Cheque')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _paymentMode = v ?? 'Cash'),
                ),
                SizedBox(height: 12),
                if (_paymentMode == 'Cheque')
                  TextFormField(
                    controller: _chequeNumber,
                    decoration: InputDecoration(labelText: 'Cheque Number'),
                  ),
                if (_paymentMode == 'Cheque') SizedBox(height: 12),
                if (_paymentMode != 'Cash')
                  TextFormField(
                    controller: _bankName,
                    decoration: InputDecoration(labelText: 'Bank Name'),
                  ),
                if (_paymentMode != 'Cash') SizedBox(height: 12),
                TextFormField(
                  controller: _pan,
                  decoration: InputDecoration(labelText: 'PAN'),
                ),
                SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('Cancel'),
                    ),
                    SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isLoading ? null : _submitDonation,
                      child: _isLoading ? SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text('Donate'),
                      style: FilledButton.styleFrom(backgroundColor: Colors.teal),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

