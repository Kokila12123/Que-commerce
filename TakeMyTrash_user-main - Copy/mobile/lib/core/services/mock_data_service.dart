import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import '../../models/user_model.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../models/rating_model.dart';

class MockDataService {
  static final MockDataService instance = MockDataService._internal();

  MockDataService._internal() {
    _initDefaultData();
  }

  UserModel? _currentUser;
  final List<BookingModel> _bookings = [];

  UserModel get defaultUser => UserModel(
        id: 'usr_demo_99',
        name: 'Alex Johnson',
        email: 'alex.johnson@example.com',
        phone: '+1 555-0192',
        avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
        isVerified: true,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      );

  UserModel? get currentUser => _currentUser;

  void setCurrentUser(UserModel? user) {
    _currentUser = user;
  }

  void _initDefaultData() {
    _currentUser = defaultUser;
  }

  Future<List<BookingModel>> getBookings() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: _currentUser?.id ?? defaultUser.id)
          .get();
      _bookings.clear();
      for (var doc in snapshot.docs) {
        try {
          _bookings.add(BookingModel.fromJson(doc.data()));
        } catch (e) {
          debugPrint('Error parsing booking from firestore: $e');
        }
      }
    } catch (e) {
      debugPrint('Error getting bookings from firestore: $e');
    }
    return List.unmodifiable(_bookings);
  }

  Stream<List<BookingModel>> getBookingsStream() {
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('userId', isEqualTo: _currentUser?.id ?? defaultUser.id)
        .snapshots()
        .map((snapshot) {
      _bookings.clear();
      for (var doc in snapshot.docs) {
        try {
          _bookings.add(BookingModel.fromJson(doc.data()));
        } catch (e) {
          debugPrint('Error parsing booking from firestore: $e');
        }
      }
      _bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List.unmodifiable(_bookings);
    });
  }

  Future<BookingModel?> getBookingById(String id) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('bookings').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return BookingModel.fromJson(doc.data()!);
      }
    } catch (e) {
      debugPrint('Error getting booking by id: $e');
    }
    return null;
  }

  Map<String, dynamic> bookingToMap(BookingModel booking) {
    return {
      'id': booking.id,
      'userId': booking.userId,
      'type': booking.type == BookingType.immediate ? 'IMMEDIATE' : 'SCHEDULED',
      'status': _statusToString(booking.status),
      'addressLine': booking.addressLine,
      'landmark': booking.landmark,
      'latitude': booking.latitude,
      'longitude': booking.longitude,
      'wasteType': booking.wasteType,
      'quantity': booking.quantity,
      'notes': booking.notes,
      'scheduledAt': booking.scheduledAt?.toIso8601String(),
      'collectorId': booking.collectorId,
      'collectorName': booking.collectorName,
      'collectorPhone': booking.collectorPhone,
      'collectorAvatar': booking.collectorAvatar,
      'collectorRating': booking.collectorRating,
      'collectorVehicleNumber': booking.collectorVehicleNumber,
      'driverEta': booking.driverEta,
      'paymentMethod': booking.paymentMethod,
      'estimatedPrice': booking.estimatedPrice,
      'finalPrice': booking.finalPrice,
      'createdAt': booking.createdAt.toIso8601String(),
      'updatedAt': booking.updatedAt.toIso8601String(),
      'payment': booking.payment != null ? {
        'id': booking.payment!.id,
        'bookingId': booking.payment!.bookingId,
        'orderId': booking.payment!.orderId,
        'paymentId': booking.payment!.paymentId,
        'amount': booking.payment!.amount,
        'currency': booking.payment!.currency,
        'status': booking.payment!.status == PaymentStatus.success ? 'SUCCESS' : 'PENDING',
        'paymentMethod': booking.payment!.paymentMethod == PaymentMethod.online ? 'ONLINE' : 'COD',
        'createdAt': booking.payment!.createdAt.toIso8601String(),
      } : null,
      'rating': booking.rating != null ? {
        'id': booking.rating!.id,
        'bookingId': booking.rating!.bookingId,
        'userId': booking.rating!.userId,
        'stars': booking.rating!.stars,
        'comment': booking.rating!.comment,
        'createdAt': booking.rating!.createdAt.toIso8601String(),
      } : null,
    };
  }

  String _statusToString(BookingStatus status) {
    switch (status) {
      case BookingStatus.assigned: return 'ASSIGNED';
      case BookingStatus.inProgress: return 'IN_PROGRESS';
      case BookingStatus.completed: return 'COMPLETED';
      case BookingStatus.cancelled: return 'CANCELLED';
      default: return 'PENDING';
    }
  }

  Future<BookingModel> addBooking({
    required BookingType type,
    required String addressLine,
    String? landmark,
    required double latitude,
    required double longitude,
    required String wasteType,
    required String quantity,
    String? notes,
    DateTime? scheduledAt,
    String? paymentMethod = 'ONLINE',
  }) async {
    final randId = Random().nextInt(9000) + 1000;
    final id = 'bk_$randId';
    final estimatedPrice = (Random().nextInt(15) + 10) * 10.0;

    PaymentModel? payment;
    if (paymentMethod == 'COD') {
      payment = PaymentModel(
        id: 'pay_$randId',
        bookingId: id,
        orderId: 'order_$randId',
        amount: estimatedPrice,
        currency: 'INR',
        status: PaymentStatus.pending,
        paymentMethod: PaymentMethod.cod,
        createdAt: DateTime.now(),
      );
    }

    // Default driver info in case search fails
    String collectorId = 'driver_001';
    String collectorName = 'Rajesh Kumar';
    String collectorPhone = '+91 98765 43210';
    String collectorAvatar = 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400';
    double collectorRating = 4.9;
    String collectorVehicleNumber = 'KA-01-EA-4921';
    String driverEta = '12 mins';

    try {
      // 1. Search for online drivers in collector_locations
      final onlineSnapshot = await FirebaseFirestore.instance.collection('collector_locations').get();
      double minDistance = double.infinity;
      String? nearestDriverUid;

      for (var doc in onlineSnapshot.docs) {
        final data = doc.data();
        final isOnline = data['isOnline'] ?? false;
        final vLat = (data['lat'] ?? data['currentLat']) as num?;
        final vLng = (data['lng'] ?? data['currentLng']) as num?;
        if (isOnline && vLat != null && vLng != null) {
          final distance = Geolocator.distanceBetween(latitude, longitude, vLat.toDouble(), vLng.toDouble());
          if (distance < minDistance) {
            minDistance = distance;
            nearestDriverUid = doc.id;
          }
        }
      }

      if (nearestDriverUid != null) {
        // Find the collector's profile details
        final profileDoc = await FirebaseFirestore.instance.collection('collectors').doc(nearestDriverUid).get();
        if (profileDoc.exists && profileDoc.data() != null) {
          final pData = profileDoc.data()!;
          collectorId = nearestDriverUid;
          collectorName = pData['name'] ?? collectorName;
          collectorPhone = pData['phone'] ?? collectorPhone;
          collectorVehicleNumber = pData['vehicleNumber'] ?? collectorVehicleNumber;
          
          final double mins = (minDistance / 400.0) + 2;
          driverEta = '${mins.round()} mins';
        }
      } else {
        // 2. Fallback to vehicles collection if no online drivers in collector_locations
        final vehicleSnapshot = await FirebaseFirestore.instance.collection('vehicles').get();
        if (vehicleSnapshot.docs.isNotEmpty) {
          DocumentSnapshot? nearestVehicleDoc;

          for (var doc in vehicleSnapshot.docs) {
            final data = doc.data();
            final vLat = (data['currentLat'] as num?)?.toDouble();
            final vLng = (data['currentLng'] as num?)?.toDouble();
            if (vLat != null && vLng != null) {
              final distance = Geolocator.distanceBetween(latitude, longitude, vLat, vLng);
              if (distance < minDistance) {
                minDistance = distance;
                nearestVehicleDoc = doc;
              }
            }
          }

          if (nearestVehicleDoc != null) {
            final vData = nearestVehicleDoc.data() as Map<String, dynamic>;
            final vReg = vData['registrationNumber'] ?? '';

            collectorName = vData['driverName'] ?? collectorName;
            collectorPhone = vData['driverPhone'] ?? collectorPhone;
            collectorVehicleNumber = vReg;
            
            final double mins = (minDistance / 400.0) + 2;
            driverEta = '${mins.round()} mins';

            // Check if there's a collector registered for this vehicle number
            final collectorQuery = await FirebaseFirestore.instance
                .collection('collectors')
                .where('vehicleNumber', isEqualTo: vReg)
                .limit(1)
                .get();

            if (collectorQuery.docs.isNotEmpty) {
              final cData = collectorQuery.docs.first.data();
              collectorId = cData['uid'] ?? collectorId;
              collectorName = cData['name'] ?? collectorName;
              collectorPhone = cData['phone'] ?? collectorPhone;
            } else {
              collectorId = nearestVehicleDoc.id;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error finding nearest driver: $e');
    }

    final newBooking = BookingModel(
      id: id,
      userId: _currentUser?.id ?? defaultUser.id,
      type: type,
      status: BookingStatus.assigned,
      addressLine: addressLine,
      landmark: landmark,
      latitude: latitude,
      longitude: longitude,
      wasteType: wasteType,
      quantity: quantity,
      notes: notes,
      scheduledAt: scheduledAt,
      paymentMethod: paymentMethod,
      payment: payment,
      estimatedPrice: estimatedPrice,
      collectorId: collectorId,
      collectorName: collectorName,
      collectorPhone: collectorPhone,
      collectorAvatar: collectorAvatar,
      collectorRating: collectorRating,
      collectorVehicleNumber: collectorVehicleNumber,
      driverEta: driverEta,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      final mapData = bookingToMap(newBooking);
      await FirebaseFirestore.instance.collection('bookings').doc(id).set(mapData);

      // Also notify collector
      await FirebaseFirestore.instance.collection('driver_notifications').add({
        'driverId': collectorId,
        'reportId': id,
        'message': 'New trash collection booking at $addressLine. Waste type: $wasteType',
        'timestamp': DateTime.now().toIso8601String(),
        'type': 'NEW_REPORT',
      });
    } catch (e) {
      debugPrint('Error saving booking to Firestore: $e');
    }

    _bookings.insert(0, newBooking);
    return newBooking;
  }

  Future<BookingModel> assignCollector(String bookingId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': 'ASSIGNED',
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx != -1) {
      _bookings[idx] = _bookings[idx].copyWith(status: BookingStatus.assigned);
      return _bookings[idx];
    }
    throw Exception('Booking not found');
  }

  Future<BookingModel> updateBookingStatus(String bookingId, BookingStatus newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': _statusToString(newStatus),
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx != -1) {
      _bookings[idx] = _bookings[idx].copyWith(status: newStatus);
      return _bookings[idx];
    }
    throw Exception('Booking not found');
  }

  Future<BookingModel> completePayment(String bookingId, {String method = 'ONLINE'}) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) throw Exception('Booking not found');
    final booking = _bookings[idx];
    final isCod = method == 'COD';
    final payment = PaymentModel(
      id: 'pay_${Random().nextInt(9000) + 1000}',
      bookingId: bookingId,
      orderId: 'order_${Random().nextInt(90000) + 10000}',
      paymentId: isCod ? 'pay_cod_${Random().nextInt(90000) + 10000}' : 'pay_rcpt_${Random().nextInt(90000) + 10000}',
      amount: booking.estimatedPrice,
      currency: 'INR',
      status: isCod ? PaymentStatus.pending : PaymentStatus.success,
      paymentMethod: isCod ? PaymentMethod.cod : PaymentMethod.online,
      createdAt: DateTime.now(),
    );

    final updated = booking.copyWith(
      payment: payment,
      paymentMethod: method,
      status: BookingStatus.assigned,
    );

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'payment': {
          'id': payment.id,
          'bookingId': payment.bookingId,
          'orderId': payment.orderId,
          'paymentId': payment.paymentId,
          'amount': payment.amount,
          'currency': payment.currency,
          'status': isCod ? 'PENDING' : 'SUCCESS',
          'paymentMethod': isCod ? 'COD' : 'ONLINE',
          'createdAt': payment.createdAt.toIso8601String(),
        },
        'paymentMethod': method,
        'status': 'ASSIGNED',
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    _bookings[idx] = updated;
    return updated;
  }

  Future<BookingModel> addRating(String bookingId, int stars, String? comment) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) throw Exception('Booking not found');
    final booking = _bookings[idx];
    final rating = RatingModel(
      id: 'rat_${Random().nextInt(9000) + 1000}',
      bookingId: bookingId,
      userId: booking.userId,
      stars: stars,
      comment: comment,
      createdAt: DateTime.now(),
    );

    final newBookingRating = BookingModel(
      id: booking.id,
      userId: booking.userId,
      type: booking.type,
      status: booking.status,
      addressLine: booking.addressLine,
      landmark: booking.landmark,
      latitude: booking.latitude,
      longitude: booking.longitude,
      wasteType: booking.wasteType,
      quantity: booking.quantity,
      notes: booking.notes,
      scheduledAt: booking.scheduledAt,
      collectorId: booking.collectorId,
      collectorName: booking.collectorName,
      collectorPhone: booking.collectorPhone,
      collectorAvatar: booking.collectorAvatar,
      collectorRating: booking.collectorRating,
      collectorVehicleNumber: booking.collectorVehicleNumber,
      driverEta: booking.driverEta,
      paymentMethod: booking.paymentMethod,
      estimatedPrice: booking.estimatedPrice,
      finalPrice: booking.finalPrice,
      payment: booking.payment,
      rating: rating,
      createdAt: booking.createdAt,
      updatedAt: DateTime.now(),
    );

    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'rating': {
          'id': rating.id,
          'bookingId': rating.bookingId,
          'userId': rating.userId,
          'stars': rating.stars,
          'comment': rating.comment,
          'createdAt': rating.createdAt.toIso8601String(),
        },
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    _bookings[idx] = newBookingRating;
    return newBookingRating;
  }

  Future<void> cancelBooking(String bookingId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': 'CANCELLED',
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx != -1) {
      _bookings[idx] = _bookings[idx].copyWith(status: BookingStatus.cancelled);
    }
  }

  // --- Auth & Profile Mock Methods ---
  final Map<String, String> _generatedOtps = {};

  String sendOtp(String destination, String channel) {
    final otp = '123456';
    _generatedOtps[destination] = otp;
    return otp;
  }

  bool verifyOtp(String destination, String otp) {
    if (_generatedOtps[destination] == otp || otp == '123456' || otp == '1234') {
      _generatedOtps.remove(destination);
      return true;
    }
    return false;
  }

  bool verifyPassword(String password) {
    return password.isNotEmpty && password.length >= 4;
  }
}
