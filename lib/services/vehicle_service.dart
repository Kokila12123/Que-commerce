import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

class Vehicle {
  final String id;
  final String type; // 'BBMP Mobile Vehicle' or 'BBMP Truck'
  final String registrationNumber;
  final String driverName;
  final String driverPhone;
  final String authorityId;
  final String assignedArea;
  double? currentLat;
  double? currentLng;
  double? startLat;
  double? startLng;
  double? endLat;
  double? endLng;

  Vehicle({
    required this.id,
    required this.type,
    required this.registrationNumber,
    this.driverName = 'Driver Unassigned',
    this.driverPhone = '+91 98765 43210',
    this.authorityId = 'AUTH-8801',
    this.assignedArea = 'Koramangala',
    this.currentLat,
    this.currentLng,
    this.startLat,
    this.startLng,
    this.endLat,
    this.endLng,
  });

  /// Pre-defined area polygon boundaries for live tracking visualization
  static Map<String, List<LatLng>> areaBoundaries = {
    'Koramangala': [
      const LatLng(12.935, 77.610),
      const LatLng(12.942, 77.625),
      const LatLng(12.925, 77.635),
      const LatLng(12.920, 77.615),
    ],
    'Indiranagar': [
      const LatLng(12.970, 77.635),
      const LatLng(12.982, 77.648),
      const LatLng(12.968, 77.655),
      const LatLng(12.960, 77.640),
    ],
    'Jayanagar': [
      const LatLng(12.920, 77.580),
      const LatLng(12.932, 77.595),
      const LatLng(12.918, 77.605),
      const LatLng(12.910, 77.585),
    ],
    'Whitefield': [
      const LatLng(12.965, 77.740),
      const LatLng(12.978, 77.755),
      const LatLng(12.960, 77.765),
      const LatLng(12.952, 77.748),
    ],
    'HSR Layout': [
      const LatLng(12.905, 77.630),
      const LatLng(12.918, 77.645),
      const LatLng(12.902, 77.655),
      const LatLng(12.895, 77.638),
    ],
    'MG Road': [
      const LatLng(12.970, 77.600),
      const LatLng(12.978, 77.615),
      const LatLng(12.968, 77.620),
      const LatLng(12.962, 77.605),
    ],
    'Hebbal': [
      const LatLng(13.030, 77.590),
      const LatLng(13.042, 77.605),
      const LatLng(13.028, 77.615),
      const LatLng(13.020, 77.598),
    ],
    'Yelahanka': [
      const LatLng(13.090, 77.590),
      const LatLng(13.105, 77.608),
      const LatLng(13.088, 77.618),
      const LatLng(13.080, 77.598),
    ],
  };

  List<LatLng> get areaPoints {
    if (areaBoundaries.containsKey(assignedArea)) {
      return areaBoundaries[assignedArea]!;
    }
    final lower = assignedArea.toLowerCase();
    for (final entry in areaBoundaries.entries) {
      if (lower.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }
    return areaBoundaries['Koramangala']!;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'registrationNumber': registrationNumber,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'authorityId': authorityId,
      'assignedArea': assignedArea,
      'currentLat': currentLat,
      'currentLng': currentLng,
      'startLat': startLat,
      'startLng': startLng,
      'endLat': endLat,
      'endLng': endLng,
    };
  }

  factory Vehicle.fromMap(Map<String, dynamic> map, String docId) {
    return Vehicle(
      id: docId,
      type: map['type'] ?? 'BBMP Mobile Vehicle',
      registrationNumber: map['registrationNumber'] ?? docId,
      driverName: map['driverName'] ?? 'Driver #${docId.substring(0, docId.length > 4 ? 4 : docId.length)}',
      driverPhone: map['driverPhone'] ?? '+91 98765 43210',
      authorityId: map['authorityId'] ?? 'AUTH-ID-9921',
      assignedArea: map['assignedArea'] ?? 'Koramangala',
      currentLat: (map['currentLat'] as num?)?.toDouble() ?? 12.9300,
      currentLng: (map['currentLng'] as num?)?.toDouble() ?? 77.6200,
      startLat: (map['startLat'] as num?)?.toDouble(),
      startLng: (map['startLng'] as num?)?.toDouble(),
      endLat: (map['endLat'] as num?)?.toDouble(),
      endLng: (map['endLng'] as num?)?.toDouble(),
    );
  }
}

