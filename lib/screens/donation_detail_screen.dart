import 'package:flutter/material.dart';
import '../models/donation.dart';
import 'donation_receipt_preview.dart';

class DonationDetailArgs {
  const DonationDetailArgs({required this.donation});
  final Donation donation;
}

class DonationDetailScreen extends StatelessWidget {
  const DonationDetailScreen({super.key, required this.args});
  static const String routeName = '/donation-detail';
  final DonationDetailArgs args;

  @override
  Widget build(BuildContext context) {
    final d = args.donation;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation Details'),
        actions: [
          IconButton(
            tooltip: 'Print / Share',
            icon: const Icon(Icons.print),
            onPressed: () {
              Navigator.pushNamed(
                context,
                DonationReceiptPreviewScreen.routeName,
                arguments: DonationReceiptPreviewArgs(donation: d),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _row('Donor Name', d.donorName),
          _row('Address', d.address),
          _row('Mobile', d.mobileNumber),
          _row('Date', _fmtDate(d.date)),
          _row('Amount', '₹${d.amount}'),
          _row('Payment Mode', d.paymentMode),
          if (d.chequeNumber != null && d.chequeNumber!.isNotEmpty) _row('Cheque No.', d.chequeNumber!),
          if (d.bankName != null && d.bankName!.isNotEmpty) _row('Bank Name', d.bankName!),
          if (d.pan != null && d.pan!.isNotEmpty) _row('PAN', d.pan!),
          if (d.id != null) _row('Ref Id', d.id!),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Card(
      child: ListTile(
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }

  String _fmtDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}


