import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/vehicle_service.dart';
import '../services/profile_service.dart';
import '../components/location_search_picker.dart';
import 'add_vehicle_page.dart';
import 'auth_settings_page.dart';

class AuthDashboardPage extends StatefulWidget {
  const AuthDashboardPage({super.key});

  @override
  State<AuthDashboardPage> createState() => _AuthDashboardPageState();
}

class _AuthDashboardPageState extends State<AuthDashboardPage> {
  final _vehicleService = VehicleService.instance;
  final MapController _mapController = MapController();
  String? _selectedVehicleId;
  bool _showFleetList = true;

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 0.5);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 0.5);
  }

  void _recenterMap() {
    LatLng center = const LatLng(12.935, 77.620);
    final vehicles = _vehicleService.vehicles;
    if (_selectedVehicleId != null) {
      final match = vehicles.where((v) => v.id == _selectedVehicleId).firstOrNull;
      if (match != null && match.currentLat != null && match.currentLng != null) {
        center = LatLng(match.currentLat!, match.currentLng!);
      }
    }
    _mapController.move(center, 13.5);
  }

  void _showFleetDriversModal(String fleetType, List<Vehicle> fleetVehicles) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return AnimatedBuilder(
          animation: _vehicleService,
          builder: (context, child) {
            final liveVehicles = _vehicleService.vehicles.where((v) {
              if (fleetType == 'BBMP Truck Fleet' || fleetType == 'BBMP Truck') {
                return v.type == 'BBMP Truck Fleet' || v.type == 'BBMP Truck';
              }
              return v.type == fleetType;
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.6,
              minChildSize: 0.4,
              maxChildSize: 0.85,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$fleetType Drivers (${liveVehicles.length})',
                            style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.close, size: 16, color: Colors.white),
                            label: const Text('Exit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[700],
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Expanded(
                        child: liveVehicles.isEmpty
                            ? const Center(child: Text('No drivers currently assigned to this fleet.'))
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: liveVehicles.length,
                                itemBuilder: (context, index) {
                                  final vehicle = liveVehicles[index];
                                  return DriverFleetItemCard(
                                    vehicle: vehicle,
                                    isSelected: vehicle.id == _selectedVehicleId,
                                    onFocusMap: () {
                                      Navigator.pop(context);
                                      _onDriverTapped(vehicle);
                                    },
                                    onDelete: () {
                                      _showDeleteWarningDialog(vehicle);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }



  void _showDeleteWarningDialog(Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Center(
            child: Column(
              children: [
                const Icon(Icons.warning_amber_rounded, size: 50, color: Colors.redAccent),
                const SizedBox(height: 10),
                Text(
                  'Delete Driver?',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 20),
                ),
              ],
            ),
          ),
          content: Text(
            'Are you sure you want to delete driver ${vehicle.driverName} (${vehicle.registrationNumber})? This operation cannot be undone.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14),
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                await _vehicleService.deleteVehicle(vehicle.id);
                if (!mounted) return;
                setState(() {});
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Driver ${vehicle.driverName} deleted successfully.'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Proceed', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _onDriverTapped(Vehicle vehicle) {
    setState(() {
      _selectedVehicleId = vehicle.id;
    });

    if (vehicle.currentLat != null && vehicle.currentLng != null) {
      _mapController.move(LatLng(vehicle.currentLat!, vehicle.currentLng!), 14.5);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Focusing on ${vehicle.driverName} (${vehicle.assignedArea})'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        // Section-locked navigation: No back button to role selection
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            AnimatedBuilder(
              animation: ProfileService.instance,
              builder: (context, _) {
                final bytes = ProfileService.instance.authorizerPhotoBytes;
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AuthSettingsPage()),
                    );
                  },
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white24,
                    backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                    child: bytes == null
                        ? const Icon(Icons.admin_panel_settings, size: 20, color: Colors.white)
                        : null,
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Text(
              'Authorizer Dashboard',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Top-Right Settings Button
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AuthSettingsPage()),
              );
            },
            tooltip: 'Authorizer Settings',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _vehicleService,
          builder: (context, child) {
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {});
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLiveMap(),
                    const SizedBox(height: 24),
                    _buildSummaryCards(),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _showFleetList = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: _showFleetList ? const Color(0xFF1E3A8A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _showFleetList ? const Color(0xFF1E3A8A) : Colors.grey.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'Fleet & Drivers',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                color: _showFleetList ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => setState(() => _showFleetList = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: !_showFleetList ? const Color(0xFF1E3A8A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: !_showFleetList ? const Color(0xFF1E3A8A) : Colors.grey.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'Live Pickup Requests',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                color: !_showFleetList ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _showFleetList ? _buildFleetList() : _buildLivePickupsList(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddVehiclePage()),
          ).then((_) => setState(() {}));
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add Driver / Vehicle',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildLiveMap() {
    final vehicles = _vehicleService.vehicles;
    
    LatLng initialCenter = const LatLng(12.935, 77.620);
    if (_selectedVehicleId != null) {
      final match = vehicles.where((v) => v.id == _selectedVehicleId).firstOrNull;
      if (match != null && match.currentLat != null && match.currentLng != null) {
        initialCenter = LatLng(match.currentLat!, match.currentLng!);
      }
    } else if (vehicles.isNotEmpty && vehicles.first.currentLat != null) {
      initialCenter = LatLng(vehicles.first.currentLat!, vehicles.first.currentLng!);
    }

    final selectedVehicle = vehicles.where((v) => v.id == _selectedVehicleId).firstOrNull;

    return Container(
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 13.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all, // Enables full pinch zoom, drag, scroll zoom
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.take_my_trash',
              ),
              // Area Polygon Boundary Layer for selected driver or all active drivers
              PolygonLayer(
                polygons: vehicles.map((v) {
                  final isSelected = v.id == _selectedVehicleId;
                  final color = isSelected ? Colors.green : const Color(0xFF1E3A8A);
                  return Polygon(
                    points: v.areaPoints,
                    color: color.withValues(alpha: isSelected ? 0.25 : 0.12),
                    borderColor: color,
                    borderStrokeWidth: isSelected ? 3.0 : 1.5,
                  );
                }).toList(),
              ),
              // Live Drivers Marker Layer
              MarkerLayer(
                markers: vehicles
                    .where((v) => v.currentLat != null && v.currentLng != null)
                    .map((v) {
                  final isMobile = v.type == 'BBMP Mobile Vehicle';
                  final isSelected = v.id == _selectedVehicleId;

                  return Marker(
                    point: LatLng(v.currentLat!, v.currentLng!),
                    width: isSelected ? 52 : 42,
                    height: isSelected ? 52 : 42,
                    child: GestureDetector(
                      onTap: () => _onDriverTapped(v),
                      child: Tooltip(
                        message: '${v.driverName} (${v.assignedArea})',
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.greenAccent
                                : (isMobile ? const Color(0xFF1E3A8A) : Colors.orangeAccent),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: isSelected ? 3 : 2,
                            ),
                            boxShadow: isSelected
                                ? [const BoxShadow(color: Colors.greenAccent, blurRadius: 10)]
                                : [],
                          ),
                          child: Icon(
                            isMobile ? Icons.local_shipping : Icons.fire_truck,
                            color: isSelected ? Colors.black : Colors.white,
                            size: isSelected ? 26 : 20,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.greenAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    selectedVehicle != null
                        ? 'Tracking ${selectedVehicle.driverName} (${selectedVehicle.assignedArea})'
                        : 'Live Locations of All Fleet Drivers',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Explicit On-Map Zoom & Recenter Controls
          Positioned(
            top: 12,
            right: 12,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'auth_zoom_in',
                  onPressed: _zoomIn,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.add, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'auth_zoom_out',
                  onPressed: _zoomOut,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.remove, color: Color(0xFF1E3A8A)),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'auth_recenter',
                  onPressed: _recenterMap,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: const Icon(Icons.my_location, color: Colors.greenAccent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    final mobiles = _vehicleService.mobileVehicles;
    final trucks = _vehicleService.trucks;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _showFleetDriversModal('BBMP Mobile Vehicle', mobiles),
            child: _buildCard(
              title: 'Mobile Vehicles',
              count: mobiles.length,
              icon: Icons.local_shipping_outlined,
              color: const Color(0xFF1E3A8A),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: GestureDetector(
            onTap: () => _showFleetDriversModal('BBMP Truck Fleet', trucks),
            child: _buildCard(
              title: 'Truck Fleet',
              count: trucks.length,
              icon: Icons.fire_truck_outlined,
              color: Colors.orangeAccent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required String title, required int count, required IconData icon, required Color color}) {
    const cardColor = Color(0xFF1E3A8A); // Blue card background as requested

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              const Icon(Icons.chevron_right, color: Colors.white70, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            count.toString(),
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$title (Tap drivers)',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFleetList() {
    final vehicles = _vehicleService.vehicles;

    if (vehicles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'No drivers or vehicles added yet.',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: vehicles.length,
      itemBuilder: (context, index) {
        final vehicle = vehicles[index];
        return DriverFleetItemCard(
          vehicle: vehicle,
          isSelected: vehicle.id == _selectedVehicleId,
          onFocusMap: () => _onDriverTapped(vehicle),
          onDelete: () => _showDeleteWarningDialog(vehicle),
        );
      },
    );
  }

  Widget _buildLivePickupsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Text(
                'No pickup bookings recorded.',
                style: TextStyle(color: Colors.grey[500]),
              ),
            ),
          );
        }

        final sortedDocs = List<DocumentSnapshot>.from(docs);
        sortedDocs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aTime = aData['updatedAt'] ?? aData['createdAt'] ?? '';
          final bTime = bData['updatedAt'] ?? bData['createdAt'] ?? '';
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sortedDocs.length,
          itemBuilder: (context, index) {
            final doc = sortedDocs[index];
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'PENDING';
            final wasteType = data['wasteType'] ?? 'General';
            final quantity = data['quantity'] ?? '';
            final address = data['addressLine'] ?? '';
            final collectorName = data['collectorName'] ?? 'Unassigned';
            final vehicleReg = data['collectorVehicleNumber'] ?? '';
            final rating = data['rating'] as Map<String, dynamic>?;

            Color statusColor;
            IconData statusIcon;
            if (status == 'COMPLETED') {
              statusColor = Colors.green;
              statusIcon = Icons.check_circle_outline;
            } else if (status == 'CANCELLED') {
              statusColor = Colors.red;
              statusIcon = Icons.cancel_outlined;
            } else if (status == 'STARTED' || status == 'IN_PROGRESS') {
              statusColor = Colors.orange;
              statusIcon = Icons.local_shipping;
            } else if (status == 'ARRIVED') {
              statusColor = Colors.teal;
              statusIcon = Icons.pin_drop;
            } else {
              statusColor = const Color(0xFF1E3A8A);
              statusIcon = Icons.hourglass_empty;
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Icon(statusIcon, color: statusColor, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                status,
                                style: GoogleFonts.inter(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          data['createdAt'] != null
                              ? data['createdAt'].toString().substring(0, 10)
                              : '',
                          style: TextStyle(color: Colors.grey[500], fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$wasteType Waste • $quantity',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      address,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'Collector: $collectorName',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black87),
                            ),
                          ],
                        ),
                        if (vehicleReg.isNotEmpty)
                          Text(
                            'Reg: $vehicleReg',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                      ],
                    ),
                    if (rating != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${rating['stars']} Stars: ',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
                            ),
                            Expanded(
                              child: Text(
                                rating['comment'] ?? 'No feedback given',
                                style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class DriverFleetItemCard extends StatefulWidget {
  final Vehicle vehicle;
  final bool isSelected;
  final VoidCallback? onFocusMap;
  final VoidCallback? onDelete;

  const DriverFleetItemCard({
    super.key,
    required this.vehicle,
    this.isSelected = false,
    this.onFocusMap,
    this.onDelete,
  });

  @override
  State<DriverFleetItemCard> createState() => _DriverFleetItemCardState();
}

class _DriverFleetItemCardState extends State<DriverFleetItemCard> {
  bool _isEditing = false;
  late String _currentArea;

  @override
  void initState() {
    super.initState();
    _currentArea = widget.vehicle.assignedArea;
  }

  @override
  void didUpdateWidget(covariant DriverFleetItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vehicle.assignedArea != widget.vehicle.assignedArea) {
      _currentArea = widget.vehicle.assignedArea;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = vehicle.type == 'BBMP Mobile Vehicle';

    return Card(
      color: widget.isSelected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
          : (isDark ? const Color(0xFF1E293B) : Colors.white),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: widget.isSelected
              ? Theme.of(context).colorScheme.primary
              : Colors.grey.withValues(alpha: 0.2),
          width: widget.isSelected ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Driver Information Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: isMobile
                      ? const Color(0xFF1E3A8A).withValues(alpha: 0.2)
                      : Colors.orangeAccent.withValues(alpha: 0.2),
                  child: Icon(
                    isMobile ? Icons.local_shipping : Icons.fire_truck,
                    color: isMobile ? const Color(0xFF1E3A8A) : Colors.orangeAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vehicle.driverName,
                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on, size: 13, color: Colors.green),
                                const SizedBox(width: 4),
                                Text(
                                  vehicle.assignedArea,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Vehicle: ${vehicle.registrationNumber} • Phone: ${vehicle.driverPhone}',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                      ),
                      Text(
                        'Auth ID: ${vehicle.authorityId}',
                        style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Action Buttons / Inline Edit Section (NOTHING DISAPPEARS!)
            if (!_isEditing) ...[
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _isEditing = true;
                      });
                    },
                    icon: const Icon(Icons.edit_location_alt, size: 16, color: Colors.white),
                    label: const Text('Edit Address / Area', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const Spacer(),
                  if (widget.onFocusMap != null)
                    OutlinedButton.icon(
                      onPressed: widget.onFocusMap,
                      icon: const Icon(Icons.map, size: 14, color: Color(0xFF1E3A8A)),
                      label: const Text('Map', style: TextStyle(color: Color(0xFF1E3A8A), fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      ),
                    ),
                  const SizedBox(width: 6),
                  if (widget.onDelete != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      onPressed: widget.onDelete,
                      tooltip: 'Delete Driver',
                    ),
                ],
              ),
            ] else ...[
              // Inline Location Search & Save directly within the card!
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Search & Change Address for ${vehicle.driverName}:',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    LocationSearchPicker(
                      initialValue: vehicle.assignedArea,
                      labelText: 'Select New Address / Area',
                      onAreaSelected: (val) {
                        _currentArea = val;
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isEditing = false;
                              _currentArea = widget.vehicle.assignedArea;
                            });
                          },
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await VehicleService.instance.updateVehicleArea(vehicle.id, _currentArea);
                            if (!mounted) return;
                            setState(() {
                              _isEditing = false;
                            });
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Saved new area "$_currentArea" for driver ${vehicle.driverName}'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.check, size: 16, color: Colors.white),
                          label: const Text('Save New Area', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
