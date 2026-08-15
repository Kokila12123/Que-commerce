import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_profile_drawer.dart';

class BlankMenuScreen extends StatefulWidget {
  final String title;

  const BlankMenuScreen({
    super.key,
    required this.title,
  });

  @override
  State<BlankMenuScreen> createState() => _BlankMenuScreenState();
}

class _BlankMenuScreenState extends State<BlankMenuScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // State Management for Complaint Box
  bool _isFormOpen = false;
  String _selectedCategory = 'Garbage'; // 'Garbage', 'Road', 'More...'

  // Garbage Options
  final List<String> _garbageOptions = [
    'Missed Daily Garbage Pickup',
    'Overflowing Street Dumpster',
    'Irregular Waste Collection Schedule',
    'Spilled Trash / Foul Odor on Street',
  ];
  String? _selectedGarbageOption;

  // Road Options
  final List<String> _roadOptions = [
    'Dangerous Pothole on Main Street',
    'Debris / Waste Heap Blocking Road',
    'Damaged Drain Cover / Open Manhole',
    'Broken Street Sign / Sanitation Sign',
  ];
  String? _selectedRoadOption;

  // Custom Text & Photo for "More..." / Additional Notes
  final TextEditingController _customDetailsCtrl = TextEditingController();
  String? _capturedPhotoPath;

  // History of Raised Complaints
  final List<Map<String, dynamic>> _complaintHistory = [
    {
      'id': 'CMP-8042',
      'category': 'Garbage',
      'title': 'Overflowing Street Dumpster',
      'details': 'Dumpster on 4th Main Street has not been cleared for 2 days.',
      'status': 'In Progress',
      'date': '30 Jul 2026, 02:30 PM',
      'photo': null,
    },
    {
      'id': 'CMP-7910',
      'category': 'Road',
      'title': 'Dangerous Pothole on Main Street',
      'details': 'Deep pothole near municipal park entrance causing traffic hazard.',
      'status': 'Resolved',
      'date': '28 Jul 2026, 11:15 AM',
      'photo': null,
    },
    {
      'id': 'CMP-7504',
      'category': 'More...',
      'title': 'Illegal E-Waste Dumping',
      'details': 'Old monitors dumped near alley behind commercial market.',
      'status': 'Resolved',
      'date': '24 Jul 2026, 09:40 AM',
      'photo': null,
    },
  ];

  @override
  void initState() {
    super.initState();
    _customDetailsCtrl.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _customDetailsCtrl.dispose();
    super.dispose();
  }

  // Centered Modal Helper
  Future<T?> _showCenteredModal<T>({
    required Widget Function(BuildContext modalCtx) builder,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: true,
      builder: (modalCtx) => builder(modalCtx),
    );
  }

  // Get active complaint title (Option tile or custom typed text)
  String _getActiveComplaintTitle() {
    final details = _customDetailsCtrl.text.trim();
    if (_selectedCategory == 'Garbage') {
      if (_selectedGarbageOption != null) return _selectedGarbageOption!;
      if (details.isNotEmpty) return details.length > 40 ? '${details.substring(0, 40)}...' : details;
      return 'Garbage Complaint';
    } else if (_selectedCategory == 'Road') {
      if (_selectedRoadOption != null) return _selectedRoadOption!;
      if (details.isNotEmpty) return details.length > 40 ? '${details.substring(0, 40)}...' : details;
      return 'Road Complaint';
    } else {
      if (details.isNotEmpty) return details.length > 40 ? '${details.substring(0, 40)}...' : details;
      return 'Custom Complaint';
    }
  }

  // Step 1: Confirmation Modal in Center of Screen
  void _showConfirmationModal() {
    final complaintTitle = _getActiveComplaintTitle();
    final details = _customDetailsCtrl.text.trim();

    _showCenteredModal(
      builder: (modalCtx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.assignment_turned_in_outlined,
                    size: 40, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                'Confirm Complaint Submission',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Category: ',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary)),
                        Text(_selectedCategory,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      complaintTitle,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                    if (details.isNotEmpty && details != complaintTitle) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Details: $details',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                    if (_capturedPhotoPath != null) ...[
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(Icons.image_outlined,
                              size: 14, color: AppColors.success),
                          SizedBox(width: 4),
                          Text('Photo Attached',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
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
                      label: 'Confirm & Send',
                      variant: AppButtonVariant.danger,
                      onPressed: () {
                        Navigator.of(modalCtx).pop();
                        _submitComplaintSuccess();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Step 2: Success Message Modal in Center of Screen
  void _submitComplaintSuccess() {
    final ticketId = 'CMP-${(1000 + (DateTime.now().millisecondsSinceEpoch % 8999))}';
    final complaintTitle = _getActiveComplaintTitle();

    // Add to top of history list
    setState(() {
      _complaintHistory.insert(0, {
        'id': ticketId,
        'category': _selectedCategory,
        'title': complaintTitle,
        'details': _customDetailsCtrl.text.trim().isEmpty
            ? 'Reported via TakeMyTrash Complaint Box.'
            : _customDetailsCtrl.text.trim(),
        'status': 'In Progress',
        'date': 'Just Now',
        'photo': _capturedPhotoPath,
      });

      // Reset form state
      _selectedGarbageOption = null;
      _selectedRoadOption = null;
      _customDetailsCtrl.clear();
      _capturedPhotoPath = null;
      _isFormOpen = false;
    });

    // Show Success Modal
    _showCenteredModal(
      builder: (modalCtx) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    size: 48, color: Color(0xFF16A34A)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Complaint Raised Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Ticket #$ticketId',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your complaint has been logged with the municipal ward inspector. You can track progress in your complaint history.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Back to Complaints',
                onPressed: () => Navigator.of(modalCtx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final userName = user?.name ?? 'Alex Johnson';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const AppProfileDrawer(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card (Exact same header & position as 2nd Menu / Dashboard)
          Padding(
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.of(context).padding.top + 16, 24, 16),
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
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Left: "Hi <username>" without profile avatar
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

                  // Top Right: User Icon Button to open profile drawer
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5),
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

          // Main Body Content
          Expanded(
            child: _isFormOpen
                ? _buildRaiseComplaintFormView()
                : _buildComplaintHistoryView(),
          ),

          const SizedBox(height: 80), // Padding above floating bottom bar
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 1: HISTORY OF RAISED COMPLAINTS & RED "RAISE COMPLAINT" BUTTON
  // ---------------------------------------------------------------------------
  Widget _buildComplaintHistoryView() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Red "Raise Complaint" Button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444), // Vibrant Red
                foregroundColor: Colors.white,
                elevation: 4,
                shadowColor: const Color(0xFFEF4444).withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.campaign_outlined, size: 26),
              label: const Text(
                'RAISE COMPLAINT',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              onPressed: () {
                HapticFeedback.mediumImpact();
                setState(() {
                  _isFormOpen = true;
                });
              },
            ),
          ),

          const SizedBox(height: 24),

          // 2. History Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Complaint History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_complaintHistory.length} Raised',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 3. List of History Items (Without Status Pills)
          if (_complaintHistory.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 40, color: AppColors.textMuted),
                  SizedBox(height: 10),
                  Text('No Complaints Raised Yet',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary)),
                  SizedBox(height: 4),
                  Text(
                    'Tap the red "Raise Complaint" button above to submit a new ticket.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _complaintHistory.length,
              separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) {
                final item = _complaintHistory[idx];

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item['category'],
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Text(
                            item['id'],
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['title'],
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['details'],
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item['date'],
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (item['photo'] != null)
                            const Row(
                              children: [
                                Icon(Icons.photo_outlined,
                                    size: 14, color: AppColors.primary),
                                SizedBox(width: 3),
                                Text('Photo',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 2: RAISE COMPLAINT FORM WITH BIGGER OPTIONS & FLEXIBLE TYPING
  // ---------------------------------------------------------------------------
  Widget _buildRaiseComplaintFormView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back Header Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                icon: const Icon(Icons.arrow_back, color: AppColors.primary, size: 20),
                label: const Text(
                  'Back to History',
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary),
                ),
                onPressed: () {
                  setState(() {
                    _isFormOpen = false;
                  });
                },
              ),
              const Text(
                'Raise Complaint',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Main 2-Column Split: 3 Left Category Buttons vs Right Options & Content
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // -------------------------------------------------------------
                // LEFT SIDEBAR: 3 CATEGORY OPTIONS (Bigger Sized Tabs)
                // -------------------------------------------------------------
                Container(
                  width: 120,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildCategoryTabItem('Garbage', Icons.delete_outline),
                      const SizedBox(height: 14),
                      _buildCategoryTabItem('Road', Icons.add_road_outlined),
                      const SizedBox(height: 14),
                      _buildCategoryTabItem('More...', Icons.more_horiz_outlined),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                // -------------------------------------------------------------
                // RIGHT REST OF SCREEN: SELECTION & TYPING AREA (Clean, No Headers)
                // -------------------------------------------------------------
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tab Content Area
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: _buildRightTabContent(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // "Send Complaint" Action Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              disabledBackgroundColor:
                                  const Color(0xFFEF4444).withValues(alpha: 0.35),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white70,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 3,
                              shadowColor:
                                  const Color(0xFFEF4444).withValues(alpha: 0.4),
                            ),
                            onPressed: _canSubmit()
                                ? () => _showConfirmationModal()
                                : null,
                            child: const Text(
                              'SEND COMPLAINT',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget for Left Category Tab Buttons (Bigger Styling)
  Widget _buildCategoryTabItem(String categoryName, IconData iconData) {
    final isSelected = _selectedCategory == categoryName;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedCategory = categoryName;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              iconData,
              size: 26,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              categoryName,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Helper Widget for Right Panel Content (Without "Common Issues" headers, Bigger option tiles)
  Widget _buildRightTabContent() {
    if (_selectedCategory == 'Garbage') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selectable Options (Clean & Bigger)
          ..._garbageOptions.map((opt) => _buildOptionTile(
                title: opt,
                isSelected: _selectedGarbageOption == opt,
                onTap: () {
                  setState(() {
                    // Toggle selection: tap to select, tap again to deselect
                    _selectedGarbageOption =
                        (_selectedGarbageOption == opt) ? null : opt;
                  });
                },
              )),

          const SizedBox(height: 14),

          // Custom Typing Text Box
          TextField(
            controller: _customDetailsCtrl,
            maxLines: 4,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Type your complaint details or landmark here...',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ],
      );
    } else if (_selectedCategory == 'Road') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selectable Options (Clean & Bigger)
          ..._roadOptions.map((opt) => _buildOptionTile(
                title: opt,
                isSelected: _selectedRoadOption == opt,
                onTap: () {
                  setState(() {
                    // Toggle selection: tap to select, tap again to deselect
                    _selectedRoadOption =
                        (_selectedRoadOption == opt) ? null : opt;
                  });
                },
              )),

          const SizedBox(height: 14),

          // Custom Typing Text Box
          TextField(
            controller: _customDetailsCtrl,
            maxLines: 4,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Type your road complaint details or location here...',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ],
      );
    } else {
      // "More..." Category: Kept empty per user request
      return const SizedBox.shrink();
    }
  }

  // Helper Widget for Bigger Selectable Option Tiles (Navy Blue with White Accent)
  Widget _buildOptionTile({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: isSelected ? Colors.white : AppColors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Validation helper: Allows submitting EITHER by choosing an option OR by typing in the text box!
  bool _canSubmit() {
    if (_selectedCategory == 'Garbage') {
      return _selectedGarbageOption != null ||
          _customDetailsCtrl.text.trim().isNotEmpty;
    } else if (_selectedCategory == 'Road') {
      return _selectedRoadOption != null ||
          _customDetailsCtrl.text.trim().isNotEmpty;
    } else {
      return _capturedPhotoPath != null ||
          _customDetailsCtrl.text.trim().isNotEmpty;
    }
  }
}
