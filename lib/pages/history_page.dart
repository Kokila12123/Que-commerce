import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class HistoryPage extends StatelessWidget {
  final bool showBackButton;
  final VoidCallback? onBack;

  const HistoryPage({
    super.key,
    this.showBackButton = true,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final canGoBack = showBackButton || onBack != null || Navigator.canPop(context);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: canGoBack
            ? AppBar(
                backgroundColor: const Color(0xFF1E3A8A),
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.white),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () {
                    if (onBack != null) {
                      onBack!();
                    } else if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  tooltip: 'Return to Dashboard',
                ),
              )
            : null,
        body: const Center(child: Text('Please log in to view job history.')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('Completed Jobs History', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        leading: canGoBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  if (onBack != null) {
                    onBack!();
                  } else if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                tooltip: 'Return to Dashboard',
              )
            : null,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('collectorId', isEqualTo: user.uid)
            .where('status', isEqualTo: 'COMPLETED')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history_outlined, size: 64, color: Color(0xFF1E3A8A)),
                  const SizedBox(height: 16),
                  Text(
                    'No completed jobs logged yet.',
                    style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            );
          }

          // Sort descending by completedAt time
          orders.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTime = aData['completedAt'] ?? aData['updatedAt'] ?? aData['createdAt'] ?? '';
            final bTime = bData['completedAt'] ?? bData['updatedAt'] ?? bData['createdAt'] ?? '';
            return bTime.toString().compareTo(aTime.toString());
          });

          return ListView.separated(
            padding: const EdgeInsets.all(18.0),
            itemCount: orders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final order = orders[index].data() as Map<String, dynamic>;
              
              final String timeStr = order['completedAt'] ?? order['updatedAt'] ?? order['createdAt'] ?? '';
              String displayDate = 'Unknown Time';
              if (timeStr.isNotEmpty) {
                try {
                  final dt = DateTime.parse(timeStr);
                  displayDate = DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
                } catch (_) {}
              }

              final String pickupLocation = order['completionLocation'] ?? order['addressLine'] ?? 'Unknown Location';
              final double? lat = (order['latitude'] as num?)?.toDouble();
              final double? lng = (order['longitude'] as num?)?.toDouble();
              final String coordStr = (lat != null && lng != null)
                  ? ' (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})'
                  : '';

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF1E3A8A).withValues(alpha: 0.25)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check, color: Color(0xFF1E3A8A), size: 20),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Completed Job #${orders[index].id.length >= 6 ? orders[index].id.substring(0, 6) : orders[index].id}',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayDate,
                                  style: GoogleFonts.inter(color: const Color(0xFF1E3A8A), fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'COMPLETED',
                            style: GoogleFonts.inter(color: const Color(0xFF1E3A8A), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(color: Colors.black12),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFF1E3A8A)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$pickupLocation$coordStr',
                            style: GoogleFonts.inter(color: Colors.grey[700], fontSize: 13),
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
                            const SizedBox(width: 6),
                            Text(order['quantity'] ?? '1 Bag', style: GoogleFonts.inter(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.delete_outline, size: 16, color: Colors.white54),
                            const SizedBox(width: 6),
                            Text(order['wasteType'] ?? 'Mixed', style: GoogleFonts.inter(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                        Row(
                          children: [
                            Icon(Icons.account_balance_wallet_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              '₹${order['estimatedPrice'] ?? 0}',
                              style: GoogleFonts.inter(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
