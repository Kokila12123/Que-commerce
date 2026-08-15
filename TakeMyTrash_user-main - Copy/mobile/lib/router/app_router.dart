import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/booking/book_pickup_screen.dart';
import '../screens/booking/booking_address_screen.dart';
import '../screens/booking/booking_details_screen.dart';
import '../screens/booking/booking_confirm_screen.dart';
import '../screens/booking/booking_detail_screen.dart';
import '../screens/assigning/assigning_collector_screen.dart';
import '../screens/payment/payment_screen.dart';
import '../screens/history/history_screen.dart';
import '../screens/rating/rating_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/privacy_security_screen.dart';
import '../screens/profile/notifications_screen.dart';
import '../screens/profile/help_support_screen.dart';
import '../screens/profile/terms_service_screen.dart';
import '../screens/profile/about_screen.dart';
import '../screens/placeholder/blank_menu_screen.dart';
import '../screens/home/main_home_screen.dart';
import '../models/booking_model.dart';

class AppRouter {
  static NoTransitionPage _buildTransition(Widget child, LocalKey? key) {
    return NoTransitionPage(
      key: key,
      child: child,
    );
  }

  static GoRouter createRouter(AuthProvider auth) {
    return GoRouter(
      initialLocation: '/splash',
      refreshListenable: auth,
      redirect: (context, state) {
        final isAuth = auth.isAuthenticated;
        final isInitializing = auth.isInitializing;
        final path = state.matchedLocation;

        if (isInitializing) return '/splash';

        if (path == '/splash') {
          return isAuth ? '/menu1' : '/login';
        }

        final isAuthRoute = path == '/login' || path == '/register';

        if (!isAuth && !isAuthRoute) return '/login';
        if (isAuth && isAuthRoute) return '/menu1';

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          pageBuilder: (_, state) =>
              _buildTransition(const SplashScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/login',
          pageBuilder: (_, state) =>
              _buildTransition(const LoginScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/register',
          pageBuilder: (_, state) =>
              _buildTransition(const RegisterScreen(), state.pageKey),
        ),

        // 3-Menu Shell Navigation (Menu 1: Home, Menu 2: Q-Commerce, Menu 3: Complaint box)
        ShellRoute(
          builder: (context, state, child) {
            return MainShell(child: child);
          },
          routes: [
            GoRoute(
              path: '/menu1',
              pageBuilder: (_, state) => NoTransitionPage(
                  key: state.pageKey, child: const MainHomeScreen()),
            ),
            GoRoute(
              path: '/dashboard',
              pageBuilder: (_, state) => NoTransitionPage(
                  key: state.pageKey, child: const DashboardScreen()),
            ),
            GoRoute(
              path: '/menu3',
              pageBuilder: (_, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: const BlankMenuScreen(title: 'Complaint box')),
            ),
          ],
        ),

        GoRoute(
          path: '/history',
          pageBuilder: (_, state) =>
              _buildTransition(const HistoryScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (_, state) =>
              _buildTransition(const ProfileScreen(), state.pageKey),
        ),

        // Booking flow
        GoRoute(
          path: '/book-pickup',
          pageBuilder: (_, state) =>
              _buildTransition(const BookPickupScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/booking-address',
          pageBuilder: (_, state) {
            final type = state.extra as String? ?? 'IMMEDIATE';
            return _buildTransition(
                BookingAddressScreen(type: type), state.pageKey);
          },
        ),
        GoRoute(
          path: '/booking-details',
          pageBuilder: (_, state) {
            final extra = state.extra as Map<String, dynamic>;
            return _buildTransition(
                BookingDetailsScreen(params: extra), state.pageKey);
          },
        ),
        GoRoute(
          path: '/booking-confirm',
          pageBuilder: (_, state) {
            final extra = state.extra as Map<String, dynamic>;
            return _buildTransition(
                BookingConfirmScreen(params: extra), state.pageKey);
          },
        ),
        GoRoute(
          path: '/assigning',
          pageBuilder: (_, state) {
            final bookingId = state.extra as String;
            return _buildTransition(
                AssigningCollectorScreen(bookingId: bookingId), state.pageKey);
          },
        ),
        GoRoute(
          path: '/payment',
          pageBuilder: (_, state) {
            final extra = state.extra as Map<String, dynamic>;
            return _buildTransition(
              PaymentScreen(
                bookingId: extra['bookingId'] as String,
                booking: extra['booking'] as BookingModel,
              ),
              state.pageKey,
            );
          },
        ),
        GoRoute(
          path: '/booking-detail',
          pageBuilder: (_, state) {
            final bookingId = state.extra as String;
            return _buildTransition(
                BookingDetailScreen(bookingId: bookingId), state.pageKey);
          },
        ),
        GoRoute(
          path: '/rating',
          pageBuilder: (_, state) {
            final bookingId = state.extra as String;
            return _buildTransition(
                RatingScreen(bookingId: bookingId), state.pageKey);
          },
        ),
        GoRoute(
          path: '/edit-profile',
          pageBuilder: (_, state) =>
              _buildTransition(const EditProfileScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/privacy',
          pageBuilder: (_, state) =>
              _buildTransition(const PrivacySecurityScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/notifications',
          pageBuilder: (_, state) =>
              _buildTransition(const NotificationsScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/help',
          pageBuilder: (_, state) =>
              _buildTransition(const HelpSupportScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/terms',
          pageBuilder: (_, state) =>
              _buildTransition(const TermsServiceScreen(), state.pageKey),
        ),
        GoRoute(
          path: '/about',
          pageBuilder: (_, state) =>
              _buildTransition(const AboutScreen(), state.pageKey),
        ),
      ],
    );
  }
}

class MainShell extends StatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _routes = ['/menu1', '/dashboard', '/menu3'];

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location == '/dashboard') return 1;
    if (location == '/menu3') return 2;
    return 0; // Default to Menu 1 (Home)
  }

  void _onTap(int index) {
    final currentIndex = _calculateSelectedIndex(context);
    if (currentIndex == index) return;
    HapticFeedback.lightImpact();
    context.go(_routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          widget.child,
          // Floating Bottom Nav
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 25,
                      offset: const Offset(0, 8)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    isSelected: selectedIndex == 0,
                    onTap: () => _onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.storefront_outlined,
                    activeIcon: Icons.storefront_rounded,
                    label: 'Q-Commerce',
                    isSelected: selectedIndex == 1,
                    onTap: () => _onTap(1),
                  ),
                  _NavItem(
                    icon: Icons.campaign_outlined,
                    activeIcon: Icons.campaign_rounded,
                    label: 'Complaint box',
                    isSelected: selectedIndex == 2,
                    onTap: () => _onTap(2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.65),
              size: 24,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
