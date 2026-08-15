import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/services/mock_data_service.dart';
import '../models/booking_model.dart';

class BookingProvider extends ChangeNotifier {
  List<BookingModel> _bookings = [];
  BookingModel? _activeBooking;
  bool _isLoading = false;
  String? _error;
  int _currentPage = 1;
  int _totalPages = 1;
  int _total = 0;
  StreamSubscription<List<BookingModel>>? _bookingsSubscription;

  BookingProvider() {
    _listenToBookingsStream();
  }

  List<BookingModel> get bookings => _bookings;
  BookingModel? get activeBooking => _activeBooking;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get total => _total;
  bool get hasMore => _currentPage < _totalPages;

  List<BookingModel> get activeBookings => _bookings
      .where((b) =>
          b.status != BookingStatus.completed &&
          b.status != BookingStatus.cancelled)
      .toList();

  Future<BookingModel> createBooking({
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
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final booking = await MockDataService.instance.addBooking(
        type: type,
        addressLine: addressLine,
        landmark: landmark,
        latitude: latitude,
        longitude: longitude,
        wasteType: wasteType,
        quantity: quantity,
        notes: notes,
        scheduledAt: scheduledAt,
        paymentMethod: paymentMethod,
      );

      _activeBooking = booking;
      await fetchBookings();
      return booking;
    } catch (e) {
      _error = 'Failed to create booking.';
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _listenToBookingsStream() {
    _bookingsSubscription?.cancel();
    _bookingsSubscription = MockDataService.instance.getBookingsStream().listen((allBookings) {
      _bookings = List.of(allBookings);
      _total = _bookings.length;
      _currentPage = 1;
      _totalPages = 1;
      _isLoading = false;
      
      if (_activeBooking != null) {
        try {
          _activeBooking = _bookings.firstWhere((b) => b.id == _activeBooking!.id);
        } catch (_) {
          _activeBooking = null;
        }
      } else if (activeBookings.isNotEmpty) {
        _activeBooking = activeBookings.first;
      } else {
        _activeBooking = null;
      }
      notifyListeners();
    }, onError: (e) {
      _error = 'Failed to load bookings in real-time.';
      _isLoading = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    super.dispose();
  }

  Future<void> fetchBookings({int page = 1}) async {
    // Stream handles fetching, this is a fallback trigger
    _listenToBookingsStream();
  }

  Future<BookingModel> fetchBookingById(String id) async {
    final booking = await MockDataService.instance.getBookingById(id);
    if (booking != null) return booking;
    throw Exception('Booking not found');
  }

  Future<void> cancelBooking(String id) async {
    await MockDataService.instance.cancelBooking(id);
    await fetchBookings();
  }

  Future<BookingModel> assignCollector(String bookingId) async {
    final updated = await MockDataService.instance.assignCollector(bookingId);
    _activeBooking = updated;
    await fetchBookings();
    return updated;
  }

  Future<BookingModel> completePayment(String bookingId, {String method = 'ONLINE'}) async {
    final updated = await MockDataService.instance.completePayment(bookingId, method: method);
    _activeBooking = updated;
    await fetchBookings();
    return updated;
  }

  Future<BookingModel> addRating(String bookingId, int stars, String? comment) async {
    final updated = await MockDataService.instance.addRating(bookingId, stars, comment);
    _activeBooking = updated;
    await fetchBookings();
    return updated;
  }

  void setActiveBooking(BookingModel? booking) {
    _activeBooking = booking;
    notifyListeners();
  }

  Future<BookingModel> updateStatus(String bookingId, BookingStatus newStatus) async {
    final updated = await MockDataService.instance.updateBookingStatus(bookingId, newStatus);
    await fetchBookings();
    return updated;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