class VehicleService extends ChangeNotifier {
  VehicleService._privateConstructor() {
    _listenToFirestore();
    _loadSampleVehicles();
  }
  static final VehicleService instance = VehicleService._privateConstructor();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<Vehicle> _localVehicles = [];
  final Map<String, StreamSubscription<Position>> _trackingSubscriptions = {};

  List<Vehicle> get vehicles => _localVehicles;

  void _loadSampleVehicles() {
    if (_localVehicles.isEmpty) {
      _localVehicles.addAll([
        Vehicle(
          id: 'v1',
          type: 'BBMP Mobile Vehicle',
          registrationNumber: 'KA-01-EA-1024',
          driverName: 'Ramesh Kumar',
          driverPhone: '+91 98450 12345',
          authorityId: 'AUTH-ID-1001',
          assignedArea: 'Koramangala',
          currentLat: 12.9320,
          currentLng: 77.6220,
        ),
        Vehicle(
          id: 'v2',
          type: 'BBMP Mobile Vehicle',
          registrationNumber: 'KA-04-MB-5566',
          driverName: 'Suresh Gowda',
          driverPhone: '+91 97411 88990',
          authorityId: 'AUTH-ID-1002',
          assignedArea: 'Indiranagar',
          currentLat: 12.9720,
          currentLng: 77.6420,
        ),
        Vehicle(
          id: 'v3',
          type: 'BBMP Truck',
          registrationNumber: 'KA-03-TR-8890',
          driverName: 'Manjunath B',
          driverPhone: '+91 99002 33445',
          authorityId: 'AUTH-ID-2001',
          assignedArea: 'Jayanagar',
          currentLat: 12.9220,
          currentLng: 77.5920,
        ),
        Vehicle(
          id: 'v4',
          type: 'BBMP Truck',
          registrationNumber: 'KA-05-TR-4321',
          driverName: 'Venkatesh K',
          driverPhone: '+91 98801 55667',
          authorityId: 'AUTH-ID-2002',
          assignedArea: 'Whitefield',
          currentLat: 12.9680,
          currentLng: 77.7480,
        ),
      ]);
    }
  }

