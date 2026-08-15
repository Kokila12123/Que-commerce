import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/booking_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_profile_drawer.dart';

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MapController _mapController = MapController();
  double _currentZoom = 15.0;

  // User Address & Location
  String _userAddress = 'Building 4B, Silicon Heights, Cyber Hub';
  String _userLandmark = 'Near Main Entrance, Block B';
  double _userLat = 28.6150;
  double _userLng = 77.2100;

  // Driver & Truck Info
  String _driverName = 'Amit Singh';
  String _driverPhone = '+91 98123 45678';
  String _vehicleNumber = 'KA-01-EA-4921';
  double _driverRating = 4.8;
  String _driverAvatar =
      'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400';

  // Driver Live Position
  double _driverLat = 28.6070;
  double _driverLng = 77.2000;
  int _etaMins = 12;
  String _ataSlot = '02:30 PM';
  String _truckStatus = 'En Route';

  // State Management
  bool _isSidePanelHovered = false;
  bool _isSidePanelExpandedMobile = true;
  Timer? _movementTimer;
  List<LatLng> _routePoints = [];

  @override
  void initState() {
    super.initState();
    _initActiveBookingData();
    _initializeUserLiveLocation();
    _fetchRoadRoute();
    _startLiveTruckSimulation();
  }

  @override
  void dispose() {
    _movementTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _initActiveBookingData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bookingProvider = context.read<BookingProvider>();
      final active = bookingProvider.activeBookings;
      if (active.isNotEmpty) {
        final b = active.first;
        setState(() {
          _userAddress = b.addressLine;
          if (b.landmark != null && b.landmark!.isNotEmpty) {
            _userLandmark = b.landmark!;
          }
          _userLat = b.latitude;
          _userLng = b.longitude;

          if (b.collectorName != null) _driverName = b.collectorName!;
          if (b.collectorPhone != null) _driverPhone = b.collectorPhone!;
          if (b.collectorAvatar != null) _driverAvatar = b.collectorAvatar!;
          if (b.collectorRating != null) _driverRating = b.collectorRating!;

          _driverLat = _userLat - 0.008;
          _driverLng = _userLng - 0.008;
        });
        _fetchRoadRoute();
      }
    });
  }

  Future<void> _fetchRoadRoute() async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$_driverLng,$_driverLat;$_userLng,$_userLat?overview=full&geometries=geojson',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List coordinates = data['routes'][0]['geometry']['coordinates'];
        final List<LatLng> fetchedPoints = coordinates
            .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
            .toList();
        if (mounted && fetchedPoints.isNotEmpty) {
          setState(() {
            _routePoints = fetchedPoints;
          });
          return;
        }
      }
    } catch (_) {}

    _generateRoadWaypoints();
  }

  void _generateRoadWaypoints() {
    final double latDiff = _userLat - _driverLat;
    final double lngDiff = _userLng - _driverLng;

    // Follow street grid (L-shaped / multi-segment road turn along junctions)
    final waypoints = [
      LatLng(_driverLat, _driverLng),
      LatLng(_driverLat + (latDiff * 0.45), _driverLng),
      LatLng(_driverLat + (latDiff * 0.45), _driverLng + (lngDiff * 0.7)),
      LatLng(_userLat, _userLng),
    ];

    if (mounted) {
      setState(() {
        _routePoints = waypoints;
      });
    }
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(fn);
      }
    });
  }

  void _startLiveTruckSimulation() {
    int step = 0;
    _movementTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_routePoints.isEmpty) return;

      step++;
      final totalSteps = _routePoints.length - 1;

      if (step >= totalSteps) {
        timer.cancel();
        _safeSetState(() {
          _driverLat = _userLat;
          _driverLng = _userLng;
          _truckStatus = 'Arrived at Location';
          _etaMins = 0;
        });
      } else {
        final currentPoint = _routePoints[step];
        final remainingSteps = totalSteps - step;
        final remainingEta = (remainingSteps * 2).clamp(1, 12);

        _safeSetState(() {
          _driverLat = currentPoint.latitude;
          _driverLng = currentPoint.longitude;
          _etaMins = remainingEta;
        });
      }
    });
  }

  void _zoomIn() {
    setState(() {
      _currentZoom = (_currentZoom + 1).clamp(3.0, 18.0);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  void _zoomOut() {
    setState(() {
      _currentZoom = (_currentZoom - 1).clamp(3.0, 18.0);
      _mapController.move(_mapController.camera.center, _currentZoom);
    });
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'com.example.takemytrash'
      }).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final displayName = data['display_name'] as String?;
        if (mounted && displayName != null && displayName.isNotEmpty) {
          final parts = displayName.split(',');
          final shortAddress = parts.take(3).join(',').trim();
          setState(() {
            _userAddress = shortAddress;
            if (parts.length > 3) {
              _userLandmark = parts[3].trim();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _initializeUserLiveLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (mounted) {
        setState(() {
          _userLat = pos.latitude;
          _userLng = pos.longitude;
        });
        _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
      }

      await _reverseGeocode(pos.latitude, pos.longitude);
    } catch (_) {}
  }

  Future<void> _locateUserLiveLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled.')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userLat = pos.latitude;
        _userLng = pos.longitude;
      });

      _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Centered to your live GPS location!'),
          ),
        );
      }

      await _reverseGeocode(pos.latitude, pos.longitude);
    } catch (e) {
      _mapController.move(LatLng(_userLat, _userLng), 16.0);
    }
  }

  void _locateDriverOnMap() {
    _mapController.move(LatLng(_driverLat, _driverLng), 16.5);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primary,
        content: Text('Locating driver $_driverName on map...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _callDriver() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: _driverPhone);
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Calling $_driverPhone...')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Call trigger: $_driverPhone')),
        );
      }
    }
  }

  void _showEditAddressModal() {
    final TextEditingController addressCtrl =
        TextEditingController(text: _userAddress);
    final TextEditingController landmarkCtrl =
        TextEditingController(text: _userLandmark);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Pickup Address',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: addressCtrl,
                decoration: InputDecoration(
                  labelText: 'Address Line',
                  prefixIcon: const Icon(Icons.location_on, color: AppColors.primary),
                  filled: true,
                  fillColor: AppColors.surfaceElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: landmarkCtrl,
                decoration: InputDecoration(
                  labelText: 'Landmark / Area',
                  prefixIcon: const Icon(Icons.apartment, color: AppColors.primary),
                  filled: true,
                  fillColor: AppColors.surfaceElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _locateUserLiveLocation();
                },
                icon: const Icon(Icons.my_location, color: AppColors.primary),
                label: const Text(
                  'Use Current GPS Location',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _userAddress = addressCtrl.text.trim();
                    _userLandmark = landmarkCtrl.text.trim();
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: AppColors.success,
                      content: Text('Address updated successfully!'),
                    ),
                  );
                },
                child: const Text(
                  'Save Address',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktopWeb = screenWidth > 768;
    final user = context.watch<AuthProvider>().user;
    final bookingProvider = context.watch<BookingProvider>();
    final hasActiveOrder = bookingProvider.activeBookings.isNotEmpty;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const AppProfileDrawer(),
      body: Stack(
        children: [
          // 1. FULL SCREEN INTERACTIVE MAP
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(_userLat, _userLng),
                    initialZoom: _currentZoom,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      tileProvider: CancellableNetworkTileProvider(),
                      userAgentPackageName: 'com.example.takemytrash',
                    ),
                     // Dynamic Route Line drawn along real streets & roads
                    PolylineLayer(
                      polylines: [
                        if (hasActiveOrder)
                          Polyline(
                            points: _routePoints.isNotEmpty
                                ? _routePoints
                                : [
                                    LatLng(_driverLat, _driverLng),
                                    LatLng(_userLat, _userLng),
                                  ],
                            strokeWidth: 5.0,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        // User Home Address Marker
                        Marker(
                          point: LatLng(_userLat, _userLng),
                          width: 50,
                          height: 50,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: AppColors.success,
                                child: Icon(
                                  Icons.home_filled,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),

                        if (hasActiveOrder)
                          Marker(
                            point: LatLng(_driverLat, _driverLng),
                            width: 60,
                            height: 60,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: 0.25),
                              ),
                              child: const Center(
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.primary,
                                  child: Icon(
                                    Icons.local_shipping_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. TOP WELCOME HEADER BAR (Identical spot, size & styling as Menu 2 & 3)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                          const Text(
                            'Welcome back',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Hi ${user?.name ?? 'Alex Johnson'}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3), width: 1.5),
                      ),
                      child: const Icon(Icons.person_outline,
                          color: Colors.white, size: 22),
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _scaffoldKey.currentState?.openEndDrawer();
                    },
                  ),
                ],
              ),
            ),
          ),

          // 3. LEFT 1/4 SPACE DETAILS PANEL (Responsive & Hover Enabled)
          Positioned(
            left: 24,
            top: MediaQuery.of(context).padding.top + 118,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height -
                    (MediaQuery.of(context).padding.top + 220),
              ),
              child: MouseRegion(
                onEnter: (_) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _isSidePanelHovered = true);
                  });
                },
                onExit: (_) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _isSidePanelHovered = false);
                  });
                },
                child: Container(
                  width: isDesktopWeb
                      ? (screenWidth * 0.28).clamp(320.0, 420.0)
                      : (_isSidePanelExpandedMobile
                          ? (screenWidth - 32).clamp(280.0, 360.0)
                          : 64.0),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _isSidePanelHovered
                          ? AppColors.primary.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.15),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                            alpha: _isSidePanelHovered ? 0.35 : 0.2),
                        blurRadius: _isSidePanelHovered ? 24 : 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: hasActiveOrder
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header title & mobile collapse toggle
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.local_shipping_rounded,
                                          color: AppColors.primary,
                                          size: 18,
                                        ),
                                      ),
                                      if (_isSidePanelExpandedMobile || isDesktopWeb) ...[
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Truck Tracker',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (!isDesktopWeb)
                                    IconButton(
                                      icon: Icon(
                                        _isSidePanelExpandedMobile
                                            ? Icons.close_fullscreen_rounded
                                            : Icons.open_in_full_rounded,
                                        color: AppColors.textSecondary,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _isSidePanelExpandedMobile =
                                              !_isSidePanelExpandedMobile;
                                        });
                                      },
                                    ),
                                ],
                              ),
                              if (_isSidePanelExpandedMobile || isDesktopWeb) ...[
                                const SizedBox(height: 8),
                                const Divider(height: 1, color: AppColors.border),
                                const SizedBox(height: 8),

                                Flexible(
                                  fit: FlexFit.loose,
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // SECTION A: ETA & ATA STATUS BADGE
                                        _buildEtaAtaCard(),

                                        const SizedBox(height: 8),

                                        // SECTION B: USER ADDRESS WITH EDIT OPTION
                                        _buildAddressSection(),

                                        const SizedBox(height: 8),

                                        // SECTION C: TRUCK DRIVER DETAILS & LOCATE BUTTON
                                        _buildDriverCard(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                  ),
                                  if (_isSidePanelExpandedMobile || isDesktopWeb) ...[
                                    const SizedBox(width: 8),
                                    const Text(
                                      'TakeMyTrash',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (_isSidePanelExpandedMobile || isDesktopWeb) ...[
                                const SizedBox(height: 12),
                                const Divider(height: 1, color: AppColors.border),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Active Pickups',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'All your garbage collection requests have been completed. Need to book a new pickup?',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () {
                                    context.push('/book-pickup');
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Book a Pickup',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                    ),
                  ),
                ),
              ),

          // 3. FLOATING MAP CONTROL BUTTONS (Zoom In, Zoom Out, Live Location)
          Positioned(
            right: 16,
            bottom: 110,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Live Location GPS Button
                _MapControlButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Center on Live Location',
                  iconColor: AppColors.primary,
                  onTap: _locateUserLiveLocation,
                ),
                const SizedBox(height: 10),

                // Zoom In
                _MapControlButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Zoom In',
                  onTap: _zoomIn,
                ),
                const SizedBox(height: 6),

                // Zoom Out
                _MapControlButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Zoom Out',
                  onTap: _zoomOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget for ETA Progress Bar & ATA
  Widget _buildEtaAtaCard() {
    final double progress = ((12 - _etaMins) / 12.0).clamp(0.05, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: ETA Title & Truck Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_rounded,
                      color: AppColors.primary, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'ETA: $_etaMins Mins',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _truckStatus,
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Row 2: ETA Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),

          // Row 3: ATA (Actual Time of Arrival) directly below ETA Progress Bar
          Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'ATA: $_ataSlot',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Widget for User Address with Edit button
  Widget _buildAddressSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.home_work_rounded,
                      color: AppColors.primary, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Pickup Address',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _showEditAddressModal,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.edit_location_alt_rounded,
                          color: AppColors.primary, size: 14),
                      SizedBox(width: 2),
                      Text(
                        'Edit',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _userAddress,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
          if (_userLandmark.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Landmark: $_userLandmark',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Widget for Truck Driver Card
  Widget _buildDriverCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Garbage Truck Driver',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: NetworkImage(_driverAvatar),
                backgroundColor: AppColors.surface,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _driverName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: Colors.amber, size: 13),
                        const SizedBox(width: 2),
                        Text(
                          '$_driverRating',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _vehicleNumber,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Action Buttons: Call Driver & Locate Driver
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _callDriver,
                  icon: const Icon(Icons.phone_rounded,
                      color: Colors.white, size: 15),
                  label: const Text(
                    'Call',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _locateDriverOnMap,
                  icon: const Icon(Icons.center_focus_strong_rounded,
                      color: AppColors.primary, size: 15),
                  label: const Text(
                    'Locate',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Reusable Floating Map Control Button Widget
class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: iconColor ?? AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
