import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HistoryDetailsPage extends StatelessWidget {
  final String date;
  final String totalEarnings;
  final String totalOrders;

  const HistoryDetailsPage({
    super.key,
    required this.date,
    required this.totalEarnings,
    required this.totalOrders,
  });

  @override
  Widget build(BuildContext context) {
    // Mock data for users/orders on this day
    final List<Map<String, dynamic>> mockOrders = [
      {
        'userName': 'Rahul Sharma',
        'phone': '+91 9876543210',
        'address': 'Flat 4B, Green View Apts, Sector 4',
        'weight': '5.2 kg',
        'earnings': '₹ 45.00',
        'time': '10:30 AM',
        'status': 'Completed',
      },
      {
        'userName': 'Priya Patel',
        'phone': '+91 9123456789',
        'address': 'House No 12, Rose Garden Layout',
        'weight': '12.0 kg',
        'earnings': '₹ 120.50',
        'time': '01:15 PM',
        'status': 'Completed',
      },
      {
        'userName': 'Amit Kumar',
        'phone': '+91 9988776655',
        'address': 'Shop 3, Main Market Road',
        'weight': '8.5 kg',
        'earnings': '₹ 80.00',
        'time': '04:45 PM',
        'status': 'Completed',
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Details for $date', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Back',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                    Theme.of(context).colorScheme.primary,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text('Total Orders', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 8),
                      Text(totalOrders, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Container(width: 1, height: 40, color: Colors.white24),
                  Column(
                    children: [
                      const Text('Earnings', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 8),
                      Text(totalEarnings, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Pickups',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: mockOrders.length,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final order = mockOrders[index];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                                  child: Text(
                                    order['userName'][0],
                                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(order['userName'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text(order['phone'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                order['status'],
                                style: const TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(color: Colors.white12),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: Colors.white54),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                order['address'],
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.scale_outlined, size: 16, color: Colors.white54),
                                const SizedBox(width: 8),
                                Text(order['weight'], style: const TextStyle(color: Colors.white70)),
                              ],
                            ),
                            Row(
                              children: [
                                const Icon(Icons.access_time_outlined, size: 16, color: Colors.white54),
                                const SizedBox(width: 8),
                                Text(order['time'], style: const TextStyle(color: Colors.white70)),
                              ],
                            ),
                            Row(
                              children: [
                                Icon(Icons.account_balance_wallet_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 8),
                                Text(
                                  order['earnings'],
                                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
