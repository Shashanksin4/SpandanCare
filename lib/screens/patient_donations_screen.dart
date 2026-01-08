import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/donation.dart';
import 'donation_detail_screen.dart';
import 'donate_dialog.dart';

class PatientDonationsScreen extends StatelessWidget {
  const PatientDonationsScreen({super.key});
  static const String routeName = '/patient-donations';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation Campaigns'),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, Object?>>>(
        stream: FirebaseFirestore.instance
            .collection('donations')
            .where('isOpen', isEqualTo: true)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final docs = snapshot.data?.docs ?? [];
          final openDonations = docs.map((doc) => Donation.fromMap(doc.id, doc.data())).toList();

          if (openDonations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.volunteer_activism, size: 64, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text('No donation campaigns available', 
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('Check back later for donation opportunities',
                    style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Summary Card
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal[400]!, Colors.teal[600]!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      'Open Donation Campaigns',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '${openDonations.length} campaign${openDonations.length > 1 ? 's' : ''} accepting donations',
                      style: TextStyle(color: Colors.white.withOpacity(0.9)),
                    ),
                  ],
                ),
              ),
              
              // Donations List
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: openDonations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final donation = openDonations[index];
                    return Card(
                      elevation: 2,
                      child: InkWell(
                        onTap: () => _showDonationDetails(context, donation),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      donation.purpose ?? 'General Donation',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'OPEN',
                                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.person, size: 16, color: Colors.grey[600]),
                                  SizedBox(width: 4),
                                  Text('Donor: ${donation.donorName.isEmpty ? 'Anonymous' : donation.donorName}',
                                    style: TextStyle(color: Colors.grey[700])),
                                ],
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                                  SizedBox(width: 4),
                                  Text('Date: ${_formatDate(donation.date)}',
                                    style: TextStyle(color: Colors.grey[700])),
                                ],
                              ),
                              SizedBox(height: 8),
                              Divider(),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '₹${donation.amount}',
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: () => _showDonateDialog(context, donation),
                                    icon: Icon(Icons.volunteer_activism),
                                    label: Text('Donate'),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDonationDetails(BuildContext context, Donation donation) {
    Navigator.pushNamed(
      context,
      DonationDetailScreen.routeName,
      arguments: DonationDetailArgs(donation: donation),
    );
  }

  void _showDonateDialog(BuildContext context, Donation donation) {
    showDialog(
      context: context,
      builder: (context) => DonateDialog(donation: donation),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}







