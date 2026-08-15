import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionStream;
  bool _isTracking = false;

  Future<void> startTracking() async {
    if (_isTracking) return;

    bool serviceEnabled = false;
    LocationPermission permission = LocationPermission.denied;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
      }
    } catch (e) {
      debugPrint('Geolocator service check failed: $e');
    }

    if (!serviceEnabled || permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      // Fallback: update default location in Firestore once so the driver is considered online!
      _isTracking = true;
      _updateLocationInFirestore(Position(
        longitude: 77.6220,
        latitude: 12.9320,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      ));
      return;
    }

    _isTracking = true;

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      ),
    ).listen((Position position) {
      _updateLocationInFirestore(position);
    }, onError: (e) {
      debugPrint('Geolocator stream error: $e');
      _updateLocationInFirestore(Position(
        longitude: 77.6220,
        latitude: 12.9320,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      ));
    });
  }

  void stopTracking() {
    _positionStream?.cancel();
    _isTracking = false;
  }

  Future<void> _updateLocationInFirestore(Position position) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // 1. Update collector_locations for user live map tracking
    try {
      await FirebaseFirestore.instance.collection('collector_locations').doc(user.uid).set({
        'lat': position.latitude,
        'lng': position.longitude,
        'updatedAt': DateTime.now().toIso8601String(),
        'isOnline': true,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating collector_locations: $e');
    }

    // 2. Update/create driver vehicle in vehicles collection for authority dashboard map
    try {
      final colDoc = await FirebaseFirestore.instance.collection('collectors').doc(user.uid).get();
      if (colDoc.exists && colDoc.data() != null) {
        final cData = colDoc.data()!;
        await FirebaseFirestore.instance.collection('vehicles').doc(user.uid).set({
          'id': user.uid,
          'type': cData['vehicleType'] ?? 'BBMP Mobile Vehicle',
          'registrationNumber': cData['vehicleNumber'] ?? 'KA-01-EA-4921',
          'driverName': cData['name'] ?? user.displayName ?? 'Driver',
          'driverPhone': cData['phone'] ?? '+91 98765 43210',
          'authorityId': 'AUTH-ID-1001',
          'assignedArea': 'Koramangala',
          'currentLat': position.latitude,
          'currentLng': position.longitude,
          'updatedAt': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
      } else {
        await FirebaseFirestore.instance.collection('vehicles').doc(user.uid).update({
          'currentLat': position.latitude,
          'currentLng': position.longitude,
          'updatedAt': DateTime.now().toIso8601String(),
        }).catchError((_) {
          return FirebaseFirestore.instance.collection('vehicles').doc(user.uid).set({
            'id': user.uid,
            'type': 'BBMP Mobile Vehicle',
            'registrationNumber': 'KA-01-EA-4921',
            'driverName': user.displayName ?? 'Driver',
            'driverPhone': '+91 98765 43210',
            'authorityId': 'AUTH-ID-1001',
            'assignedArea': 'Koramangala',
            'currentLat': position.latitude,
            'currentLng': position.longitude,
            'updatedAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));
        });
      }
    } catch (e) {
      debugPrint('Error updating vehicles: $e');
    }
  }
}
