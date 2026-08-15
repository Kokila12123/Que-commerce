import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../services/transaction_service.dart';

class RideRouteOption {
  final String name;
  final List<LatLng> points;
  final double distanceKm;
  final double durationMins;
  final bool isShortest;

  RideRouteOption({
    required this.name,
    required this.points,
    required this.distanceKm,
    required this.durationMins,
    required this.isShortest,
  });
}

class CollectorTrackingPage extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const CollectorTrackingPage({super.key, required this.bookingId, required this.bookingData});

  @override
  State<CollectorTrackingPage> createState() => _CollectorTrackingPageState();
}

class _CollectorTrackingPageState extends State<CollectorTrackingPage> {
  late String _currentStatus;
  bool _isUpdating = false;
  LatLng? _driverPos;
  StreamSubscription<DocumentSnapshot>? _bookingSub;
  StreamSubscription<Position>? _positionSub;
  final MapController _mapController = MapController();

  List<RideRouteOption> _routeOptions = [];
  int _selectedRouteIndex = 0;
  bool _isLoadingRoutes = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.bookingData['status'] ?? 'ASSIGNED';
    _initLiveLocation();

    _bookingSub = FirebaseFirestore.instance
        .collection('bookings')
        .doc(widget.bookingId)
        .snapshots()
        .listen((snap) {
      if (snap.exists && mounted) {
        final st = snap.data()?['status'];
        if (st != null && st != _currentStatus) {
          setState(() {
            _currentStatus = st;
          });
        }
      }
    });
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
    final targetLat = (widget.bookingData['latitude'] as num?)?.toDouble() ?? 12.9716;
    final targetLng = (widget.bookingData['longitude'] as num?)?.toDouble() ?? 77.5946;
    _mapController.move(LatLng(targetLat, targetLng), 15.0);
  }

  void _initLiveLocation() async {
    final targetLat = (widget.bookingData['latitude'] as num?)?.toDouble() ?? 12.9716;
    final targetLng = (widget.bookingData['longitude'] as num?)?.toDouble() ?? 77.5946;
    final pickupPos = LatLng(targetLat, targetLng);

    try {
      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (mounted) {
        final currentDriver = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _driverPos = currentDriver;
        });
        _fetchRoutes(currentDriver, pickupPos);
      }
    } catch (_) {
      final fallbackDriver = const LatLng(12.9716, 77.5946);
      if (mounted) {
        setState(() {
          _driverPos = fallbackDriver;
        });
        _fetchRoutes(fallbackDriver, pickupPos);
      }
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      if (mounted) {
        final newDriverPos = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _driverPos = newDriverPos;
        });
        if (_routeOptions.isEmpty) {
          _fetchRoutes(newDriverPos, pickupPos);
        }
        if (_currentStatus == 'STARTED') {
          final distance = Geolocator.distanceBetween(
            pos.latitude,
            pos.longitude,
            targetLat,
            targetLng,
          );
          if (distance < 100) {
            _markArrived();
          }
        }
      }
    });
  }

  Future<void> _fetchRoutes(LatLng driver, LatLng target) async {
    if (_isLoadingRoutes) return;
    setState(() => _isLoadingRoutes = true);

    try {
      final url = Uri.parse(
        'http://router.project-osrm.org/route/v1/driving/'
        '${driver.longitude},${driver.latitude};'
        '${target.longitude},${target.latitude}'
        '?geometries=geojson&overview=full&alternatives=true',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 6));

      List<RideRouteOption> options = [];

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routesData = data['routes'] as List?;
        if (routesData != null && routesData.isNotEmpty) {
          double minDistance = double.infinity;
          int shortestIdx = 0;

          for (int i = 0; i < routesData.length; i++) {
            final r = routesData[i];
            final distM = (r['distance'] as num).toDouble();
            final durS = (r['duration'] as num).toDouble();
            final geom = r['geometry']['coordinates'] as List;
            final pts = geom
                .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
                .toList();

            if (distM < minDistance) {
              minDistance = distM;
              shortestIdx = i;
            }

            options.add(RideRouteOption(
              name: 'Route ${i + 1}',
              points: pts,
              distanceKm: distM / 1000.0,
              durationMins: math.max(1.0, durS / 60.0),
              isShortest: false,
            ));
          }

          // If OSRM returns 1 route, synthesize an alternative detour path so driver can visually compare
          if (options.length == 1) {
            final altPts = _generateAlternateArcPath(driver, target);
            final directDistM = Geolocator.distanceBetween(
              driver.latitude,
              driver.longitude,
              target.latitude,
              target.longitude,
            );
            options.add(RideRouteOption(
              name: 'Alternate Route',
              points: altPts,
              distanceKm: (directDistM * 1.35) / 1000.0,
              durationMins: math.max(1.0, (directDistM * 1.35 / 500.0)),
              isShortest: false,
            ));
          }

          List<RideRouteOption> finalized = [];
          for (int i = 0; i < options.length; i++) {
            final isShortest = (i == shortestIdx);
            final r = options[i];
            finalized.add(RideRouteOption(
              name: isShortest ? 'Route ${i + 1} (Shortest)' : r.name,
              points: r.points,
              distanceKm: r.distanceKm,
              durationMins: r.durationMins,
              isShortest: isShortest,
            ));
          }

          if (mounted) {
            setState(() {
              _routeOptions = finalized;
              _selectedRouteIndex = shortestIdx;
            });
          }
          return;
        }
      }

      _generateFallbackRoutes(driver, target);
    } catch (e) {
      debugPrint('Error fetching routes: $e');
      _generateFallbackRoutes(driver, target);
    } finally {
      if (mounted) setState(() => _isLoadingRoutes = false);
    }
  }

  List<LatLng> _generateAlternateArcPath(LatLng start, LatLng end) {
    final midLat = (start.latitude + end.latitude) / 2;
    final midLng = (start.longitude + end.longitude) / 2;
    final offsetLat = midLat + 0.003;
    final offsetLng = midLng - 0.003;

    return [
      start,
      LatLng((start.latitude + midLat) / 2, (start.longitude + midLng) / 2),
      LatLng(offsetLat, offsetLng),
      LatLng((end.latitude + midLat) / 2, (end.longitude + midLng) / 2),
      end,
    ];
  }

  void _generateFallbackRoutes(LatLng driver, LatLng target) {
    final directDistM = Geolocator.distanceBetween(
      driver.latitude,
      driver.longitude,
      target.latitude,
      target.longitude,
    );
    final shortestKm = math.max(0.5, directDistM / 1000.0);

    final route1 = RideRouteOption(
      name: 'Direct Path (Shortest)',
      points: [driver, target],
      distanceKm: shortestKm,
      durationMins: math.max(1.0, shortestKm * 3.0),
      isShortest: true,
    );

    final route2 = RideRouteOption(
      name: 'Alternate Avenue',
      points: _generateAlternateArcPath(driver, target),
      distanceKm: shortestKm * 1.3,
      durationMins: math.max(1.0, shortestKm * 3.9),
      isShortest: false,
    );

    if (mounted) {
      setState(() {
        _routeOptions = [route1, route2];
        _selectedRouteIndex = 0;
      });
    }
  }

  @override
  void dispose() {
    _bookingSub?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }

  Future<void> _startRide() async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).update({
        'status': 'STARTED',
        'rideStartedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      setState(() => _currentStatus = 'STARTED');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride started! Live tracking and shortest route active.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error starting ride: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _markArrived() async {
    if (_currentStatus == 'ARRIVED' || _isUpdating) return;
    setState(() => _isUpdating = true);

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).update({
        'status': 'ARRIVED',
        'arrivedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      setState(() => _currentStatus = 'ARRIVED');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arrived at pickup location! Finish button is now available.')),
        );
      }
    } catch (e) {
      debugPrint('Error marking arrived: $e');
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _finishPickup() async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);

    final completionTime = DateTime.now();
    final completionTimeString = completionTime.toIso8601String();
    final pickupAddress = widget.bookingData['addressLine'] ?? 'Pickup Location';
    final amount = (widget.bookingData['amount'] as num?)?.toDouble() ?? 150.0;
    final wasteType = widget.bookingData['wasteType'] ?? 'Mixed Waste';
    final customerName = widget.bookingData['customerName'] ?? 'Customer';

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).update({
        'status': 'COMPLETED',
        'completedAt': completionTimeString,
        'completionLocation': pickupAddress,
        'updatedAt': completionTimeString,
      });

      // Record transaction earnings
      TransactionService.instance.addTransaction(
        PaymentTransaction(
          id: 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
          senderName: customerName,
          senderDetails: pickupAddress,
          amount: amount,
          date: completionTime,
          orderId: widget.bookingId,
          wasteType: wasteType,
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green[700],
            content: Text('🎉 Job Completed! ₹${amount.toStringAsFixed(0)} earned & logged in history.'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error finishing job: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetLat = (widget.bookingData['latitude'] as num?)?.toDouble() ?? 12.9716;
    final targetLng = (widget.bookingData['longitude'] as num?)?.toDouble() ?? 77.5946;
    final pickupPos = LatLng(targetLat, targetLng);
    final driverPos = _driverPos ?? pickupPos;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Live Ride Tracking', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Return to Dashboard',
        ),
      ),
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: pickupPos,
              initialZoom: 15.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.take_my_trash',
              ),
              if (_routeOptions.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    // Render alternative routes first in grey dotted style
                    for (int i = 0; i < _routeOptions.length; i++)
                      if (i != _selectedRouteIndex)
                        Polyline(
                          points: _routeOptions[i].points,
                          color: Colors.blueGrey.withValues(alpha: 0.6),
                          strokeWidth: 4.0,
                        ),

                    // Render selected route on top in glowing highlighted style
                    if (_selectedRouteIndex < _routeOptions.length) ...[
                      Polyline(
                        points: _routeOptions[_selectedRouteIndex].points,
                        color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
                        strokeWidth: 9.0,
                      ),
                      Polyline(
                        points: _routeOptions[_selectedRouteIndex].points,
                        color: _routeOptions[_selectedRouteIndex].isShortest ? const Color(0xFF059669) : const Color(0xFF1E3A8A),
                        strokeWidth: 5.5,
                      ),
                    ],
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Customer / Pickup Marker
                  Marker(
                    point: pickupPos,
                    width: 50,
                    height: 50,
                    child: Tooltip(
                      message: widget.bookingData['addressLine'] ?? 'Pickup Location',
                      child: Container(
                        decoration: BoxDecoration(
                          color: _currentStatus == 'ARRIVED' ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(
                          _currentStatus == 'ARRIVED' ? Icons.beenhere : Icons.location_on,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                  // Driver Location Marker
                  Marker(
                    point: driverPos,
                    width: 50,
                    height: 50,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF1E3A8A),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color(0xFF1E3A8A), blurRadius: 10)],
                      ),
                      child: const Center(
                        child: Text('🚚', style: TextStyle(fontSize: 26)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // On-Map Zoom Controls
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'track_zoom_in',
                  onPressed: _zoomIn,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.add, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'track_zoom_out',
                  onPressed: _zoomOut,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.remove, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'track_recenter',
                  onPressed: _recenterMap,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.my_location, color: Colors.greenAccent),
                ),
              ],
            ),
          ),

          // Route Suggestion & Shortest Route Overlay
          if (_routeOptions.isNotEmpty)
            Positioned(
              top: 16,
              left: 16,
              right: 70,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 3))],
                  border: Border.all(
                    color: _routeOptions[_selectedRouteIndex].isShortest ? Colors.green : const Color(0xFF1E3A8A),
                    width: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _routeOptions[_selectedRouteIndex].isShortest
                                ? Colors.green.withValues(alpha: 0.15)
                                : const Color(0xFF1E3A8A).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _routeOptions[_selectedRouteIndex].isShortest ? Icons.bolt : Icons.alt_route,
                            color: _routeOptions[_selectedRouteIndex].isShortest ? Colors.green[700] : const Color(0xFF1E3A8A),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _routeOptions[_selectedRouteIndex].isShortest ? '⚡ Suggested Shortest Route' : 'Selected Alternative Route',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _routeOptions[_selectedRouteIndex].isShortest ? Colors.green[800] : const Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                        if (_isLoadingRoutes)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '📏 ${_routeOptions[_selectedRouteIndex].distanceKm.toStringAsFixed(1)} km',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '⏱️ ~${_routeOptions[_selectedRouteIndex].durationMins.toStringAsFixed(0)} mins',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    if (_routeOptions.length > 1) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(_routeOptions.length, (idx) {
                            final isSelected = idx == _selectedRouteIndex;
                            final r = _routeOptions[idx];
                            return Padding(
                              padding: const EdgeInsets.only(right: 6.0),
                              child: ChoiceChip(
                                selected: isSelected,
                                showCheckmark: false,
                                avatar: r.isShortest ? const Text('⚡', style: TextStyle(fontSize: 12)) : null,
                                label: Text(
                                  '${r.isShortest ? "Shortest" : "Route ${idx + 1}"} (${r.distanceKm.toStringAsFixed(1)} km)',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: isSelected ? Colors.white : Colors.black87,
                                  ),
                                ),
                                selectedColor: r.isShortest ? Colors.green[700] : const Color(0xFF1E3A8A),
                                backgroundColor: Colors.grey[200],
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => _selectedRouteIndex = idx);
                                  }
                                },
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Arrival Indication Banner
          if (_currentStatus == 'ARRIVED')
            Positioned(
              top: 16,
              left: 16,
              right: 70,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'ARRIVED AT PICKUP LOCATION!\nCollect trash and tap Finish below.',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Bottom Control Panel
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 20, offset: Offset(0, -4))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.location_on, color: Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.bookingData['addressLine'] ?? 'Pickup Address',
                              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Waste: ${widget.bookingData['wasteType'] ?? 'Mixed'} • ${widget.bookingData['quantity'] ?? '1 Bag'}',
                              style: GoogleFonts.inter(color: Colors.grey[400], fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (_currentStatus == 'ASSIGNED')
                    ElevatedButton.icon(
                      onPressed: _isUpdating ? null : _startRide,
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text('START RIDE', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),

                  if (_currentStatus == 'STARTED')
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.directions_car, color: Colors.amberAccent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Ride in progress... Route active.',
                                  style: GoogleFonts.inter(color: Colors.amberAccent, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isUpdating ? null : _markArrived,
                          icon: const Icon(Icons.pin_drop, size: 24),
                          label: Text('I HAVE ARRIVED AT LOCATION', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E3A8A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),

                  if (_currentStatus == 'ARRIVED')
                    ElevatedButton.icon(
                      onPressed: _isUpdating ? null : _finishPickup,
                      icon: const Icon(Icons.check_circle_outline, size: 28),
                      label: Text('FINISH PICKUP', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
