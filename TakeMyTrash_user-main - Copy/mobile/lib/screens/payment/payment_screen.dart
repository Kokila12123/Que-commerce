import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/app_button.dart';

class PaymentScreen extends StatefulWidget {
  final String bookingId;
  final BookingModel booking;
  const PaymentScreen({super.key, required this.bookingId, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isLoading = false;
  bool _isSuccess = false;
  late String _selectedMethod;

  @override
  void initState() {
    super.initState();
    _selectedMethod = widget.booking.paymentMethod == 'COD' ? 'COD' : 'ONLINE';
  }

  Future<void> _handlePayment() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await context.read<BookingProvider>().completePayment(widget.bookingId, method: _selectedMethod);

      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      context.go('/dashboard');

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment process failed. Please try again.')));
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSuccess) {
      final isCod = _selectedMethod == 'COD';
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      size: 64, color: AppColors.success),
                ),
                const SizedBox(height: 24),
                Text(
                  isCod ? 'Cash On Delivery Selected!' : 'Payment Successful!',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                Text(
                  isCod
                      ? 'Please pay ₹${widget.booking.estimatedPrice} in cash to the collector upon pickup.'
                      : 'Your pickup request has been confirmed! Redirecting to dashboard...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 32),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('Payment Option', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            Text('Select payment method for pickup', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Collector Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52, height: 52,
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: Center(child: Text((widget.booking.collectorName != null && widget.booking.collectorName!.isNotEmpty) ? widget.booking.collectorName![0].toUpperCase() : 'C', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white))),
                          ),

                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Your Collector', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                                Text(widget.booking.collectorName ?? 'Assigned', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                const SizedBox(height: 2),
                                Text('⭐ ${widget.booking.collectorRating?.toStringAsFixed(1) ?? '5.0'} rating', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          if (widget.booking.collectorPhone != null)
                            GestureDetector(
                              onTap: () => launchUrl(Uri.parse('tel:${widget.booking.collectorPhone}')),
                              child: Container(
                                width: 44, height: 44,
                                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary)),
                                child: const Icon(Icons.call, color: AppColors.primary, size: 20),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Amount Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text('Pickup Fee', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                              Text('₹49', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Waste Handling', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                              Text('₹${widget.booking.estimatedPrice - 49}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            ],
                          ),
                          const Divider(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Amount', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                              Text('₹${widget.booking.estimatedPrice}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.primary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: AppButton(
                label: _selectedMethod == 'COD' ? 'Confirm Cash On Delivery →' : 'Pay ₹${widget.booking.estimatedPrice} →',
                onPressed: _handlePayment,
                isLoading: _isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
