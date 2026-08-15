import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class RouteOptimizer {
  static List<DocumentSnapshot> optimizeRoute(
      List<DocumentSnapshot> bookings, Position currentPosition) {
    if (bookings.isEmpty) return [];

    List<DocumentSnapshot> remainingBookings = List.from(bookings);
    List<DocumentSnapshot> optimizedRoute = [];

    double currentLat = currentPosition.latitude;
    double currentLng = currentPosition.longitude;

    while (remainingBookings.isNotEmpty) {
      double minDistance = double.infinity;
      DocumentSnapshot? nearestBooking;

      for (var booking in remainingBookings) {
        final data = booking.data() as Map<String, dynamic>;
        final bLat = data['latitude'] as double?;
        final bLng = data['longitude'] as double?;

        if (bLat != null && bLng != null) {
          final distance = Geolocator.distanceBetween(
              currentLat, currentLng, bLat, bLng);
          if (distance < minDistance) {
            minDistance = distance;
            nearestBooking = booking;
          }
        }
      }

      if (nearestBooking != null) {
        optimizedRoute.add(nearestBooking);
        remainingBookings.remove(nearestBooking);

        final data = nearestBooking.data() as Map<String, dynamic>;
        currentLat = data['latitude'] ?? currentLat;
        currentLng = data['longitude'] ?? currentLng;
      } else {
        // Fallback for bookings without coordinates
        optimizedRoute.addAll(remainingBookings);
        break;
      }
    }

    return optimizedRoute;
  }
}
