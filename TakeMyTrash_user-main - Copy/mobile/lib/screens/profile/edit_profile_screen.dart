import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late String _initialPhone;
  late String _initialEmail;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _initialPhone = user?.phone ?? '';
    _initialEmail = user?.email ?? '';
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _emailCtrl = TextEditingController(text: _initialEmail);
    _phoneCtrl = TextEditingController(text: _initialPhone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<String?> _showOtpChannelSelection(
    BuildContext context,
    String phone,
    String email,
  ) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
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
              onTap: () => Navigator.pop(ctx, 'SMS'),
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
              onTap: () => Navigator.pop(ctx, 'EMAIL'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }

  Future<bool> _showOtpVerificationDialog(
    BuildContext context,
    String destination,
    String channel,
  ) async {
    final otpCtrl = TextEditingController(text: '123456');
    bool isVerifying = false;

    final result = await showDialog<bool>(
      context: context,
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
              onPressed: () => Navigator.pop(dialogCtx, false),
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
                      Navigator.pop(dialogCtx, valid);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Clean Form Fields (No Profile Image)
            AppTextField(
              label: 'Full Name',
              hint: 'Your full name',
              controller: _nameCtrl,
              prefixIcon: Icons.person_outline,
            ),
            AppTextField(
              label: 'Email Address',
              hint: 'you@example.com',
              controller: _emailCtrl,
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
            ),
            AppTextField(
              label: 'Phone Number',
              hint: '10-digit mobile number',
              controller: _phoneCtrl,
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 32),

            AppButton(
              label: 'Save Changes',
              onPressed: () async {
                final newPhone = _phoneCtrl.text.trim();
                final newEmail = _emailCtrl.text.trim();
                final phoneChanged = newPhone != _initialPhone;
                final emailChanged = newEmail != _initialEmail;
                final auth = context.read<AuthProvider>();

                if (phoneChanged || emailChanged) {
                  final channel = await _showOtpChannelSelection(
                    context,
                    phoneChanged ? newPhone : _initialPhone,
                    emailChanged ? newEmail : _initialEmail,
                  );

                  if (channel == null) return;
                  if (!mounted) return;

                  final targetDestination =
                      channel == 'SMS' ? newPhone : newEmail;
                  auth.sendOtp(targetDestination, channel);

                  final verified = await _showOtpVerificationDialog(
                    context,
                    targetDestination,
                    channel,
                  );

                  if (!mounted) return;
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

                await auth.updateProfile(
                  name: _nameCtrl.text.trim(),
                  phone: newPhone,
                  email: newEmail,
                );

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: AppColors.success,
                      content: Text('Profile updated successfully!'),
                    ),
                  );
                  context.pop();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
