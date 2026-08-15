import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingProvider>().fetchBookings();
    });
  }

  Color _getStatusColor(BookingStatus s) {
    return switch (s) {
      BookingStatus.pending => AppColors.warning,
      BookingStatus.assigned => AppColors.info,
      BookingStatus.inProgress => AppColors.primary,
      BookingStatus.completed => AppColors.success,
      BookingStatus.cancelled => AppColors.error,
    };
  }

  Future<T?> _showCenteredScaleDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => builder(ctx),
    );
  }

  void _showHistoryBookingDetails(BuildContext context, BookingModel booking) {
    _showCenteredScaleDialog(
      context: context,
      builder: (ctx) {
        final driverName = booking.collectorName ?? 'Rajesh Kumar';
        final driverPhone = booking.collectorPhone ?? '+91 98765 43210';
        final driverRating = booking.collectorRating ?? 4.9;
        final paymentText = booking.paymentMethod == 'COD'
            ? 'Cash On Delivery (COD)'
            : 'Online Paid';

        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Booking #${booking.id}',
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: const [
                              Icon(Icons.check_circle, size: 15, color: AppColors.success),
                              SizedBox(width: 4),
                              Text(
                                'Status: Done',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Collector Contact Details Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary,
                          backgroundImage: (booking.collectorAvatar != null &&
                                  booking.collectorAvatar!.isNotEmpty)
                              ? NetworkImage(booking.collectorAvatar!)
                              : null,
                          child: (booking.collectorAvatar == null ||
                                  booking.collectorAvatar!.isEmpty)
                              ? Text(
                                  driverName.isNotEmpty
                                      ? driverName[0].toUpperCase()
                                      : 'D',
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white))
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Pickup Collector',
                                  style: TextStyle(
                                      fontSize: 11, color: AppColors.textMuted)),
                              Text(driverName,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary)),
                              const SizedBox(height: 2),
                              Text('⭐ $driverRating Rating • $driverPhone',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon:
                              const Icon(Icons.call, color: Colors.white, size: 20),
                          onPressed: () => launchUrl(Uri.parse('tel:$driverPhone')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Booking Details
                  _HistoryDetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: booking.addressLine),
                  _HistoryDetailRow(
                      icon: Icons.recycling_outlined,
                      label: 'Waste Type',
                      value: '${booking.wasteType} (${booking.quantity})'),
                  _HistoryDetailRow(
                      icon: Icons.payments_outlined,
                      label: 'Payment Method',
                      value: paymentText),
                  _HistoryDetailRow(
                      icon: Icons.currency_rupee,
                      label: 'Total Amount',
                      value: '₹${booking.estimatedPrice.toStringAsFixed(0)}'),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingsProvider = context.watch<BookingProvider>();
    final bookings = bookingsProvider.bookings;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Booking History', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 24),
              child: Text(
                '${bookingsProvider.total} total',
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
      body: bookingsProvider.isLoading && bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: () => bookingsProvider.fetchBookings(),
              child: bookings.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                        const Center(child: Icon(Icons.inbox_outlined, size: 64, color: AppColors.textMuted)),
                        const SizedBox(height: 16),
                        const Center(child: Text('No bookings yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                        const SizedBox(height: 8),
                        const Center(child: Text('Your pickup history will appear here', style: TextStyle(color: AppColors.textSecondary))),
                      ],
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, duration: 400.ms)
                  : ListView.builder(
                      padding: const EdgeInsets.all(24),
                      itemCount: bookings.length,
                      itemBuilder: (context, index) {
                        final b = bookings[index];
                        final color = _getStatusColor(b.status);
                        final dateStr = b.createdAt.toString().split(' ')[0]; // Simplified for demo
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Slidable(
                            key: ValueKey(b.id),
                            endActionPane: ActionPane(
                              motion: const StretchMotion(),
                              children: [
                                SlidableAction(
                                  onPressed: (_) {
                                    HapticFeedback.mediumImpact();
                                    // Handle cancel logic
                                  },
                                  backgroundColor: AppColors.error.withOpacity(0.15),
                                  foregroundColor: AppColors.error,
                                  icon: Icons.cancel_outlined,
                                  label: 'Cancel',
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ],
                            ),
                            child: GestureDetector(
                              onTap: () => _showHistoryBookingDetails(context, b),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.textPrimary.withOpacity(0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(b.type == BookingType.immediate ? 'Immediate' : 'Scheduled', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: color.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(b.status.label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(b.addressLine, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('${b.wasteType[0].toUpperCase()}${b.wasteType.substring(1)} • ${b.quantity[0].toUpperCase()}${b.quantity.substring(1)}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('₹${(b.finalPrice ?? b.estimatedPrice).toStringAsFixed(0)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                            const SizedBox(height: 2),
                                            Text(dateStr, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        GestureDetector(
                                          onTap: () => _showHistoryBookingDetails(context, b),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary,
                                              borderRadius: BorderRadius.circular(12),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.primary.withOpacity(0.35),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: const [
                                                Icon(Icons.info_outline, size: 14, color: Colors.white),
                                                SizedBox(width: 6),
                                                Text('View Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                              ],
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
                        ).animate().fadeIn(delay: (50 * index).ms, duration: 400.ms).slideY(begin: 0.2, curve: Curves.easeOutQuad, duration: 400.ms);
                      },
                    ),
            ),
    );
  }
}

class _HistoryDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HistoryDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