  void _listenToFirestore() {
    try {
      _firestore.collection('vehicles').snapshots().listen((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          final firestoreVehicles = snapshot.docs.map((doc) => Vehicle.fromMap(doc.data(), doc.id)).toList();
          for (final fv in firestoreVehicles) {
            final idx = _localVehicles.indexWhere((v) => v.id == fv.id);
            if (idx >= 0) {
              _localVehicles[idx] = fv;
            } else {
              _localVehicles.add(fv);
            }
          }
          notifyListeners();
        }
      });
    } catch (_) {}
  }

  Future<void> addVehicle(Vehicle vehicle) async {
    _localVehicles.add(vehicle);
    notifyListeners();
    try {
      await _firestore.collection('vehicles').doc(vehicle.id).set(vehicle.toMap());
    } catch (_) {}
  }

  Future<void> deleteVehicle(String id) async {
    _localVehicles.removeWhere((v) => v.id == id);
    stopTrackingVehicle(id);
    notifyListeners();
    try {
      await _firestore.collection('vehicles').doc(id).delete();
    } catch (_) {}
  }

  LatLng _getLatLngForArea(String area, double? currentLat, double? currentLng) {
    final lower = area.toLowerCase();
    if (lower.contains('indiranagar')) return const LatLng(12.9720, 77.6420);
    if (lower.contains('jayanagar') || lower.contains('basavanagudi')) return const LatLng(12.9220, 77.5920);
    if (lower.contains('whitefield') || lower.contains('itpl') || lower.contains('marathahalli')) return const LatLng(12.9680, 77.7480);
    if (lower.contains('hsr') || lower.contains('btm') || lower.contains('electronic')) return const LatLng(12.9050, 77.6350);
    if (lower.contains('mg road') || lower.contains('brigade') || lower.contains('commercial')) return const LatLng(12.9700, 77.6050);
    if (lower.contains('hebbal') || lower.contains('manyata') || lower.contains('kalyan')) return const LatLng(13.0300, 77.6000);
    if (lower.contains('yelahanka') || lower.contains('airport')) return const LatLng(13.0900, 77.6000);
    if (lower.contains('rajajinagar') || lower.contains('malleshwaram') || lower.contains('peenya')) return const LatLng(13.0000, 77.5500);
    if (lower.contains('koramangala')) return const LatLng(12.9320, 77.6220);
    return LatLng(currentLat ?? 12.9320, currentLng ?? 77.6220);
  }

  Future<void> updateVehicleArea(String id, String newArea) async {
    final idx = _localVehicles.indexWhere((v) => v.id == id);
    if (idx >= 0) {
      final old = _localVehicles[idx];
      final newPos = _getLatLngForArea(newArea, old.currentLat, old.currentLng);
      final updated = Vehicle(
        id: old.id,
        type: old.type,
        registrationNumber: old.registrationNumber,
        driverName: old.driverName,
        driverPhone: old.driverPhone,
        authorityId: old.authorityId,
        assignedArea: newArea,
        currentLat: newPos.latitude,
        currentLng: newPos.longitude,
        startLat: old.startLat,
        startLng: old.startLng,
        endLat: old.endLat,
        endLng: old.endLng,
      );
      _localVehicles[idx] = updated;
      notifyListeners();
      try {
        await _firestore.collection('vehicles').doc(id).set(
          updated.toMap(),
          SetOptions(merge: true),
        );
      } catch (_) {}
    }
  }

  Future<void> updateVehicleRoute(String id, double startLat, double startLng, double endLat, double endLng) async {
    final idx = _localVehicles.indexWhere((v) => v.id == id);
    if (idx >= 0) {
      _localVehicles[idx].startLat = startLat;
      _localVehicles[idx].startLng = startLng;
      _localVehicles[idx].endLat = endLat;
      _localVehicles[idx].endLng = endLng;
      notifyListeners();
    }
    try {
      await _firestore.collection('vehicles').doc(id).update({
        'startLat': startLat,
        'startLng': startLng,
        'endLat': endLat,
        'endLng': endLng,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> cancelVehicleRoute(String id) async {
    final idx = _localVehicles.indexWhere((v) => v.id == id);
    if (idx >= 0) {
      _localVehicles[idx].startLat = null;
      _localVehicles[idx].startLng = null;
      _localVehicles[idx].endLat = null;
      _localVehicles[idx].endLng = null;
      notifyListeners();
    }
    try {
      await _firestore.collection('vehicles').doc(id).update({
        'startLat': FieldValue.delete(),
        'startLng': FieldValue.delete(),
        'endLat': FieldValue.delete(),
        'endLng': FieldValue.delete(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> updateVehicleLocation(String id, double lat, double lng) async {
    final idx = _localVehicles.indexWhere((v) => v.id == id);
    if (idx >= 0) {
      _localVehicles[idx].currentLat = lat;
      _localVehicles[idx].currentLng = lng;
      notifyListeners();
    }
    try {
      await _firestore.collection('vehicles').doc(id).update({
        'currentLat': lat,
        'currentLng': lng,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  void startTrackingVehicle(String id) {
    if (_trackingSubscriptions.containsKey(id)) return;

    _trackingSubscriptions[id] = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      updateVehicleLocation(id, position.latitude, position.longitude);
    });
  }

  void stopTrackingVehicle(String id) {
    _trackingSubscriptions[id]?.cancel();
    _trackingSubscriptions.remove(id);
  }

  List<Vehicle> get mobileVehicles => _localVehicles.where((v) => v.type == 'BBMP Mobile Vehicle').toList();
  List<Vehicle> get trucks => _localVehicles.where((v) => v.type == 'BBMP Truck').toList();
}
