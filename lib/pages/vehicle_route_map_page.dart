import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import '../services/vehicle_service.dart';

class VehicleRouteMapPage extends StatefulWidget {
  final String vehicleId;
  const VehicleRouteMapPage({super.key, required this.vehicleId});

  @override
  State<VehicleRouteMapPage> createState() => _VehicleRouteMapPageState();
}

class _VehicleRouteMapPageState extends State<VehicleRouteMapPage> {
  final MapController _mapController = MapController();
  LatLng? _startPoint;
  LatLng? _endPoint;
  late Vehicle _vehicle;
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _vehicle = VehicleService.instance.vehicles.firstWhere((v) => v.id == widget.vehicleId);
    if (_vehicle.startLat != null && _vehicle.startLng != null) {
      _startPoint = LatLng(_vehicle.startLat!, _vehicle.startLng!);
    }
    if (_vehicle.endLat != null && _vehicle.endLng != null) {
      _endPoint = LatLng(_vehicle.endLat!, _vehicle.endLng!);
    }
    if (_startPoint != null && _endPoint != null) {
      _fetchRoute();
    }
  }

  Future<void> _fetchRoute() async {
    if (_startPoint == null || _endPoint == null) return;
    
    setState(() => _isLoadingRoute = true);
    
    try {
      final url = Uri.parse(
        'http://router.project-osrm.org/route/v1/driving/'
        '${_startPoint!.longitude},${_startPoint!.latitude};'
        '${_endPoint!.longitude},${_endPoint!.latitude}?geometries=geojson'
      );
      
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final geometry = data['routes'][0]['geometry']['coordinates'] as List;
          setState(() {
            _routePoints = geometry.map((coord) => LatLng(coord[1], coord[0])).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching route: $e');
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  void _handleTap(TapPosition tapPosition, LatLng latlng) {
    setState(() {
      if (_startPoint == null) {
        _startPoint = latlng;
      } else if (_endPoint == null) {
        _endPoint = latlng;
        _fetchRoute();
      } else {
        // Reset if both are set and user taps again
        _startPoint = latlng;
        _endPoint = null;
        _routePoints.clear();
      }
    });
  }

  void _saveRoute() async {
    if (_startPoint != null && _endPoint != null) {
      await VehicleService.instance.updateVehicleRoute(
        widget.vehicleId,
        _startPoint!.latitude,
        _startPoint!.longitude,
        _endPoint!.latitude,
        _endPoint!.longitude,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Route updated and assigned for ${_vehicle.driverName}')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both start and end points on the map')),
      );
    }
  }

  void _cancelRoute() async {
    await VehicleService.instance.cancelVehicleRoute(widget.vehicleId);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Assigned route cancelled for ${_vehicle.driverName}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = _vehicle.currentLat != null && _vehicle.currentLng != null
        ? LatLng(_vehicle.currentLat!, _vehicle.currentLng!)
        : const LatLng(12.9716, 77.5946);

    final bool hasExistingRoute = _vehicle.startLat != null && _vehicle.endLat != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Assign Route: ${_vehicle.registrationNumber}', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Back',
        ),
        actions: [
          if (hasExistingRoute)
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.white),
              tooltip: 'Cancel Route',
              onPressed: _cancelRoute,
            ),
          IconButton(
            icon: const Icon(Icons.check, color: Colors.greenAccent),
            tooltip: 'Save Route',
            onPressed: _saveRoute,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 13.0,
              onTap: _handleTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.take_my_trash',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: const Color(0xFF1E3A8A),
                      strokeWidth: 5.0,
                    ),
                  ],
                ),
              if (_startPoint != null || _endPoint != null)
                MarkerLayer(
                  markers: [
                    if (_startPoint != null)
                      Marker(
                        point: _startPoint!,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on, color: Colors.green, size: 40),
                      ),
                    if (_endPoint != null)
                      Marker(
                        point: _endPoint!,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                      ),
                  ],
                ),
            ],
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
              ),
              child: Row(
                children: [
                  if (_isLoadingRoute)
                    const Padding(
                      padding: EdgeInsets.only(right: 12.0),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      _startPoint == null
                          ? 'Tap map to set Route START Point'
                          : _endPoint == null
                              ? 'Tap map to set Route END Point'
                              : 'Route ready. Tap checkmark top-right to save.',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13),
                      textAlign: TextAlign.center,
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
