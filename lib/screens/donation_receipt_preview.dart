import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/donation.dart';
// No extra fonts needed; we render "Rs." for currency.

class DonationReceiptPreviewArgs {
  const DonationReceiptPreviewArgs({required this.donation});
  final Donation donation;
}

class DonationReceiptPreviewScreen extends StatelessWidget {
  const DonationReceiptPreviewScreen({super.key, required this.args});
  static const String routeName = '/donation-receipt-preview';
  final DonationReceiptPreviewArgs args;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt Preview')),
      body: PdfPreview(
        build: (format) => _buildPdf(format, args.donation),
        canChangeOrientation: false,
        canChangePageFormat: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: 'SpandanCare_Receipt_${args.donation.id ?? 'donation'}.pdf',
      ),
    );
  }
}

Future<Uint8List> _buildPdf(PdfPageFormat format, Donation d) async {
  final pdf = pw.Document();
  // Load logo from assets if available
  pw.ImageProvider? logo;
  try {
    logo = await imageFromAssetBundle('Spandan_logo.jpg');
  } catch (_) {
    // ignore if not found
  }

  pdf.addPage(
    pw.Page(
      pageFormat: format,
      build: (context) {
        return pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logo != null)
                    pw.Container(
                      width: 42,
                      height: 42,
                      margin: const pw.EdgeInsets.only(right: 10),
                      child: pw.Image(logo),
                    ),
                  pw.Text('Spandan Care Centre', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Text('Donation Receipt', style: pw.TextStyle(fontSize: 16)),
              pw.SizedBox(height: 10),
              pw.Divider(),
              _pdfRow('Receipt No.', _formatReceiptNo(d)),
              _pdfRow('Date', _fmtDate(d.date)),
              pw.SizedBox(height: 8),
              _pdfRow('Donor Name', d.donorName),
              _pdfRow('Address', d.address),
              _pdfRow('Mobile', d.mobileNumber),
              pw.SizedBox(height: 8),
              _pdfRow('Amount', 'Rs. ${d.amount}'),
              _pdfRow('Payment Mode', d.paymentMode),
              if (d.chequeNumber != null && d.chequeNumber!.isNotEmpty)
                _pdfRow('Cheque No.', d.chequeNumber!),
              if (d.bankName != null && d.bankName!.isNotEmpty)
                _pdfRow('Bank Name', d.bankName!),
              if (d.pan != null && d.pan!.isNotEmpty) _pdfRow('PAN', d.pan!),
              pw.SizedBox(height: 24),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text('Received By'),
                    pw.SizedBox(height: 40),
                    pw.Container(width: 160, height: 0.8, color: PdfColors.black),
                  ]),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                    pw.Text('Authorised Signature'),
                    pw.SizedBox(height: 40),
                    pw.Container(width: 180, height: 0.8, color: PdfColors.black),
                  ]),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Text('Thank you for your generous support!', style: const pw.TextStyle(fontSize: 12)),
            ],
          ),
        );
      },
    ),
  );

  return pdf.save();
}

pw.Widget _pdfRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 130, child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
        pw.Expanded(child: pw.Text(value)),
      ],
    ),
  );
}

String _fmtDate(DateTime d) {
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

String _formatReceiptNo(Donation d) {
  final ymd = '${d.date.year}${d.date.month.toString().padLeft(2, '0')}${d.date.day.toString().padLeft(2, '0')}';
  final tail = ((d.id ?? '').hashCode.abs() % 100000).toString().padLeft(5, '0');
  return 'R$ymd$tail';
}


