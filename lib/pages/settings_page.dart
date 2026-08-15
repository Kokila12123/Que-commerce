import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/profile_service.dart';
import 'auth_settings_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _driverName = 'Suresh Gowda';
  String _driverPhone = '+91 98765 12345';
  String _driverEmail = 'driver.suresh@bbmp.gov.in';
  String _vehicleReg = 'KA-04-MB-5566';
  final String _assignedArea = 'Indiranagar';

  // Password change controllers
  bool _showChangePasswordForm = false;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _driverName = user.displayName ?? _driverName;
      _driverEmail = user.email ?? _driverEmail;
    }
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }



  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(text: _driverName);
    final phoneCtrl = TextEditingController(text: _driverPhone);
    final vehicleCtrl = TextEditingController(text: _vehicleReg);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Driver Profile', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: ProfileService.instance,
                builder: (context, _) {
                  final bytes = ProfileService.instance.driverPhotoBytes;
                  return CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.15),
                    backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                    child: bytes == null
                        ? const Icon(Icons.person, size: 36, color: Color(0xFF1E3A8A))
                        : null,
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
              const SizedBox(height: 10),
              TextField(controller: vehicleCtrl, decoration: const InputDecoration(labelText: 'Vehicle Number')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _driverName = nameCtrl.text.trim();
                _driverPhone = phoneCtrl.text.trim();
                _vehicleReg = vehicleCtrl.text.trim();
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profile details updated!')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _clearPasswordFields() {
    setState(() {
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    });
  }

  void _handleChangePassword() {
    final current = _currentPasswordController.text.trim();
    final newPass = _newPasswordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill in all password fields'),
          backgroundColor: const Color(0xFF1E3A8A),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'Clear',
            textColor: Colors.white,
            onPressed: _clearPasswordFields,
          ),
        ),
      );
      return;
    }

    if (newPass != confirm) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('New password and confirm password do not match'),
          backgroundColor: const Color(0xFF1E3A8A),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'Clear',
            textColor: Colors.white,
            onPressed: _clearPasswordFields,
          ),
        ),
      );
      return;
    }

    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Password must be at least 6 characters long'),
          backgroundColor: const Color(0xFF1E3A8A),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'Clear',
            textColor: Colors.white,
            onPressed: _clearPasswordFields,
          ),
        ),
      );
      return;
    }

    _clearPasswordFields();

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 10),
            Text('Password changed successfully!'),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('Driver Profile & Settings', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Back',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Driver Details Section
            Text(
              'Driver Details',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      AnimatedBuilder(
                        animation: ProfileService.instance,
                        builder: (context, _) {
                          final bytes = ProfileService.instance.driverPhotoBytes;
                          return CircleAvatar(
                            radius: 34,
                            backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.15),
                            backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                            child: bytes == null
                                ? const Icon(Icons.person, size: 34, color: Color(0xFF1E3A8A))
                                : null,
                          );
                        },
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _driverName,
                              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(_driverEmail, style: TextStyle(color: const Color(0xFF1E3A8A).withValues(alpha: 0.7), fontSize: 13)),
                            Text('Phone: $_driverPhone', style: TextStyle(color: const Color(0xFF1E3A8A).withValues(alpha: 0.7), fontSize: 13)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(_vehicleReg, style: const TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(_assignedArea, style: const TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Color(0xFF1E3A8A)),
                        onPressed: _showEditProfileDialog,
                        tooltip: 'Edit Profile',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 2. Change Password Option Button (Collectors)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  ListTile(
                    onTap: () {
                      setState(() {
                        _showChangePasswordForm = !_showChangePasswordForm;
                      });
                    },
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF1E3A8A)),
                    ),
                    title: Text(
                      'Change Password',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: const Text('Click option button to expand & update security details', style: TextStyle(fontSize: 12)),
                    trailing: Icon(
                      _showChangePasswordForm ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: const Color(0xFF1E3A8A),
                    ),
                  ),
                  if (_showChangePasswordForm) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        children: [
                          TextField(
                            controller: _currentPasswordController,
                            obscureText: _obscureCurrent,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Current Password',
                              prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF1E3A8A)),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_currentPasswordController.text.isNotEmpty)
                                    IconButton(
                                      icon: const Icon(Icons.backspace_outlined, color: Color(0xFF1E3A8A), size: 20),
                                      tooltip: 'Backspace / Clear password',
                                      onPressed: () {
                                        setState(() {
                                          _currentPasswordController.clear();
                                        });
                                      },
                                    ),
                                  IconButton(
                                    icon: Icon(_obscureCurrent ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF1E3A8A)),
                                    onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AuthResetPasswordPage(initialEmail: _driverEmail),
                                  ),
                                );
                              },
                              child: Text(
                                'Forgot Password?',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: const Color(0xFF1E3A8A),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _newPasswordController,
                            obscureText: _obscureNew,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'New Password',
                              prefixIcon: const Icon(Icons.lock_reset_outlined, color: Color(0xFF1E3A8A)),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_newPasswordController.text.isNotEmpty)
                                    IconButton(
                                      icon: const Icon(Icons.backspace_outlined, color: Color(0xFF1E3A8A), size: 20),
                                      tooltip: 'Backspace / Clear password',
                                      onPressed: () {
                                        setState(() {
                                          _newPasswordController.clear();
                                        });
                                      },
                                    ),
                                  IconButton(
                                    icon: Icon(_obscureNew ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF1E3A8A)),
                                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Confirm New Password',
                              prefixIcon: const Icon(Icons.check_circle_outline, color: Color(0xFF1E3A8A)),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_confirmPasswordController.text.isNotEmpty)
                                    IconButton(
                                      icon: const Icon(Icons.backspace_outlined, color: Color(0xFF1E3A8A), size: 20),
                                      tooltip: 'Backspace / Clear password',
                                      onPressed: () {
                                        setState(() {
                                          _confirmPasswordController.clear();
                                        });
                                      },
                                    ),
                                  IconButton(
                                    icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF1E3A8A)),
                                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _handleChangePassword,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Update Password'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E3A8A),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                label: Text(
                  'Log Out Account',
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 3,
                  shadowColor: const Color(0xFF1E3A8A).withValues(alpha: 0.35),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
