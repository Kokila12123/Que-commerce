import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerProfile {
  final String uid;
  String name;
  String email;
  String phone;
  String address;
  String area;

  CustomerProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.area,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'area': area,
    };
  }

  factory CustomerProfile.fromMap(Map<String, dynamic> map, String uid) {
    return CustomerProfile(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      area: map['area'] ?? 'Central Ward',
    );
  }
}

class CustomerReport {
  final String id;
  final String customerUid;
  final String customerName;
  final double lat;
  final double lng;
  final String address;
  final String area;
  final String assignedDriverId;
  final String assignedDriverName;
  final String status; // 'SUBMITTED', 'CANCELLED', 'RESOLVED'
  final DateTime timestamp;

  CustomerReport({
    required this.id,
    required this.customerUid,
    required this.customerName,
    required this.lat,
    required this.lng,
    required this.address,
    required this.area,
    required this.assignedDriverId,
    required this.assignedDriverName,
    required this.status,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerUid': customerUid,
      'customerName': customerName,
      'lat': lat,
      'lng': lng,
      'address': address,
      'area': area,
      'assignedDriverId': assignedDriverId,
      'assignedDriverName': assignedDriverName,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory CustomerReport.fromMap(Map<String, dynamic> map, String id) {
    return CustomerReport(
      id: id,
      customerUid: map['customerUid'] ?? '',
      customerName: map['customerName'] ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0.0,
      address: map['address'] ?? '',
      area: map['area'] ?? 'Central Ward',
      assignedDriverId: map['assignedDriverId'] ?? '',
      assignedDriverName: map['assignedDriverName'] ?? '',
      status: map['status'] ?? 'SUBMITTED',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp']) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CustomerService extends ChangeNotifier {
  CustomerService._privateConstructor() {
    _listenToAuthChanges();
  }
  static final CustomerService instance = CustomerService._privateConstructor();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  CustomerProfile? _currentProfile;
  List<CustomerReport> _myReports = [];
  List<Map<String, dynamic>> _notifications = [];
  final List<Map<String, dynamic>> _reviews = [];

  CustomerProfile? get currentProfile => _currentProfile;
  List<CustomerReport> get myReports => _myReports;
  List<Map<String, dynamic>> get notifications => _notifications;
  List<Map<String, dynamic>> get reviews => _reviews;

  // Active reports count (SUBMITTED) for the current customer
  int get activeReportsCount =>
      _myReports.where((r) => r.status == 'SUBMITTED').length;

  static const int maxReportsPerPeriod = 2;

  void _listenToAuthChanges() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _loadCustomerProfile(user.uid);
        _listenToCustomerReports(user.uid);
        _listenToNotifications(user.uid);
      } else {
        _currentProfile = null;
        _myReports.clear();
        _notifications.clear();
        notifyListeners();
      }
    });
  }

  Future<void> _loadCustomerProfile(String uid) async {
    try {
      final doc = await _firestore.collection('customers').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        _currentProfile = CustomerProfile.fromMap(doc.data()!, uid);
      } else {
        final authUser = FirebaseAuth.instance.currentUser;
        _currentProfile = CustomerProfile(
          uid: uid,
          name: authUser?.displayName ?? 'Customer User',
          email: authUser?.email ?? '',
          phone: '+91 9876543210',
          address: 'MG Road, Sector 4',
          area: 'Central Ward',
        );
        await saveProfile(_currentProfile!);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading customer profile: $e');
    }
  }

  Future<void> saveProfile(CustomerProfile profile) async {
    _currentProfile = profile;
    notifyListeners();
    try {
      await _firestore.collection('customers').doc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving customer profile: $e');
    }
  }

  void _listenToCustomerReports(String customerUid) {
    _firestore
        .collection('customer_reports')
        .where('customerUid', isEqualTo: customerUid)
        .snapshots()
        .listen((snapshot) {
      _myReports = snapshot.docs
          .map((doc) => CustomerReport.fromMap(doc.data(), doc.id))
          .toList();
      _myReports.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      notifyListeners();
    });
  }

  void _listenToNotifications(String customerUid) {
    _firestore
        .collection('customer_notifications')
        .where('customerUid', isEqualTo: customerUid)
        .snapshots()
        .listen((snapshot) {
      _notifications = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      _notifications.sort((a, b) {
        final aTime = a['timestamp'] ?? '';
        final bTime = b['timestamp'] ?? '';
        return bTime.toString().compareTo(aTime.toString());
      });
      notifyListeners();
    });
  }

