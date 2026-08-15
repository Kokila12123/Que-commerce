import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/route_optimizer.dart';
import 'collector_tracking_page.dart';

class OrderPage extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onBack;

  const OrderPage({
    super.key,
    this.showBackButton = true,
    this.onBack,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  List<DocumentSnapshot> _optimizedRoute = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAndOptimizeRoute();
  }

  Future<void> _loadAndOptimizeRoute() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      // 1. Fetch assigned bookings for this collector
      final querySnapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('collectorId', isEqualTo: user.uid)
          .get();

      final activeDocs = querySnapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        final status = data?['status'] ?? '';
        return status != 'COMPLETED' && status != 'CANCELLED';
      }).toList();

      // 2. Get driver's current position for distance sorting
      Position? currentPos;
      try {
        currentPos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
      } catch (_) {
        currentPos = Position(
          longitude: 77.5946,
          latitude: 12.9716,
          timestamp: DateTime.now(),
          accuracy: 10,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
      }

      // 3. Optimize route sequence
      final optimized = RouteOptimizer.optimizeRoute(activeDocs, currentPos);
      
      if (mounted) {
        setState(() {
          _optimizedRoute = optimized;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = widget.showBackButton || widget.onBack != null || Navigator.canPop(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Optimized Orders Route',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: canGoBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  if (widget.onBack != null) {
                    widget.onBack!();
                  } else if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                tooltip: 'Return to Dashboard',
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadAndOptimizeRoute();
            },
            tooltip: 'Refresh Route',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _optimizedRoute.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 64, color: Color(0xFF1E3A8A)),
                      const SizedBox(height: 16),
                      Text(
                        'No active orders remaining! 🎉',
                        style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All assigned pickups have been completed.',
                        style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E3A8A).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF1E3A8A).withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.alt_route, color: Color(0xFF1E3A8A)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Route Auto-Optimized',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A)),
                                ),
                                Text(
                                  'Orders arranged in shortest sequence starting from your current location.',
                                  style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[700]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _optimizedRoute.length,
                        itemBuilder: (context, index) {
                          final doc = _optimizedRoute[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final bool isNextStop = index == 0;
                          final status = data['status'] ?? 'ASSIGNED';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: isNextStop
                                    ? const Color(0xFF1E3A8A)
                                    : Colors.grey.withValues(alpha: 0.25),
                                width: isNextStop ? 2 : 1,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: isNextStop
                                              ? const Color(0xFF1E3A8A)
                                              : Colors.grey[400],
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${index + 1}',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (isNextStop)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                margin: const EdgeInsets.only(bottom: 4),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF1E3A8A).withValues(alpha: 0.15),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'NEXT STOP',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF1E3A8A),
                                                  ),
                                                ),
                                              ),
                                            Text(
                                              data['addressLine'] ?? 'Unknown Location',
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: const Color(0xFF0F172A),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Waste: ${data['wasteType'] ?? 'Mixed'} • ${data['quantity'] ?? '1 Bag'}',
                                        style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[700]),
                                      ),
                                      Text(
                                        'Status: $status',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: status == 'STARTED' ? const Color(0xFF1E3A8A) : Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => CollectorTrackingPage(
                                              bookingId: doc.id,
                                              bookingData: data,
                                            ),
                                          ),
                                        ).then((_) => _loadAndOptimizeRoute());
                                      },
                                      icon: const Icon(Icons.navigation_outlined, size: 18),
                                      label: Text(
                                        isNextStop ? 'Start / Navigate Next Stop' : 'View Stop Details',
                                        style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isNextStop
                                            ? const Color(0xFF1E3A8A)
                                            : Colors.grey[700],
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
