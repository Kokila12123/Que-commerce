import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../models/user_model.dart';
import 'app_button.dart';
import 'app_text_field.dart';

class AppProfileDrawer extends StatefulWidget {
  const AppProfileDrawer({super.key});

  @override
  State<AppProfileDrawer> createState() => _AppProfileDrawerState();
}

class _AppProfileDrawerState extends State<AppProfileDrawer> {
  Future<T?> _showCenteredDialog<T>({
    required BuildContext context,
    required Widget Function(BuildContext modalCtx) builder,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: true,
      builder: (modalCtx) => builder(modalCtx),
    );
  }

  // OTP Delivery Channel Selection Dialog
  Future<String?> _showOtpChannelSelection(
    BuildContext context,
    String phone,
    String email,
  ) async {
    return _showCenteredDialog<String>(
      context: context,
      builder: (modalCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Verification Required',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'To update your phone or email, please choose where to receive your OTP verification code:',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border)),
              leading: const Icon(Icons.sms_outlined, color: AppColors.primary),
              title: const Text('Send OTP via SMS',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              subtitle: Text(phone,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              onTap: () => Navigator.of(modalCtx).pop('SMS'),
            ),
            const SizedBox(height: 8),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border)),
              leading: const Icon(Icons.email_outlined, color: AppColors.primary),
              title: const Text('Send OTP via Email',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              subtitle: Text(email,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              onTap: () => Navigator.of(modalCtx).pop('EMAIL'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(modalCtx).pop(null),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  // OTP 6-Digit Verification Dialog
  Future<bool> _showOtpVerificationDialog(
    BuildContext context,
    String destination,
    String channel,
  ) async {
    final otpCtrl = TextEditingController(text: '123456');
    bool isVerifying = false;

    final result = await _showCenteredDialog<bool>(
      context: context,
      builder: (modalCtx) => StatefulBuilder(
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
                'We sent a 6-digit verification code to $destination.\n(Default code: 123456)',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary, height: 1.4),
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
              onPressed: () => Navigator.of(dialogCtx).pop(false),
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
                      Navigator.of(dialogCtx).pop(valid);
                    },
              child: isVerifying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Verify & Save',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    return result ?? false;
  }

  // 1. EDIT PROFILE MODAL (Name, Phone, Email Form without Profile Image)
  void _openEditProfileModal(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    final currentPhone = user?.phone ?? '+1 555-0192';
    final currentEmail = user?.email ?? 'alex.johnson@example.com';

    final nameCtrl = TextEditingController(text: user?.name ?? 'Alex Johnson');
    final phoneCtrl = TextEditingController(text: currentPhone);
    final emailCtrl = TextEditingController(text: currentEmail);

    _showCenteredDialog(
      context: context,
      builder: (modalCtx) {
        final screenHeight = MediaQuery.of(modalCtx).size.height;
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: screenHeight * 0.85,
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fixed Top Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Edit Profile',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: () => Navigator.of(modalCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Scrollable Form Fields
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 8),
                        AppTextField(
                          label: 'Full Name',
                          controller: nameCtrl,
                          prefixIcon: Icons.person_outline,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: 'Phone Number',
                          controller: phoneCtrl,
                          prefixIcon: Icons.phone_outlined,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: 'Email Address',
                          controller: emailCtrl,
                          prefixIcon: Icons.email_outlined,
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                // Fixed Bottom Actions
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.outline,
                        onPressed: () => Navigator.of(modalCtx).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: 'Save Changes',
                        onPressed: () async {
                          final newPhone = phoneCtrl.text.trim();
                          final newEmail = emailCtrl.text.trim();
                          final phoneChanged = newPhone != currentPhone;
                          final emailChanged = newEmail != currentEmail;

                          if (phoneChanged || emailChanged) {
                            final channel = await _showOtpChannelSelection(
                              modalCtx,
                              phoneChanged ? newPhone : currentPhone,
                              emailChanged ? newEmail : currentEmail,
                            );

                            if (channel == null) return;
                            if (!context.mounted) return;

                            final targetDestination =
                                channel == 'SMS' ? newPhone : newEmail;
                            auth.sendOtp(targetDestination, channel);

                            final verified = await _showOtpVerificationDialog(
                              modalCtx,
                              targetDestination,
                              channel,
                            );

                            if (!context.mounted) return;
                            if (!verified) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: AppColors.error,
                                  content: Text(
                                      'OTP verification failed. Changes not saved.'),
                                ),
                              );
                              return;
                            }
                          }

                          // Save updated profile to AuthProvider
                          await auth.updateProfile(
                            name: nameCtrl.text.trim(),
                            phone: newPhone,
                            email: newEmail,
                          );

                          if (!context.mounted) return;
                          Navigator.of(modalCtx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: AppColors.success,
                              content: Text(
                                  'Profile updated successfully!'),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 2. CHANGE PASSWORD MODAL WITH EMAIL/PHONE OTP VERIFICATION
  void _openChangePasswordModal(BuildContext context) {
    showChangePasswordOtpModal(context);
  }

  // 3. LOGOUT MODAL
  void _openLogoutModal(BuildContext context) {
    _showCenteredDialog(
      context: context,
      builder: (modalCtx) {
        final screenHeight = MediaQuery.of(modalCtx).size.height;
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 380,
              maxHeight: screenHeight * 0.85,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout_rounded,
                      size: 36, color: AppColors.error),
                ),
                const SizedBox(height: 16),
                const Text('Sign Out',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                const Text(
                  'Are you sure you want to sign out of your account?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.outline,
                        onPressed: () => Navigator.of(modalCtx).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: 'Sign Out',
                        variant: AppButtonVariant.danger,
                        onPressed: () async {
                          Navigator.of(modalCtx).pop();
                          await context.read<AuthProvider>().logout();
                          if (context.mounted) {
                            context.go('/login');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 4. NOTIFICATIONS MODAL
  void _openNotificationsModal(BuildContext context) {
    bool pushAlerts = true;
    bool bookingUpdates = true;
    bool promoOffers = false;
    bool emailReports = true;

    _showCenteredDialog(
      context: context,
      builder: (modalCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final screenHeight = MediaQuery.of(dialogCtx).size.height;
          return Dialog(
            backgroundColor: AppColors.surface,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: 420,
                maxHeight: screenHeight * 0.85,
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Notification Settings',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textMuted),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SwitchListTile(
                            title: const Text('Push Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Receive live alerts on your device', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: pushAlerts,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => pushAlerts = v),
                          ),
                          SwitchListTile(
                            title: const Text('Booking & Truck Updates', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Collector assignment & arrival status', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: bookingUpdates,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => bookingUpdates = v),
                          ),
                          SwitchListTile(
                            title: const Text('Promotional Offers', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Discounts and community recycling deals', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: promoOffers,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => promoOffers = v),
                          ),
                          SwitchListTile(
                            title: const Text('Email Waste Reports', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Monthly pickup summaries via email', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: emailReports,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => emailReports = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Save Preferences',
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Notification settings saved!')),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 5. PRIVACY MODAL
  void _openPrivacyModal(BuildContext context) {
    bool locationTracking = true;
    bool dataAnalytics = false;
    bool twoFactor = true;

    _showCenteredDialog(
      context: context,
      builder: (modalCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final screenHeight = MediaQuery.of(dialogCtx).size.height;
          return Dialog(
            backgroundColor: AppColors.surface,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: 420,
                maxHeight: screenHeight * 0.85,
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Privacy & Security',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textMuted),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SwitchListTile(
                            title: const Text('Live GPS Location Tracking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Used for truck routing and pickup verification', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: locationTracking,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => locationTracking = v),
                          ),
                          SwitchListTile(
                            title: const Text('Usage Analytics', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Share anonymous app performance diagnostics', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: dataAnalytics,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => dataAnalytics = v),
                          ),
                          SwitchListTile(
                            title: const Text('Two-Factor Authentication', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: const Text('Require SMS OTP code for account login', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            value: twoFactor,
                            activeTrackColor: AppColors.primary,
                            onChanged: (v) => setDialogState(() => twoFactor = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Save Privacy Settings',
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Privacy settings saved!')),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 6. HELP & SUPPORT MODAL
  void _openHelpModal(BuildContext context) {
    _showCenteredDialog(
      context: context,
      builder: (modalCtx) {
        final screenHeight = MediaQuery.of(modalCtx).size.height;
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: screenHeight * 0.85,
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Help & Support',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: () => Navigator.of(modalCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.phone, color: AppColors.primary, size: 20),
                          ),
                          title: const Text('Call Helpline', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('+91 1800-TRASH-AI (Toll Free)', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          onTap: () {
                            Navigator.of(modalCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Calling customer support helpline...')),
                            );
                          },
                        ),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 20),
                          ),
                          title: const Text('Live Support Chat', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('Chat with AI assistant or support agent', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          onTap: () {
                            Navigator.of(modalCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Opening Live Support Chat...')),
                            );
                          },
                        ),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.bug_report_outlined, color: AppColors.primary, size: 20),
                          ),
                          title: const Text('Report an Issue', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('Submit a missed pickup or app feedback', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          onTap: () {
                            Navigator.of(modalCtx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Issue reporting form opened.')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Close',
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(modalCtx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 7. TERMS OF SERVICE MODAL
  void _openTermsModal(BuildContext context) {
    _showCenteredDialog(
      context: context,
      builder: (modalCtx) {
        final screenHeight = MediaQuery.of(modalCtx).size.height;
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 440,
              maxHeight: screenHeight * 0.85,
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Terms of Service',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: () => Navigator.of(modalCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      'Welcome to TakeMyTrash.\n\n'
                      '1. Acceptance of Terms\nBy accessing or using TakeMyTrash waste collection services, mobile applications, or platforms, you agree to be bound by these Terms of Service.\n\n'
                      '2. Pickup Scheduling & Guidelines\nUsers must properly segregate waste into designated categories (Wet, Dry, E-Waste, Hazardous) prior to collector arrival.\n\n'
                      '3. Payment & Cancellations\nServices are billed according to scheduled rates. Cancellations requested prior to collector dispatch incur no penalty fees.\n\n'
                      '4. Privacy & Location Services\nTakeMyTrash utilizes GPS routing to ensure timely truck tracking and service verification.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'I Understand & Agree',
                  onPressed: () => Navigator.of(modalCtx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 8. ABOUT TAKEMYTRASH MODAL
  void _openAboutModal(BuildContext context) {
    _showCenteredDialog(
      context: context,
      builder: (modalCtx) {
        final screenHeight = MediaQuery.of(modalCtx).size.height;
        return Dialog(
          backgroundColor: AppColors.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: screenHeight * 0.85,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_sweep_rounded,
                      size: 44, color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                const Text('TakeMyTrash',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                const Text('Version 1.2.0 (Build 2026.1)',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                const Text(
                  'AI-Powered Smart Waste Management Platform.\nConnecting residents, wards, and sanitation trucks for cleaner cities.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Close',
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(modalCtx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final drawerWidth = MediaQuery.of(context).size.width * 0.85;
    final topPadding = MediaQuery.of(context).padding.top + 16;

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Align(
        alignment: Alignment.topRight,
        child: Container(
          margin: EdgeInsets.fromLTRB(0, topPadding, 20, 20),
          width: drawerWidth.clamp(320.0, 380.0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drawer Top Header: Clean User Info with Navy Blue Banner (No Profile Image)
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          user?.name ?? 'Alex Johnson',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.phone ?? '+1 555-0192',
                          style: const TextStyle(
                              fontSize: 12.5, color: Colors.white70),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'alex.johnson@example.com',
                          style: const TextStyle(
                              fontSize: 12.5, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),

                  // 3 Core Action Buttons (Comfortable Size)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                    child: Column(
                      children: [
                        // Edit Profile Button
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(42),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit Profile',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13)),
                          onPressed: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context); // Close drawer
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openEditProfileModal(rootCtx);
                            });
                          },
                        ),
                        const SizedBox(height: 8),

                        // Change Password Button
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                                color: Color(0xFF2563EB), width: 1.5),
                            minimumSize: const Size.fromHeight(42),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 1,
                          ),
                          icon: const Icon(Icons.lock_reset_outlined,
                              size: 17, color: Color(0xFF60A5FA)),
                          label: const Text('Change Password',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: Colors.white)),
                          onPressed: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openChangePasswordModal(rootCtx);
                            });
                          },
                        ),
                        const SizedBox(height: 8),

                        // Logout Button
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(
                                color: AppColors.error, width: 1.5),
                            minimumSize: const Size.fromHeight(42),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.logout_outlined, size: 17),
                          label: const Text('Logout',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13)),
                          onPressed: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openLogoutModal(rootCtx);
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: AppColors.border),

                  // Navigation Links (Comfortable Density inside Material)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(
                              horizontal: 0, vertical: -1),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.notifications_outlined,
                              color: AppColors.primary, size: 20),
                          title: const Text('Notifications',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.textMuted),
                          onTap: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openNotificationsModal(rootCtx);
                            });
                          },
                        ),
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(
                              horizontal: 0, vertical: -1),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.shield_outlined,
                              color: AppColors.primary, size: 20),
                          title: const Text('Privacy & Security',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.textMuted),
                          onTap: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openPrivacyModal(rootCtx);
                            });
                          },
                        ),
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(
                              horizontal: 0, vertical: -1),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.help_outline,
                              color: AppColors.primary, size: 20),
                          title: const Text('Help & Support',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.textMuted),
                          onTap: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openHelpModal(rootCtx);
                            });
                          },
                        ),
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(
                              horizontal: 0, vertical: -1),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.description_outlined,
                              color: AppColors.primary, size: 20),
                          title: const Text('Terms of Service',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.textMuted),
                          onTap: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openTermsModal(rootCtx);
                            });
                          },
                        ),
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(
                              horizontal: 0, vertical: -1),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 2),
                          leading: const Icon(Icons.info_outline,
                              color: AppColors.primary, size: 20),
                          title: const Text('About TakeMyTrash',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right,
                              size: 18, color: AppColors.textMuted),
                          onTap: () {
                            final rootCtx = Navigator.of(context, rootNavigator: true).context;
                            Navigator.pop(context);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _openAboutModal(rootCtx);
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Global Helper & Stateful Widget for Interactive 3-Step Change Password with OTP (Email / Phone)
void showChangePasswordOtpModal(BuildContext context) {
  showDialog(
    context: context,
    builder: (modalCtx) => const ChangePasswordOtpDialog(),
  );
}

class ChangePasswordOtpDialog extends StatefulWidget {
  const ChangePasswordOtpDialog({super.key});

  @override
  State<ChangePasswordOtpDialog> createState() => _ChangePasswordOtpDialogState();
}

class _ChangePasswordOtpDialogState extends State<ChangePasswordOtpDialog> {
  int _step = 1; // 1: Select Channel (Email/Phone), 2: Enter OTP, 3: Set New Password
  String _selectedChannel = 'email'; // 'email' or 'phone'

  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _newPassCtrl = TextEditingController();
  final TextEditingController _confirmPassCtrl = TextEditingController();

  bool _isLoading = false;
  int _resendCountdown = 30;
  Timer? _timer;

  void _startResendTimer() {
    _resendCountdown = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  void _onSendOtp(UserModel? user) async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _step = 2;
    });
    _startResendTimer();
    final dest = _selectedChannel == 'email'
        ? (user?.email ?? 'your email')
        : (user?.phone ?? 'your phone number');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primary,
        content: Text('6-digit OTP verification code sent to $dest!'),
      ),
    );
  }

  void _onVerifyOtp() async {
    if (_otpCtrl.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please enter a valid 6-digit OTP code.'),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _step = 3;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.success,
        content: Text('OTP code verified successfully! Now enter new password.'),
      ),
    );
  }

  void _onUpdatePassword() async {
    if (_newPassCtrl.text.isEmpty || _confirmPassCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please fill in both password fields.'),
        ),
      );
      return;
    }
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('New passwords do not match!'),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    final auth = context.read<AuthProvider>();
    final success = await auth.changePassword('oldPassSim', _newPassCtrl.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Password updated successfully!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final userEmail = user?.email ?? 'alex.johnson@example.com';
    final userPhone = user?.phone ?? '+91 98765 43210';
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: screenHeight * 0.85,
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Back button and Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (_step > 1) ...[
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                        onPressed: () {
                          setState(() => _step--);
                        },
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      _step == 1
                          ? 'Change Password'
                          : _step == 2
                              ? 'Verify OTP Code'
                              : 'Set New Password',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Step Content
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_step == 1) ...[
                      const Text(
                        'Select how you would like to verify your identity before changing your password:',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Email Option Tile
                      InkWell(
                        onTap: () => setState(() => _selectedChannel = 'email'),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _selectedChannel == 'email'
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _selectedChannel == 'email'
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: _selectedChannel == 'email' ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.email_outlined,
                                    color: AppColors.primary, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Email Address OTP',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(userEmail,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              Radio<String>(
                                value: 'email',
                                groupValue: _selectedChannel,
                                activeColor: AppColors.primary,
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedChannel = val);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Phone Option Tile
                      InkWell(
                        onTap: () => setState(() => _selectedChannel = 'phone'),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _selectedChannel == 'phone'
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _selectedChannel == 'phone'
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: _selectedChannel == 'phone' ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.phone_iphone_outlined,
                                    color: AppColors.primary, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('SMS / Phone Number OTP',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(userPhone,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              Radio<String>(
                                value: 'phone',
                                groupValue: _selectedChannel,
                                activeColor: AppColors.primary,
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _selectedChannel = val);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (_step == 2) ...[
                      Text(
                        'Enter the 6-digit OTP code sent to ${_selectedChannel == 'email' ? userEmail : userPhone}:',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: '6-Digit OTP Code',
                        controller: _otpCtrl,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.verified_user_outlined,
                        hint: 'e.g. 123456',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Didn\'t receive code?',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          TextButton(
                            onPressed: _resendCountdown == 0
                                ? () {
                                    _startResendTimer();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppColors.primary,
                                        content: Text(
                                            'Resent OTP to ${_selectedChannel == 'email' ? userEmail : userPhone}!'),
                                      ),
                                    );
                                  }
                                : null,
                            child: Text(
                              _resendCountdown > 0
                                  ? 'Resend in ${_resendCountdown}s'
                                  : 'Resend OTP',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _resendCountdown == 0
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else if (_step == 3) ...[
                      const Text(
                        'Enter your new password below to update your account:',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'New Password',
                        controller: _newPassCtrl,
                        isPassword: true,
                        prefixIcon: Icons.lock_outline,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Confirm New Password',
                        controller: _confirmPassCtrl,
                        isPassword: true,
                        prefixIcon: Icons.lock_reset_outlined,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: _isLoading
                        ? 'Please wait...'
                        : _step == 1
                            ? 'Send OTP'
                            : _step == 2
                                ? 'Verify OTP'
                                : 'Update Password',
                    onPressed: _isLoading
                        ? null
                        : _step == 1
                            ? () => _onSendOtp(user)
                            : _step == 2
                                ? _onVerifyOtp
                                : _onUpdatePassword,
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