  /// Submit a new report with 2-report limit check
  Future<Map<String, dynamic>> submitReport({
    required double lat,
    required double lng,
    required String address,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return {'success': false, 'message': 'User not authenticated'};
    }

    if (activeReportsCount >= maxReportsPerPeriod) {
      return {
        'success': false,
        'message':
            'Limit reached: You can submit a maximum of $maxReportsPerPeriod reports per period for this area.',
      };
    }

    // Resolve assigned driver/authority for customer's area
    String driverId = 'driver_001';
    String driverName = 'BBMP Collector #402';
    
    try {
      final vehicleDocs = await _firestore.collection('vehicles').limit(1).get();
      if (vehicleDocs.docs.isNotEmpty) {
        final vData = vehicleDocs.docs.first.data();
        driverId = vehicleDocs.docs.first.id;
        driverName = '${vData['registrationNumber']} (${vData['type'] ?? 'Driver'})';
      }
    } catch (_) {}

    final reportId = _firestore.collection('customer_reports').doc().id;
    final newReport = CustomerReport(
      id: reportId,
      customerUid: user.uid,
      customerName: _currentProfile?.name ?? 'Customer',
      lat: lat,
      lng: lng,
      address: address,
      area: _currentProfile?.area ?? 'Central Ward',
      assignedDriverId: driverId,
      assignedDriverName: driverName,
      status: 'SUBMITTED',
      timestamp: DateTime.now(),
    );

    try {
      await _firestore.collection('customer_reports').doc(reportId).set(newReport.toMap());
      
      // Notify assigned driver in driver_notifications collection
      await _firestore.collection('driver_notifications').add({
        'driverId': driverId,
        'reportId': reportId,
        'message': 'New customer report submitted in ${newReport.area} at $address',
        'timestamp': DateTime.now().toIso8601String(),
        'type': 'NEW_REPORT',
      });

      return {'success': true, 'report': newReport};
    } catch (e) {
      return {'success': false, 'message': 'Failed to submit report: $e'};
    }
  }

  /// Cancel an active report and notify assigned driver
  Future<bool> cancelReport(String reportId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('customer_reports').doc(reportId).get();
      if (doc.exists) {
        final report = CustomerReport.fromMap(doc.data()!, doc.id);
        await _firestore.collection('customer_reports').doc(reportId).update({
          'status': 'CANCELLED',
          'cancelledAt': DateTime.now().toIso8601String(),
        });

        // Notify assigned driver that report has been withdrawn
        await _firestore.collection('driver_notifications').add({
          'driverId': report.assignedDriverId,
          'reportId': reportId,
          'message': 'Report #${reportId.length >= 6 ? reportId.substring(0, 6) : reportId} has been withdrawn by customer ${report.customerName}.',
          'timestamp': DateTime.now().toIso8601String(),
          'type': 'REPORT_WITHDRAWN',
        });

        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error cancelling report: $e');
    }
    return false;
  }

  /// Submit a complaint to authority
  Future<bool> submitAuthorityComplaint(String message) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      await _firestore.collection('authority_complaints').add({
        'customerUid': user.uid,
        'customerName': _currentProfile?.name ?? 'Customer',
        'customerPhone': _currentProfile?.phone ?? '',
        'area': _currentProfile?.area ?? 'Central Ward',
        'message': message,
        'status': 'PENDING_AUTHORITY_REVIEW',
        'timestamp': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('Error submitting complaint: $e');
      return false;
    }
  }

  /// Submit customer review (5-star rating + written review)
  Future<bool> submitReview({required double rating, required String comment}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      await _firestore.collection('customer_reviews').add({
        'customerUid': user.uid,
        'customerName': _currentProfile?.name ?? 'Customer',
        'rating': rating,
        'comment': comment,
        'timestamp': DateTime.now().toIso8601String(),
      });
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error submitting review: $e');
      return false;
    }
  }

  /// Send notification to customer (called when driver clicks Start or Finish)
  static Future<void> sendNotificationToCustomer({
    required String customerUid,
    required String title,
    required String message,
    required String type, // 'TRIP_STARTED', 'TRASH_COLLECTED'
  }) async {
    try {
      await FirebaseFirestore.instance.collection('customer_notifications').add({
        'customerUid': customerUid,
        'title': title,
        'message': message,
        'type': type,
        'timestamp': DateTime.now().toIso8601String(),
        'read': false,
      });
    } catch (e) {
      debugPrint('Error sending customer notification: $e');
    }
  }
}
