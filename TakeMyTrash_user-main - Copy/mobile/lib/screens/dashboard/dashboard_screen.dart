import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_profile_drawer.dart';

Future<T?> showCenteredScaleDialog<T>({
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

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isActiveExpanded = false;
  bool _isHistoryExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingProvider>().fetchBookings();
    });
  }

  void _onBookingTap(BookingModel b) {
    _showActiveBookingDetails(context, b);
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout',
            style: TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        content: const Text('Do you wanna logout?',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              Navigator.pop(context); // Close end drawer
              await context.read<AuthProvider>().logout();
              if (mounted) {
                context.go('/login');
              }
            },
            child: const Text('Logout',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditProfileModal(BuildContext context, UserModel user) {
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final emailCtrl = TextEditingController(text: user.email);
    final avatarCtrl = TextEditingController(text: user.avatarUrl ?? '');

    showCenteredScaleDialog(
      context: context,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Dialog(
              backgroundColor: AppColors.surface,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Edit Profile',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: AppColors.textMuted),
                            onPressed: () => Navigator.pop(modalCtx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Avatar preview with Gallery option
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: AppColors.primaryLight,
                              backgroundImage: (avatarCtrl.text
                                          .startsWith('http://') ||
                                      avatarCtrl.text.startsWith('https://') ||
                                      avatarCtrl.text.startsWith('blob:'))
                                  ? NetworkImage(avatarCtrl.text)
                                  : (!kIsWeb &&
                                          avatarCtrl.text.isNotEmpty &&
                                          File(avatarCtrl.text).existsSync()
                                      ? FileImage(File(avatarCtrl.text))
                                          as ImageProvider
                                      : (avatarCtrl.text.isNotEmpty
                                          ? NetworkImage(avatarCtrl.text)
                                          : null)),
                              child: avatarCtrl.text.isEmpty
                                  ? const Icon(Icons.person,
                                      size: 44, color: AppColors.primary)
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () async {
                                try {
                                  final picker = ImagePicker();
                                  final XFile? image = await picker.pickImage(
                                      source: ImageSource.gallery);
                                  if (image != null) {
                                    avatarCtrl.text = image.path;
                                    setModalState(() {});
                                  }
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content:
                                            Text('Failed to pick image: $e')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 18, color: AppColors.primary),
                              label: const Text(
                                'Choose from Gallery',
                                style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      AppTextField(
                        label: 'Full Name',
                        hint: 'Enter your name',
                        controller: nameCtrl,
                        prefixIcon: Icons.person_outline,
                      ),
                      const SizedBox(height: 12),

                      AppTextField(
                        label: 'Profile Image URL (Optional)',
                        hint: 'https://...',
                        controller: avatarCtrl,
                        prefixIcon: Icons.image_outlined,
                        onChanged: (v) => setModalState(() {}),
                      ),
                      const SizedBox(height: 12),

                      AppTextField(
                        label: 'Phone Number',
                        hint: 'Enter phone number',
                        controller: phoneCtrl,
                        prefixIcon: Icons.phone_outlined,
                      ),
                      const SizedBox(height: 12),

                      AppTextField(
                        label: 'Email Address',
                        hint: 'Enter email address',
                        controller: emailCtrl,
                        prefixIcon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 24),

                      AppButton(
                        label: 'Save Profile Changes',
                        onPressed: () async {
                          final newPhone = phoneCtrl.text.trim();
                          final newEmail = emailCtrl.text.trim();
                          final phoneChanged = newPhone != user.phone;
                          final emailChanged = newEmail != user.email;

                          if (phoneChanged || emailChanged) {
                            // Trigger OTP verification requirement
                            final channel = await _showOtpChannelSelection(
                                modalCtx,
                                phoneChanged,
                                emailChanged,
                                newPhone,
                                newEmail);
                            if (channel == null)
                              return; // User cancelled OTP choice

                            final targetDestination =
                                channel == 'SMS' ? newPhone : newEmail;
                            final auth = context.read<AuthProvider>();
                            auth.sendOtp(targetDestination, channel);

                            final verified = await _showOtpVerificationDialog(
                                modalCtx, targetDestination, channel);
                            if (!verified) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'OTP verification failed. Changes not saved.')),
                                );
                              }
                              return;
                            }
                          }

                          // Apply profile changes
                          if (mounted) {
                            await context.read<AuthProvider>().updateProfile(
                                  name: nameCtrl.text.trim(),
                                  phone: newPhone,
                                  email: newEmail,
                                  avatarUrl: avatarCtrl.text.trim().isEmpty
                                      ? null
                                      : avatarCtrl.text.trim(),
                                );
                            Navigator.pop(modalCtx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Profile updated successfully!'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _showOtpChannelSelection(BuildContext context,
      bool phoneChanged, bool emailChanged, String phone, String email) async {
    return showCenteredScaleDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Verification Required',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        content: const Text(
          'To update your contact information, please choose how you would like to receive your OTP code:',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'SMS'),
            child: Text('SMS to $phone',
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'EMAIL'),
            child: Text('Email to $email',
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<bool> _showOtpVerificationDialog(
      BuildContext context, String destination, String channel) async {
    final otpCtrl = TextEditingController(text: '123456');
    bool isVerifying = false;

    final result = await showCenteredScaleDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Enter OTP ($channel)',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'We have sent a verification code to $destination. (Default code: 123456)',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: '6-Digit OTP Code',
                hint: '123456',
                controller: otpCtrl,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.lock_clock_outlined,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: isVerifying
                  ? null
                  : () async {
                      setDialogState(() => isVerifying = true);
                      await Future.delayed(const Duration(milliseconds: 400));
                      final auth = context.read<AuthProvider>();
                      final valid =
                          auth.verifyOtp(destination, otpCtrl.text.trim());
                      Navigator.pop(ctx, valid);
                    },
              child: isVerifying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Verify OTP',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    return result ?? false;
  }

  void _showChangePasswordModal(BuildContext context) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();

    int step =
        1; // Step 1: verify current password; Step 2: enter new password 2 times
    bool isVerifying = false;
    String? errorMsg;

    showCenteredScaleDialog(
      context: context,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Dialog(
              backgroundColor: AppColors.surface,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Navy Blue Header with Blue Accent
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.4), width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFF60A5FA).withValues(alpha: 0.5), width: 1),
                              ),
                              child: const Icon(Icons.lock_rounded,
                                  color: Color(0xFF60A5FA), size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step == 1
                                        ? 'Verify Current Password'
                                        : 'Set New Password',
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    step == 1
                                        ? 'Account Security Check'
                                        : 'Update Account Credentials',
                                    style: const TextStyle(
                                        fontSize: 11, color: Color(0xFF93C5FD)),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () => Navigator.pop(modalCtx),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (errorMsg != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: AppColors.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(errorMsg!,
                                      style: const TextStyle(
                                          color: AppColors.error, fontSize: 12))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (step == 1) ...[
                        const Text(
                          'Please verify your existing password before setting a new password.',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'Existing Password',
                          hint: 'Enter your current password',
                          controller: currentPassCtrl,
                          isPassword: true,
                          prefixIcon: Icons.lock_outline,
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () async {
                              final auth = context.read<AuthProvider>();
                              final user = auth.user;
                              final phone = user?.phone ?? '+1 555-0192';
                              final email = user?.email ?? 'user@example.com';

                              final channel = await _showOtpChannelSelection(
                                  modalCtx, true, true, phone, email);
                              if (channel == null) return;

                              final targetDestination =
                                  channel == 'SMS' ? phone : email;
                              auth.sendOtp(targetDestination, channel);

                              final verified = await _showOtpVerificationDialog(
                                  modalCtx, targetDestination, channel);
                              if (verified) {
                                setModalState(() {
                                  step = 2;
                                  errorMsg = null;
                                });
                              } else {
                                setModalState(() {
                                  errorMsg =
                                      'OTP verification failed. Cannot reset password.';
                                });
                              }
                            },
                            child: const Text(
                              'Forgot password?',
                              style: TextStyle(
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                            ),
                            elevation: 4,
                            shadowColor: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          icon: isVerifying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.verified_user_outlined,
                                  size: 20, color: Color(0xFF60A5FA)),
                          label: const Text(
                            'Verify Existing Password',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          onPressed: isVerifying
                              ? null
                              : () async {
                                  setModalState(() {
                                    isVerifying = true;
                                    errorMsg = null;
                                  });
                                  final auth = context.read<AuthProvider>();
                                  final isValid =
                                      auth.verifyCurrentPassword(currentPassCtrl.text);
                                  await Future.delayed(const Duration(milliseconds: 300));
                                  setModalState(() => isVerifying = false);

                                  if (isValid) {
                                    setModalState(() {
                                      step = 2;
                                      errorMsg = null;
                                    });
                                  } else {
                                    setModalState(() {
                                      errorMsg =
                                          'Incorrect current password. Please try again.';
                                    });
                                  }
                                },
                        ),
                      ] else ...[
                        const Text(
                          'Enter your new password two times to confirm.',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'New Password',
                          hint: 'Enter new password',
                          controller: newPassCtrl,
                          isPassword: true,
                          prefixIcon: Icons.lock_outline,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: 'Confirm New Password',
                          hint: 'Type new password again',
                          controller: confirmPassCtrl,
                          isPassword: true,
                          prefixIcon: Icons.lock_reset_outlined,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                            ),
                            elevation: 4,
                            shadowColor: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          icon: isVerifying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.security_rounded,
                                  size: 20, color: Color(0xFF60A5FA)),
                          label: const Text(
                            'Update Password',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          onPressed: isVerifying
                              ? null
                              : () async {
                                  final p1 = newPassCtrl.text;
                                  final p2 = confirmPassCtrl.text;

                                  if (p1.isEmpty || p1.length < 4) {
                                    setModalState(() => errorMsg =
                                        'Password must be at least 4 characters long.');
                                    return;
                                  }
                                  if (p1 != p2) {
                                    setModalState(() => errorMsg =
                                        'New passwords do not match. Please check again.');
                                    return;
                                  }

                                  setModalState(() => isVerifying = true);
                                  await Future.delayed(const Duration(milliseconds: 400));
                                  setModalState(() => isVerifying = false);

                                  Navigator.pop(modalCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Password updated successfully!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showActiveBookingDetails(BuildContext context, BookingModel booking) {
    showCenteredScaleDialog(
      context: context,
      builder: (ctx) {
        final driverName = booking.collectorName ?? 'Rajesh Kumar';
        final driverPhone = booking.collectorPhone ?? '+91 98765 43210';
        final driverEta = booking.driverEta ?? '10 mins away';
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
                          Text(
                            'Status: ${booking.status.label}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700),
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

                  // ETA Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_filled,
                            color: AppColors.primary, size: 24),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Estimated Arrival',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600)),
                            Text(driverEta,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Collector Info Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary,
                          child: Icon(Icons.person, color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                  _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: booking.addressLine),
                  _DetailRow(
                      icon: Icons.recycling_outlined,
                      label: 'Waste Type',
                      value: '${booking.wasteType} (${booking.quantity})'),
                  _DetailRow(
                      icon: Icons.payments_outlined,
                      label: 'Payment Method',
                      value: paymentText),
                  _DetailRow(
                      icon: Icons.currency_rupee,
                      label: 'Total Amount',
                      value: '₹${booking.estimatedPrice.toStringAsFixed(0)}'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showHistoryBookingDetails(BuildContext context, BookingModel booking) {
    showCenteredScaleDialog(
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
                  _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: booking.addressLine),
                  _DetailRow(
                      icon: Icons.recycling_outlined,
                      label: 'Waste Type',
                      value: '${booking.wasteType} (${booking.quantity})'),
                  _DetailRow(
                      icon: Icons.payments_outlined,
                      label: 'Payment Method',
                      value: paymentText),
                  _DetailRow(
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
    final auth = context.watch<AuthProvider>();
    final bookings = context.watch<BookingProvider>();
    final user = auth.user;
    final active = bookings.activeBookings;
    final recent = bookings.bookings
        .where((b) =>
            b.status == BookingStatus.completed ||
            b.status == BookingStatus.cancelled)
        .toList();

    final userName = user?.name ?? 'User';
    final hasUserAvatar =
        user?.avatarUrl != null && user!.avatarUrl!.trim().isNotEmpty;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const AppProfileDrawer(),
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        onRefresh: () => bookings.fetchBookings(),
        child: CustomScrollView(
          slivers: [
            // Top Header Container (Navy Blue with White Accents)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 16, 24, 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top Left: "Hi <username>" with profile image or icon
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Welcome back',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                          Text(
                            'Hi $userName',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      // Top Right: User Icon Button to slide out right drawer
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white.withOpacity(0.3), width: 1.5),
                          ),
                          child: const Icon(Icons.person_outline,
                              color: Colors.white, size: 22),
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _scaffoldKey.currentState?.openEndDrawer();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Live Ward Garbage Vehicle Map (Right above Book A Pickup)
            const SliverToBoxAdapter(
              child: _WardGarbageVehicleMapWidget(),
            ),

            // Book A Pickup Section
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Book A Pickup',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Fast pickup with single-click location & COD',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Center(
                                    child: Icon(Icons.local_shipping_rounded,
                                        color: Colors.white, size: 28)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                  ),
                                  icon: const Icon(Icons.bolt,
                                      size: 18, color: AppColors.primary),
                                  label: const Text('Immediate Pickup',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800)),
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    context.push('/booking-address',
                                        extra: 'IMMEDIATE');
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Colors.white.withOpacity(0.18),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                  ),
                                  icon: const Icon(Icons.calendar_today_outlined,
                                      size: 18, color: Colors.white),
                                  label: const Text('Schedule Pickup',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800)),
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    context.push('/booking-address',
                                        extra: 'SCHEDULED');
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Active Booking Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isActiveExpanded = !_isActiveExpanded;
                        });
                      },
                      child: Row(
                        children: [
                          const Text(
                            'Active Booking',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            _isActiveExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ],
                      ),
                    ),
                    if (active.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${active.length} Active',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (_isActiveExpanded) ...[
              if (active.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.inventory_2_outlined, size: 32, color: AppColors.textMuted),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('No Active Bookings',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: AppColors.textPrimary)),
                                SizedBox(height: 2),
                                Text(
                                    'Tap "Book A Pickup" above to schedule a new waste pickup.',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                      child: _ActiveCard(
                        booking: active[i],
                        onTap: () => _onBookingTap(active[i]),
                      ),
                    ),
                    childCount: active.length,
                  ),
                ),
            ],

            // Recent Pickups / History Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isHistoryExpanded = !_isHistoryExpanded;
                        });
                      },
                      child: Row(
                        children: [
                          const Text(
                            'History',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            _isHistoryExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ],
                      ),
                    ),
                    if (recent.isNotEmpty)
                      const Text(
                        'Recent Pickups',
                        style:
                            TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),

            if (_isHistoryExpanded) ...[
              if (recent.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(
                        child: Text('No pickup history yet.',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 13)),
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                      child: _RecentCard(
                        booking: recent[i],
                        onTap: () =>
                            _showHistoryBookingDetails(context, recent[i]),
                      ),
                    ),
                    childCount: recent.length,
                  ),
                ),
            ],

            const SliverPadding(padding: EdgeInsets.only(bottom: 60)),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(label,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onTap;

  const _ActiveCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final paymentLabel =
        booking.paymentMethod == 'COD' ? 'Cash On Delivery' : 'Online';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${booking.status.emoji} ${booking.status.label}',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  booking.type == BookingType.immediate
                      ? 'Immediate'
                      : 'Scheduled',
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.addressLine,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.recycling_outlined,
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(
                  '${booking.wasteType} • ${booking.quantity}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('₹${booking.estimatedPrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                    Text(paymentLabel,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textMuted)),
                  ],
                ),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                        Icon(Icons.info_outline,
                            size: 14, color: Colors.white),
                        SizedBox(width: 6),
                        Text('View Details',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onTap;

  const _RecentCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isSuccess = booking.status == BookingStatus.completed;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(booking.status.emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${booking.wasteType[0].toUpperCase()}${booking.wasteType.substring(1)} Waste',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.addressLine,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${booking.estimatedPrice.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    booking.status.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSuccess ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: onTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                      Text(
                        'View Details',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<LatLng> _getRoadWaypoints(LatLng start, LatLng end) {
  final double latDiff = end.latitude - start.latitude;
  final double lngDiff = end.longitude - start.longitude;

  return [
    start,
    LatLng(start.latitude + (latDiff * 0.45), start.longitude),
    LatLng(start.latitude + (latDiff * 0.45), start.longitude + (lngDiff * 0.85)),
    LatLng(end.latitude, start.longitude + (lngDiff * 0.85)),
    end,
  ];
}

class _WardGarbageVehicleMapWidget extends StatefulWidget {
  const _WardGarbageVehicleMapWidget();

  @override
  State<_WardGarbageVehicleMapWidget> createState() =>
      _WardGarbageVehicleMapWidgetState();
}

class _WardGarbageVehicleMapWidgetState
    extends State<_WardGarbageVehicleMapWidget> {
  Timer? _animTimer;
  final ValueNotifier<double> _offsetNotifier = ValueNotifier<double>(0.0);
  final _mapController = MapController();
  LatLng? _userLocation;
  bool _isLocating = false;
  String? _lastCollectorId;
  Stream<DocumentSnapshot>? _driverStream;

  void _updateDriverStream(String? collectorId) {
    if (collectorId == _lastCollectorId) return;
    _lastCollectorId = collectorId;
    if (collectorId == null) {
      _driverStream = null;
    } else if (collectorId.startsWith('v')) {
      _driverStream = FirebaseFirestore.instance.collection('vehicles').doc(collectorId).snapshots();
    } else {
      _driverStream = FirebaseFirestore.instance.collection('collector_locations').doc(collectorId).snapshots();
    }
  }

  final List<Map<String, dynamic>> _vehicles = [
    {
      'id': 'Truck #W12',
      'baseLat': 12.9730,
      'baseLng': 77.5950,
      'driverName': 'Rajesh Kumar',
      'driverPhone': '+91 98765 43210',
      'status': 'Collecting Dry Waste',
      'rating': '4.9 ⭐',
      'type': 'General Waste Truck',
    },
    {
      'id': 'Truck #W15',
      'baseLat': 12.9700,
      'baseLng': 77.5930,
      'driverName': 'Suresh Patel',
      'driverPhone': '+91 98123 45678',
      'status': 'Recyclables Route',
      'rating': '4.8 ⭐',
      'type': 'Recyclables Unit',
    },
    {
      'id': 'Truck #W18',
      'baseLat': 12.9740,
      'baseLng': 77.5970,
      'driverName': 'Anil Verma',
      'driverPhone': '+91 97890 12345',
      'status': 'E-Waste & Heavy Waste',
      'rating': '5.0 ⭐',
      'type': 'Special Waste Van',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        _offsetNotifier.value = (_offsetNotifier.value + 0.0003) % 0.0015;
      }
    });
  }

  Future<void> _getCurrentUserLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final pos = LatLng(position.latitude, position.longitude);
      if (mounted) {
        setState(() => _userLocation = pos);
        _mapController.move(pos, 15.5);
      }
    } catch (_) {
      _mapController.move(const LatLng(12.9716, 77.5946), 14.5);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  @override
  void dispose() {
    _animTimer?.cancel();
    _offsetNotifier.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _openExpandedMap(BuildContext parentContext) {
    showCenteredScaleDialog(
      context: parentContext,
      builder: (ctx) => _WardGarbageVehicleFullScreenMapDialog(
        vehicles: _vehicles,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final activeBookings = bookingProvider.activeBookings;
    final bool hasActiveOrder = activeBookings.isNotEmpty;
    final activeBooking = hasActiveOrder ? activeBookings.first : null;

    final double userLat = activeBooking?.latitude ?? 12.9716;
    final double userLng = activeBooking?.longitude ?? 77.5946;

    _updateDriverStream(hasActiveOrder ? activeBooking?.collectorId : null);

    if (hasActiveOrder && _driverStream != null) {
      return StreamBuilder<DocumentSnapshot>(
        stream: _driverStream,
        builder: (context, snapshot) {
          double truckLat = userLat - 0.005;
          double truckLng = userLng - 0.005;
          bool hasLiveCoords = false;

          if (snapshot.hasData && snapshot.data!.exists && snapshot.data!.data() != null) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            final double? liveLat = (data['lat'] ?? data['currentLat']) as double?;
            final double? liveLng = (data['lng'] ?? data['currentLng']) as double?;
            if (liveLat != null && liveLng != null) {
              truckLat = liveLat;
              truckLng = liveLng;
              hasLiveCoords = true;
            }
          }

          if (hasLiveCoords) {
            final LatLng userPos = LatLng(userLat, userLng);
            final LatLng truckPos = LatLng(truckLat, truckLng);
            return _buildMapContent(
              context: context,
              hasActiveOrder: hasActiveOrder,
              userLat: userLat,
              userLng: userLng,
              userPos: userPos,
              truckPos: truckPos,
              truckLat: truckLat,
              truckLng: truckLng,
              offset: 0.0,
              activeBooking: activeBooking,
            );
          }

          // Fallback to simulation if no coords are in Firestore yet
          return ValueListenableBuilder<double>(
            valueListenable: _offsetNotifier,
            builder: (context, offset, _) {
              final double simulatedLat = userLat - 0.005 + (offset * 2);
              final double simulatedLng = userLng - 0.005 + (offset * 2);
              final LatLng userPos = LatLng(userLat, userLng);
              final LatLng truckPos = LatLng(simulatedLat, simulatedLng);

              return _buildMapContent(
                context: context,
                hasActiveOrder: hasActiveOrder,
                userLat: userLat,
                userLng: userLng,
                userPos: userPos,
                truckPos: truckPos,
                truckLat: simulatedLat,
                truckLng: simulatedLng,
                offset: offset,
                activeBooking: activeBooking,
              );
            },
          );
        },
      );
    }

    // No active order, show mock vehicles with simulated offset
    return ValueListenableBuilder<double>(
      valueListenable: _offsetNotifier,
      builder: (context, offset, _) {
        final double simulatedLat = userLat - 0.005 + (offset * 2);
        final double simulatedLng = userLng - 0.005 + (offset * 2);
        final LatLng userPos = LatLng(userLat, userLng);
        final LatLng truckPos = LatLng(simulatedLat, simulatedLng);

        return _buildMapContent(
          context: context,
          hasActiveOrder: hasActiveOrder,
          userLat: userLat,
          userLng: userLng,
          userPos: userPos,
          truckPos: truckPos,
          truckLat: simulatedLat,
          truckLng: simulatedLng,
          offset: offset,
          activeBooking: activeBooking,
        );
      },
    );
  }

  Widget _buildMapContent({
    required BuildContext context,
    required bool hasActiveOrder,
    required double userLat,
    required double userLng,
    required LatLng userPos,
    required LatLng truckPos,
    required double truckLat,
    required double truckLng,
    required double offset,
    required BookingModel? activeBooking,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasActiveOrder
                        ? 'Assigned Truck Live Tracking'
                        : 'Ward #4 Vehicles',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    hasActiveOrder
                        ? 'Real-time collection route'
                        : 'Live location of active garbage collection units',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                        radius: 3.5, backgroundColor: AppColors.success),
                    SizedBox(width: 6),
                    Text(
                      'LIVE TRACKING',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  IgnorePointer(
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: hasActiveOrder
                            ? LatLng(
                                (userLat + truckLat) / 2,
                                (userLng + truckLng) / 2,
                              )
                            : const LatLng(12.9716, 77.5946),
                        initialZoom: hasActiveOrder ? 15.0 : 14.5,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          tileProvider: CancellableNetworkTileProvider(),
                          userAgentPackageName: 'com.example.takemytrash',
                        ),
                        if (hasActiveOrder)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _getRoadWaypoints(truckPos, userPos),
                                strokeWidth: 4.5,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            if (hasActiveOrder) ...[
                              // Truck Marker
                              Marker(
                                point: truckPos,
                                width: 54,
                                height: 54,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.5),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.local_shipping_rounded,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                ),
                              ),
                              // User Pickup Marker
                              Marker(
                                point: userPos,
                                width: 48,
                                height: 48,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.success
                                            .withValues(alpha: 0.5),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.home_filled,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ),
                            ] else ...[
                              ..._vehicles.map((v) {
                                final lat =
                                    (v['baseLat'] as double) + offset;
                                final lng =
                                    (v['baseLng'] as double) + offset;
                                return Marker(
                                  point: LatLng(lat, lng),
                                  width: 50,
                                  height: 50,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.4),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                      border: Border.all(
                                          color: AppColors.primary,
                                          width: 2),
                                    ),
                                    child: const Center(
                                        child: Icon(
                                            Icons.local_shipping_rounded,
                                            color: AppColors.primary,
                                            size: 24)),
                                  ),
                                );
                              }),
                              if (_userLocation != null)
                                Marker(
                                  point: _userLocation!,
                                  width: 44,
                                  height: 44,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade600,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.blue
                                              .withValues(alpha: 0.5),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                        Icons.person_pin_circle,
                                        color: Colors.white,
                                        size: 24),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Map Floating Controls
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final zoom = _mapController.camera.zoom;
                            _mapController.move(
                                _mapController.camera.center, zoom + 1);
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.add,
                                size: 18, color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () {
                            final zoom = _mapController.camera.zoom;
                            _mapController.move(
                                _mapController.camera.center, zoom - 1);
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.remove,
                                size: 18, color: AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _isLocating
                              ? null
                              : _getCurrentUserLocation,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.4),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: _isLocating
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : const Icon(Icons.my_location,
                                      size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _openExpandedMap(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary
                                    .withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.fullscreen_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Enlarge',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ETA Progress Bar (Displayed right below map preview ONLY when active order exists)
          if (hasActiveOrder) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 12,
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
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primary.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                                Icons.local_shipping_rounded,
                                color: AppColors.primary,
                                size: 20),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Truck #${activeBooking?.collectorVehicleNumber ?? 'KA-01-EA-4821'}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Driver: ${activeBooking?.collectorName ?? 'Ramesh K.'} • ${activeBooking?.status.label}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.success
                                  .withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          'ETA: ${activeBooking?.driverEta ?? '12 Mins'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Animated Progress Bar
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: 0.65,
                            minHeight: 8,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.15),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        '65%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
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
    );
  }
}

class _WardGarbageVehicleFullScreenMapDialog extends StatefulWidget {
  final List<Map<String, dynamic>> vehicles;

  const _WardGarbageVehicleFullScreenMapDialog({
    required this.vehicles,
  });

  @override
  State<_WardGarbageVehicleFullScreenMapDialog> createState() =>
      _WardGarbageVehicleFullScreenMapDialogState();
}

class _WardGarbageVehicleFullScreenMapDialogState
    extends State<_WardGarbageVehicleFullScreenMapDialog> {
  Timer? _fullAnimTimer;
  final ValueNotifier<double> _fullOffsetNotifier = ValueNotifier<double>(0.0);
  final _fullMapController = MapController();
  Map<String, dynamic>? _selectedVehicle;
  LatLng? _userLocation;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _fullAnimTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        _fullOffsetNotifier.value = (_fullOffsetNotifier.value + 0.0003) % 0.0015;
      }
    });
  }

  Future<void> _getCurrentUserLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final pos = LatLng(position.latitude, position.longitude);
      if (mounted) {
        setState(() => _userLocation = pos);
        _fullMapController.move(pos, 16.0);
      }
    } catch (_) {
      _fullMapController.move(const LatLng(12.9716, 77.5946), 15.2);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showVehicleDetails(Map<String, dynamic> v) {
    setState(() => _selectedVehicle = v);
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.local_shipping, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v['name'] ?? 'Ward Garbage Truck',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text('Reg: ${v['number'] ?? 'KA-01-EA-4921'} • Ward #4',
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('ACTIVE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text('Driver', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        const SizedBox(height: 4),
                        Text(v['driver'] ?? 'Ramesh K.', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ],
                    ),
                    Container(width: 1, height: 30, color: AppColors.border),
                    Column(
                      children: [
                        const Text('Rating', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        const SizedBox(height: 4),
                        Text('${v['rating'] ?? '4.9'} ★', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ],
                    ),
                    Container(width: 1, height: 30, color: AppColors.border),
                    Column(
                      children: [
                        const Text('Capacity', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        const SizedBox(height: 4),
                        Text(v['capacity'] ?? '65%', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.success)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.call, size: 18),
                label: Text('Call Driver (${v['phone'] ?? '+91 98765 43210'})'),
                onPressed: () => launchUrl(Uri.parse('tel:${v['phone'] ?? '+919876543210'}')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fullAnimTimer?.cancel();
    _fullOffsetNotifier.dispose();
    _fullMapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();
    final activeBookings = bookingProvider.activeBookings;
    final bool hasActiveOrder = activeBookings.isNotEmpty;
    final activeBooking = hasActiveOrder ? activeBookings.first : null;

    final double userLat = activeBooking?.latitude ?? 12.9716;
    final double userLng = activeBooking?.longitude ?? 77.5946;

    return ValueListenableBuilder<double>(
      valueListenable: _fullOffsetNotifier,
      builder: (context, fullOffset, _) {
        final double truckLat = userLat - 0.005 + (fullOffset * 2);
        final double truckLng = userLng - 0.005 + (fullOffset * 2);
        final LatLng userPos = LatLng(userLat, userLng);
        final LatLng truckPos = LatLng(truckLat, truckLng);

        return Dialog.fullscreen(
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Stack(
              children: [
                FlutterMap(
                  mapController: _fullMapController,
                  options: MapOptions(
                    initialCenter: hasActiveOrder
                        ? LatLng(
                            (userLat + truckLat) / 2,
                            (userLng + truckLng) / 2,
                          )
                        : const LatLng(12.9716, 77.5946),
                    initialZoom: hasActiveOrder ? 15.2 : 15.2,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    IgnorePointer(
                      child: TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        tileProvider: CancellableNetworkTileProvider(),
                        userAgentPackageName: 'com.example.takemytrash',
                      ),
                    ),
                    if (hasActiveOrder)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _getRoadWaypoints(truckPos, userPos),
                            strokeWidth: 5.0,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (hasActiveOrder) ...[
                          // Truck Marker
                          Marker(
                            point: truckPos,
                            width: 56,
                            height: 56,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.5),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.local_shipping_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          // User Pickup Marker
                          Marker(
                            point: userPos,
                            width: 50,
                            height: 50,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.success
                                        .withValues(alpha: 0.5),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.home_filled,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          ...widget.vehicles.map((v) {
                            final lat =
                                (v['baseLat'] as double) + fullOffset;
                            final lng =
                                (v['baseLng'] as double) + fullOffset;
                            return Marker(
                              point: LatLng(lat, lng),
                              width: 54,
                              height: 54,
                              child: GestureDetector(
                                onTap: () => _showVehicleDetails(v),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.4),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                    border: Border.all(
                                        color: AppColors.primary, width: 2.5),
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.local_shipping_rounded,
                                        color: AppColors.primary, size: 26),
                                  ),
                                ),
                              ),
                            );
                          }),
                          if (_userLocation != null)
                            Marker(
                              point: _userLocation!,
                              width: 48,
                              height: 48,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade600,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.blue.withValues(alpha: 0.5),
                                      blurRadius: 12,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.person_pin_circle,
                                    color: Colors.white, size: 26),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),

                // Map Navigation Controls (Zoom In, Zoom Out, Live GPS Target Location)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 90,
                  right: 16,
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () {
                          final zoom = _fullMapController.camera.zoom;
                          _fullMapController.move(
                              _fullMapController.camera.center, zoom + 1);
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.add,
                              color: AppColors.textPrimary, size: 22),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          final zoom = _fullMapController.camera.zoom;
                          _fullMapController.move(
                              _fullMapController.camera.center, zoom - 1);
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.remove,
                              color: AppColors.textPrimary, size: 22),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _isLocating ? null : _getCurrentUserLocation,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppColors.primary.withValues(alpha: 0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: _isLocating
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.my_location,
                                    size: 20, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Header Top Bar Overlay
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                            context.go('/dashboard');
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.home_rounded,
                                    color: Colors.white, size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Go to Home',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                hasActiveOrder
                                    ? 'Assigned Truck Live Tracking'
                                    : 'Ward #4 Live Tracking',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                hasActiveOrder
                                    ? 'Truck #${activeBooking?.collectorVehicleNumber ?? 'KA-01-EA-4821'}'
                                    : 'Full Screen Map View',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.success.withOpacity(0.3)),
                          ),
                          child: const Row(
                            children: [
                              CircleAvatar(
                                  radius: 3.5,
                                  backgroundColor: AppColors.success),
                              SizedBox(width: 6),
                              Text(
                                'LIVE TRACKING',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Info Floating Card
                Positioned(
                  bottom: MediaQuery.of(context).padding.bottom + 20,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: AppColors.border),
                    ),
                    child: hasActiveOrder
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.local_shipping_rounded,
                                        color: AppColors.primary, size: 24),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Truck #${activeBooking?.collectorVehicleNumber ?? 'KA-01-EA-4821'}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Driver: ${activeBooking?.collectorName ?? 'Ramesh K.'} • ${activeBooking?.status.label}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'ETA: ${activeBooking?.driverEta ?? '12 Mins'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: 0.65,
                                        minHeight: 8,
                                        backgroundColor:
                                            AppColors.primary.withValues(alpha: 0.15),
                                        valueColor: const AlwaysStoppedAnimation<Color>(
                                            AppColors.primary),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Text(
                                    '65%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.location_on,
                                    color: AppColors.primary, size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${widget.vehicles.length} Vehicles Active in Ward #4',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      'Real-time location of active ward garbage trucks',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

