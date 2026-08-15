import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'settings_page.dart';
import 'collector_tracking_page.dart';
import 'transactions_page.dart';
import 'history_page.dart';
import 'order_page.dart';
import '../services/location_service.dart';
import '../services/transaction_service.dart';
import '../services/profile_service.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final MapController _mapController = MapController();
  final TransactionService _transactionService = TransactionService.instance;
  List<DocumentSnapshot> _activeBookings = [];
  int _completedToday = 0;
  LatLng? _driverPos;
  StreamSubscription<Position>? _positionSub;

  @override
  void initState() {
    super.initState();
    LocationService().startTracking();
    _fetchDriverLocation();
    _fetchBookings();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 0.5);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 0.5);
  }

  void _recenterMap() {
    _mapController.move(_driverPos ?? const LatLng(12.9320, 77.6220), 14.0);
  }

  void _fetchDriverLocation() async {
    try {
      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) {
        setState(() {
          _driverPos = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_driverPos!, 14.0);
      }
    } catch (_) {
      _driverPos = const LatLng(12.9716, 77.5946);
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((pos) {
      if (mounted) {
        setState(() {
          _driverPos = LatLng(pos.latitude, pos.longitude);
        });
      }
    });
  }

  void _fetchBookings() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    FirebaseFirestore.instance
        .collection('bookings')
        .where('collectorId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _activeBookings = snapshot.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>?;
            final status = data?['status'] ?? '';
            return status != 'COMPLETED' && status != 'CANCELLED';
          }).toList();
          
          _completedToday = snapshot.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>?;
            final status = data?['status'] ?? '';
            return status == 'COMPLETED';
          }).length;
        });
      }
    });
  }

  Future<void> _startRideForFirstOrder(DocumentSnapshot firstDoc) async {
    final data = firstDoc.data() as Map<String, dynamic>;

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(firstDoc.id).update({
        'status': 'STARTED',
        'rideStartedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride started! Navigation active.')),
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CollectorTrackingPage(
              bookingId: firstDoc.id,
              bookingData: data,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error starting ride: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Suresh Gowda';
    final hasActive = _activeBookings.isNotEmpty;
    final activeData = hasActive ? _activeBookings.first.data() as Map<String, dynamic> : null;
    final activeStatus = activeData?['status'] ?? 'ASSIGNED';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        automaticallyImplyLeading: false, // Section locked navigation
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            AnimatedBuilder(
              animation: ProfileService.instance,
              builder: (context, _) {
                final bytes = ProfileService.instance.driverPhotoBytes;
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SettingsPage()),
                    );
                  },
                  child: CircleAvatar(
                    backgroundColor: Colors.white24,
                    backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                    child: bytes == null ? const Icon(Icons.person, color: Colors.white) : null,
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Collector Workspace',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
                Text(
                  displayName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsPage()),
              );
            },
            tooltip: 'Driver Settings',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Overview',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Three Equal Rectangular Sections
                    AnimatedBuilder(
                      animation: _transactionService,
                      builder: (context, child) {
                        final totalEarnings = _transactionService.totalEarnings;

                        return Row(
                          children: [
                            // 1. Total Earnings Section (tapping opens Transactions)
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const TransactionsPage(showBackButton: true),
                                    ),
                                  );
                                },
                                child: _buildStatCard(
                                  context,
                                  title: 'Total Earnings',
                                  value: '₹ ${totalEarnings.toStringAsFixed(0)}',
                                  icon: Icons.account_balance_wallet_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // 2. Completed Pickups Section (tapping opens History)
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const HistoryPage(showBackButton: true),
                                    ),
                                  );
                                },
                                child: _buildStatCard(
                                  context,
                                  title: 'Completed Pickups',
                                  value: '$_completedToday',
                                  icon: Icons.inventory_2_outlined,
                                  color: const Color(0xFF1E3A8A),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // 3. Pending Work Section (tapping opens Orders)
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const OrderPage(showBackButton: true),
                                    ),
                                  );
                                },
                                child: _buildStatCard(
                                  context,
                                  title: 'Pending Work',
                                  value: '${_activeBookings.length}',
                                  icon: Icons.pending_actions_rounded,
                                  color: Colors.orangeAccent,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Expanded Live Map Fill with Zoom & Recenter Controls
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: _driverPos ?? const LatLng(12.9320, 77.6220),
                                initialZoom: 14.0,
                                interactionOptions: const InteractionOptions(
                                  flags: InteractiveFlag.all, // Enables full pinch zoom, drag, scroll zoom
                                ),
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.example.takemytrash',
                                ),
                                MarkerLayer(
                                  markers: [
                                    if (_driverPos != null)
                                      Marker(
                                        point: _driverPos!,
                                        width: 46,
                                        height: 46,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF1E3A8A),
                                            shape: BoxShape.circle,
                                            boxShadow: [BoxShadow(color: Color(0xFF1E3A8A), blurRadius: 8)],
                                          ),
                                          child: const Center(
                                            child: Text('🚚', style: TextStyle(fontSize: 24)),
                                          ),
                                        ),
                                      ),
                                    ..._activeBookings.map((doc) {
                                      final data = doc.data() as Map<String, dynamic>;
                                      final lat = (data['latitude'] as num?)?.toDouble() ?? 12.9350;
                                      final lng = (data['longitude'] as num?)?.toDouble() ?? 77.6250;
                                      return Marker(
                                        point: LatLng(lat, lng),
                                        width: 40,
                                        height: 40,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Colors.redAccent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.location_on, color: Colors.white, size: 24),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ),

                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: const [
                                    Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                                    SizedBox(width: 6),
                                    Text('Live GPS & Map Coverage', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),

                            // On-Map Zoom & Recenter Buttons
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Column(
                                children: [
                                  FloatingActionButton.small(
                                    heroTag: 'dash_zoom_in',
                                    onPressed: _zoomIn,
                                    backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                                    child: const Icon(Icons.add, color: Color(0xFF1E3A8A)),
                                  ),
                                  const SizedBox(height: 6),
                                  FloatingActionButton.small(
                                    heroTag: 'dash_zoom_out',
                                    onPressed: _zoomOut,
                                    backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                                    child: const Icon(Icons.remove, color: Color(0xFF1E3A8A)),
                                  ),
                                  const SizedBox(height: 6),
                                  FloatingActionButton.small(
                                    heroTag: 'dash_recenter',
                                    onPressed: _recenterMap,
                                    backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                                    child: const Icon(Icons.my_location, color: Colors.greenAccent),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Driver Action Banner
                    if (hasActive) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.directions_run, color: Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Next Stop: ${activeData?['addressLine'] ?? 'Pickup Location'}',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  if (activeStatus == 'ASSIGNED') {
                                    _startRideForFirstOrder(_activeBookings.first);
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CollectorTrackingPage(
                                          bookingId: _activeBookings.first.id,
                                          bookingData: activeData!,
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(activeStatus == 'ASSIGNED' ? Icons.play_arrow : Icons.navigation, color: Colors.white, size: 20),
                                label: Text(
                                  activeStatus == 'ASSIGNED' ? 'START RIDE & NOTIFY CUSTOMER' : 'CONTINUE RIDE TRACKING',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primary,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    const cardColor = Color(0xFF1E3A8A); // Blue card background as requested

    return Container(
      height: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const Icon(Icons.chevron_right, size: 16, color: Colors.white70),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
