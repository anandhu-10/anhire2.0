import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/constants/app_colors.dart';
import '../models/coding_problem_model.dart';
import '../models/profile_model.dart';
import '../providers/auth_provider.dart';
import '../providers/coding_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/user_provider.dart';
import '../repositories/auth_repository.dart';
import 'app_logo_widget.dart';

/// Top-only Navigation Application Shell for ANHIRE.
/// Replaces the permanent left sidebar with a clean, modern, horizontal top navigation bar
/// across desktop, laptop, and tablet viewports, while providing a responsive mobile drawer
/// and bottom navigation for phone screens.
class ResponsiveScaffold extends StatefulWidget {
  final Widget child;

  const ResponsiveScaffold({super.key, required this.child});

  @override
  State<ResponsiveScaffold> createState() => _ResponsiveScaffoldState();
}

class _ResponsiveScaffoldState extends State<ResponsiveScaffold> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _getCurrentPath(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.path;
    } catch (_) {
      return '';
    }
  }

  bool _isDashboardActive(String path) =>
      path == '/dashboard' || path.startsWith('/dashboard/');

  bool _isCodingActive(String path) =>
      path.startsWith('/coding-problems') ||
      path.startsWith('/coding-playground');

  bool _isAptitudeActive(String path) => path.startsWith('/aptitude');

  bool _isPracticeActive(String path) =>
      path.startsWith('/practice') ||
      _isCodingActive(path) ||
      _isAptitudeActive(path);

  bool _isInterviewsActive(String path) =>
      path.startsWith('/interviews') ||
      path.startsWith('/mock-interview') ||
      path.startsWith('/interview-runner') ||
      path.startsWith('/interview-results');

  bool _isRoadmapActive(String path) => path.startsWith('/roadmap');

  bool _isClassesActive(String path) =>
      path.startsWith('/classes') || path.startsWith('/classroom');

  bool _isProgressActive(String path) => path.startsWith('/student/progress');

  int _calculateMobileSelectedIndex(String path) {
    if (_isDashboardActive(path)) return 0;
    if (_isPracticeActive(path)) return 1;
    if (_isInterviewsActive(path)) return 2;
    if (_isRoadmapActive(path)) return 3;
    return 0;
  }

  void _onMobileItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        _showMobilePracticeSheet(context);
        break;
      case 2:
        context.go('/interviews');
        break;
      case 3:
        context.go('/roadmap');
        break;
    }
  }

  void _showMobilePracticeSheet(BuildContext context) {
    final currentPath = _getCurrentPath(context);
    final isCoding = _isCodingActive(currentPath);
    final isAptitude = _isAptitudeActive(currentPath);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.bgDarkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFE2E0D8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Practice Hub',
                  style: GoogleFonts.inter(
                    color: isDark
                        ? AppColors.textDarkPrimary
                        : AppColors.textLightPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Select a practice module to sharpen your placement skills',
                  style: GoogleFonts.inter(
                    color: isDark
                        ? AppColors.textDarkSecondary
                        : AppColors.textLightSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isCoding
                          ? AppColors.coding
                          : (isDark
                                ? AppColors.bgDarkSurfaceAlt
                                : const Color(0xFFF4F3ED)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.terminal_rounded,
                      color: isCoding
                          ? Colors.white
                          : (isDark
                                ? AppColors.textDarkSecondary
                                : AppColors.textLightSecondary),
                    ),
                  ),
                  title: Text(
                    'Coding Problems',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Algorithmic challenges with testcases & runner',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: isCoding
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.go('/coding-problems');
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isAptitude
                          ? AppColors.aptitude
                          : (isDark
                                ? AppColors.bgDarkSurfaceAlt
                                : const Color(0xFFF4F3ED)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.psychology_outlined,
                      color: isAptitude
                          ? Colors.white
                          : (isDark
                                ? AppColors.textDarkSecondary
                                : AppColors.textLightSecondary),
                    ),
                  ),
                  title: Text(
                    'Aptitude Assessments',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Quantitative, logical reasoning, and verbal tests',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: isAptitude
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.go('/aptitude');
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.bgDarkSurfaceAlt
                          : const Color(0xFFF4F3ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.hub_rounded,
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                    ),
                  ),
                  title: Text(
                    'Practice Hub Overview',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Comprehensive hub with stats and tracks',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.go('/practice');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.bgDarkSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1,
          ),
        ),
        title: Text(
          'Confirm Sign Out',
          style: GoogleFonts.inter(
            color: isDark
                ? AppColors.textDarkPrimary
                : AppColors.textLightPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out of ANHIRE? Any unsaved coding drafts in your current editor will be preserved.',
          style: GoogleFonts.inter(
            color: isDark
                ? AppColors.textDarkSecondary
                : AppColors.textLightSecondary,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: isDark
                    ? AppColors.textDarkMuted
                    : AppColors.textLightMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _handleSignOut(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignOut(BuildContext context) async {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      try {
        await container.read(authRepositoryProvider).signOut();
      } catch (_) {}
      container.invalidate(authStateProvider);
      container.invalidate(appUserProvider);
      container.invalidate(profileProvider);
      if (context.mounted) {
        context.go('/login');
      }
    } catch (_) {
      try {
        await FirebaseAuth.instance.signOut();
        if (context.mounted) {
          context.go('/login');
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = _getCurrentPath(context);
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 860.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rootBg = isDark ? AppColors.bgDarkRoot : AppColors.bgLightRoot;
    final borderSubtle = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: rootBg,
      drawer: _buildMobileDrawer(context, path, isDark, borderSubtle),
      body: Column(
        children: [
          // Unified Top Navigation Bar (NO permanent left sidebar!)
          _buildTopNavigationBar(
            context,
            path: path,
            isDesktop: isDesktop,
            isDark: isDark,
            borderSubtle: borderSubtle,
          ),
          Divider(height: 1, thickness: 1, color: borderSubtle),
          // Main content expands to fill the entire viewport width
          Expanded(child: widget.child),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              height: 64,
              selectedIndex: _calculateMobileSelectedIndex(path),
              onDestinationSelected: (index) =>
                  _onMobileItemTapped(index, context),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard, color: AppColors.primary),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.code_outlined),
                  selectedIcon: Icon(Icons.code, color: AppColors.primary),
                  label: 'Practice',
                ),
                NavigationDestination(
                  icon: Icon(Icons.video_call_outlined),
                  selectedIcon: Icon(
                    Icons.video_call,
                    color: AppColors.primary,
                  ),
                  label: 'Interviews',
                ),
                NavigationDestination(
                  icon: Icon(Icons.map_outlined),
                  selectedIcon: Icon(Icons.map, color: AppColors.primary),
                  label: 'Roadmap',
                ),
              ],
            ),
    );
  }

  // ===========================================================================
  // TOP NAVIGATION BAR
  // ===========================================================================
  Widget _buildTopNavigationBar(
    BuildContext context, {
    required String path,
    required bool isDesktop,
    required bool isDark,
    required Color borderSubtle,
  }) {
    final topBarBg = isDark ? AppColors.bgDarkSurface : AppColors.bgLightCard;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isCompactDesktop = screenWidth >= 860 && screenWidth < 1060;

    return Container(
      height: 64,
      color: topBarBg,
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth < 380 ? 6 : (isMobile ? 8 : 16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. LEFT SECTION: Hamburger (mobile/tablet) + ANHIRE Brand
          if (!isDesktop) ...[
            IconButton(
              key: const ValueKey('sidebar_menu_toggle_button'),
              icon: Icon(
                Icons.menu_rounded,
                size: 22,
                color: isDark
                    ? AppColors.textDarkPrimary
                    : AppColors.textLightPrimary,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Navigation Menu',
              onPressed: () {
                _scaffoldKey.currentState?.openDrawer();
              },
            ),
            const SizedBox(width: 4),
          ] else ...[
            // Keep ValueKey for testing compatibility
            const SizedBox(
              width: 0,
              height: 0,
              key: ValueKey('sidebar_menu_toggle_button'),
            ),
          ],

          // ANHIRE Logo & Brand
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => context.go('/dashboard'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: isMobile
                  ? const AppLogoWidget(
                      size: 28,
                      textSize: 16,
                      showBadge: false,
                      showSubtitle: false,
                    )
                  : AppLogoWidget(
                      size: 32,
                      textSize: 18,
                      showSubtitle: !isCompactDesktop,
                      showBadge: !isCompactDesktop,
                    ),
            ),
          ),

          // 2. CENTER SECTION: Primary Navigation Links (Desktop)
          if (isDesktop) ...[
            const Spacer(),
            Flexible(
              flex: 0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TopNavItem(
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard,
                      label: 'Dashboard',
                      isActive: _isDashboardActive(path),
                      compact: isCompactDesktop,
                      onTap: () => context.go('/dashboard'),
                    ),
                    SizedBox(width: isCompactDesktop ? 2 : 4),
                    _PracticeNavDropdown(
                      isActive: _isPracticeActive(path),
                      compact: isCompactDesktop,
                      onCodingTap: () => context.go('/coding-problems'),
                      onAptitudeTap: () => context.go('/aptitude'),
                      onPracticeHubTap: () => context.go('/practice'),
                    ),
                    SizedBox(width: isCompactDesktop ? 2 : 4),
                    _TopNavItem(
                      icon: Icons.video_call_outlined,
                      activeIcon: Icons.video_call,
                      label: 'Interviews',
                      isActive: _isInterviewsActive(path),
                      compact: isCompactDesktop,
                      onTap: () => context.go('/interviews'),
                    ),
                    SizedBox(width: isCompactDesktop ? 2 : 4),
                    _TopNavItem(
                      icon: Icons.map_outlined,
                      activeIcon: Icons.map,
                      label: 'Roadmap',
                      isActive: _isRoadmapActive(path),
                      compact: isCompactDesktop,
                      onTap: () => context.go('/roadmap'),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
          ] else ...[
            const Spacer(),
          ],

          // 3. RIGHT SECTION:
          // Order: [ Search ] [ Notifications ] [ Theme Toggle ] [ Profile Avatar ]
          _HeaderSearchWidget(
            isDesktop: isDesktop && !isCompactDesktop,
            isDark: isDark,
            borderSubtle: borderSubtle,
          ),
          SizedBox(width: isMobile ? 4 : 8),

          _HeaderNotificationBell(isDark: isDark, borderSubtle: borderSubtle),
          SizedBox(width: isMobile ? 4 : 8),

          _HeaderThemeToggle(isDark: isDark, borderSubtle: borderSubtle),
          SizedBox(width: isMobile ? 6 : 10),

          _ProfileAvatarDropdown(
            isDark: isDark,
            borderSubtle: borderSubtle,
            showLogoutInDropdown: true,
            onLogoutPressed: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MOBILE / TABLET DRAWER
  // ===========================================================================
  Widget _buildMobileDrawer(
    BuildContext context,
    String path,
    bool isDark,
    Color borderSubtle,
  ) {
    final drawerBg = isDark ? AppColors.bgDarkSurface : AppColors.bgLightCard;
    final isDashboard = _isDashboardActive(path);
    final isCoding = _isCodingActive(path);
    final isAptitude = _isAptitudeActive(path);
    final isInterviews = _isInterviewsActive(path);
    final isRoadmap = _isRoadmapActive(path);

    void navigate(String route) {
      Navigator.pop(context);
      context.go(route);
    }

    return Drawer(
      backgroundColor: drawerBg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drawer Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                children: [
                  const AppLogoWidget(size: 34, textSize: 18),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderSubtle),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                children: [
                  _DrawerNavItem(
                    icon: Icons.dashboard_outlined,
                    activeIcon: Icons.dashboard,
                    label: 'Dashboard',
                    isActive: isDashboard,
                    onTap: () => navigate('/dashboard'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.code_outlined,
                    activeIcon: Icons.code,
                    label: 'Practice Hub',
                    isActive: path == '/practice',
                    onTap: () => navigate('/practice'),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 18, top: 4, bottom: 4),
                    child: Column(
                      children: [
                        _DrawerSubItem(
                          icon: Icons.terminal_rounded,
                          label: 'Coding Problems',
                          isActive: isCoding,
                          onTap: () => navigate('/coding-problems'),
                        ),
                        const SizedBox(height: 2),
                        _DrawerSubItem(
                          icon: Icons.psychology_outlined,
                          label: 'Aptitude Practice',
                          isActive: isAptitude,
                          onTap: () => navigate('/aptitude'),
                        ),
                      ],
                    ),
                  ),

                  _DrawerNavItem(
                    icon: Icons.video_call_outlined,
                    activeIcon: Icons.video_call,
                    label: 'Interviews',
                    isActive: isInterviews,
                    onTap: () => navigate('/interviews'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.map_outlined,
                    activeIcon: Icons.map,
                    label: 'Learning Roadmap',
                    isActive: isRoadmap,
                    onTap: () => navigate('/roadmap'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.cast_for_education_outlined,
                    activeIcon: Icons.cast_for_education,
                    label: 'My Subjects & Classes',
                    isActive: _isClassesActive(path),
                    onTap: () => navigate('/classes'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.fact_check_outlined,
                    activeIcon: Icons.fact_check,
                    label: 'Attendance & Results',
                    isActive: _isProgressActive(path),
                    onTap: () => navigate('/student/progress'),
                  ),
                  const SizedBox(height: 12),

                  Divider(height: 1, color: borderSubtle),
                  const SizedBox(height: 12),

                  _DrawerNavItem(
                    icon: Icons.emoji_events_outlined,
                    activeIcon: Icons.emoji_events,
                    label: 'Leaderboard',
                    isActive: path.startsWith('/leaderboard'),
                    onTap: () => navigate('/leaderboard'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profile',
                    isActive: path.startsWith('/profile'),
                    onTap: () => navigate('/profile'),
                  ),
                  const SizedBox(height: 4),

                  _DrawerNavItem(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings,
                    label: 'Settings',
                    isActive: path.startsWith('/settings'),
                    onTap: () => navigate('/settings'),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: borderSubtle),
            // Sign Out Option at bottom of drawer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                leading: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
                title: Text(
                  'Logout',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.error,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showLogoutConfirmation(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// TOP NAV ITEM (HORIZONTAL BAR)
// =============================================================================
class _TopNavItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final bool compact;
  final VoidCallback onTap;

  const _TopNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    this.compact = false,
    required this.onTap,
  });

  @override
  State<_TopNavItem> createState() => _TopNavItemState();
}

class _TopNavItemState extends State<_TopNavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeBg = isDark
        ? AppColors.primary.withValues(alpha: 0.22)
        : AppColors.softGreen;
    final activeTextColor = isDark
        ? const Color(0xFF10B981)
        : AppColors.primary;
    final inactiveTextColor = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final hoverBg = isDark
        ? AppColors.bgDarkSurfaceAlt
        : const Color(0xFFF4F3ED);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 9 : 14,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: widget.isActive
                ? activeBg
                : (_isHovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.isActive ? widget.activeIcon : widget.icon,
                size: 18,
                color: widget.isActive
                    ? activeTextColor
                    : (_isHovered
                          ? (isDark
                                ? AppColors.textDarkPrimary
                                : AppColors.textLightPrimary)
                          : inactiveTextColor),
              ),
              SizedBox(width: widget.compact ? 5 : 8),
              Text(
                widget.label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: widget.isActive
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: widget.isActive
                      ? activeTextColor
                      : (_isHovered
                            ? (isDark
                                  ? AppColors.textDarkPrimary
                                  : AppColors.textLightPrimary)
                            : inactiveTextColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// PRACTICE NAV DROPDOWN (PRACTICE + CODING + APTITUDE)
// =============================================================================
class _PracticeNavDropdown extends StatelessWidget {
  final bool isActive;
  final bool compact;
  final VoidCallback onCodingTap;
  final VoidCallback onAptitudeTap;
  final VoidCallback onPracticeHubTap;

  const _PracticeNavDropdown({
    required this.isActive,
    this.compact = false,
    required this.onCodingTap,
    required this.onAptitudeTap,
    required this.onPracticeHubTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark
        ? AppColors.primary.withValues(alpha: 0.22)
        : AppColors.softGreen;
    final activeTextColor = isDark
        ? const Color(0xFF10B981)
        : AppColors.primary;
    final inactiveTextColor = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    return PopupMenuButton<String>(
      tooltip: 'Practice (Coding & Aptitude)',
      offset: const Offset(0, 44),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      color: isDark ? AppColors.bgDarkSurface : Colors.white,
      onSelected: (val) {
        if (val == 'coding') onCodingTap();
        if (val == 'aptitude') onAptitudeTap();
        if (val == 'hub') onPracticeHubTap();
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? Icons.code : Icons.code_outlined,
              size: 18,
              color: isActive ? activeTextColor : inactiveTextColor,
            ),
            SizedBox(width: compact ? 5 : 8),
            Text(
              'Practice',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? activeTextColor : inactiveTextColor,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isActive ? activeTextColor : inactiveTextColor,
            ),
          ],
        ),
      ),
      itemBuilder: (ctx) => [
        PopupMenuItem<String>(
          value: 'coding',
          child: Row(
            children: [
              const Icon(
                Icons.terminal_rounded,
                size: 18,
                color: AppColors.coding,
              ),
              const SizedBox(width: 10),
              Text(
                'Coding',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textDarkPrimary
                      : AppColors.textLightPrimary,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'aptitude',
          child: Row(
            children: [
              const Icon(
                Icons.psychology_outlined,
                size: 18,
                color: AppColors.aptitude,
              ),
              const SizedBox(width: 10),
              Text(
                'Aptitude',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textDarkPrimary
                      : AppColors.textLightPrimary,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'hub',
          child: Row(
            children: [
              const Icon(Icons.hub_rounded, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Text(
                'Practice Hub',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// DRAWER NAVIGATION ITEMS
// =============================================================================
class _DrawerNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark
        ? AppColors.primary.withValues(alpha: 0.22)
        : AppColors.softGreen;
    final activeColor = isDark ? const Color(0xFF10B981) : AppColors.primary;
    final inactiveColor = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      tileColor: isActive ? activeBg : Colors.transparent,
      leading: Icon(
        isActive ? activeIcon : icon,
        color: isActive ? activeColor : inactiveColor,
        size: 20,
      ),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          color: isActive ? activeColor : inactiveColor,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _DrawerSubItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _DrawerSubItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? const Color(0xFF10B981) : AppColors.primary;
    final inactiveColor = isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightSecondary;

    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      leading: Icon(
        icon,
        color: isActive ? activeColor : inactiveColor,
        size: 17,
      ),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          color: isActive ? activeColor : inactiveColor,
        ),
      ),
      onTap: onTap,
    );
  }
}

// =============================================================================
// 1. HEADER SEARCH BAR / ICON & DIALOG
// =============================================================================
class _HeaderSearchWidget extends StatelessWidget {
  final bool isDesktop;
  final bool isDark;
  final Color borderSubtle;

  const _HeaderSearchWidget({
    required this.isDesktop,
    required this.isDark,
    required this.borderSubtle,
  });

  @override
  Widget build(BuildContext context) {
    final textMuted = isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightMuted;
    final bg = isDark ? AppColors.bgDarkSurfaceAlt : const Color(0xFFF4F3ED);

    if (!isDesktop) {
      return Tooltip(
        message: 'Search features & problems',
        child: InkWell(
          key: const ValueKey('header_search_button'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => _openSearchDialog(context),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderSubtle),
            ),
            child: Icon(Icons.search_rounded, size: 18, color: textMuted),
          ),
        ),
      );
    }

    return Tooltip(
      message: 'Quick Search (Destinations & Coding Challenges)',
      child: InkWell(
        key: const ValueKey('header_search_button'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openSearchDialog(context),
        child: Container(
          width: 150,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderSubtle),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 17, color: textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Search...',
                  style: GoogleFonts.inter(fontSize: 12, color: textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black26
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '/',
                  style: GoogleFonts.inter(fontSize: 10, color: textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) =>
          _SearchDialog(isDark: isDark, borderSubtle: borderSubtle),
    );
  }
}

class _SearchDestination {
  final String title;
  final String subtitle;
  final String path;
  final IconData icon;
  final Color color;

  const _SearchDestination({
    required this.title,
    required this.subtitle,
    required this.path,
    required this.icon,
    required this.color,
  });
}

class _SearchDialog extends StatefulWidget {
  final bool isDark;
  final Color borderSubtle;

  const _SearchDialog({required this.isDark, required this.borderSubtle});

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  static const List<_SearchDestination> _destinations = [
    _SearchDestination(
      title: 'Dashboard',
      subtitle: 'Placement readiness & preparation overview',
      path: '/dashboard',
      icon: Icons.dashboard_rounded,
      color: AppColors.primary,
    ),
    _SearchDestination(
      title: 'Coding Practice',
      subtitle: 'Algorithms, data structures, and code runner',
      path: '/coding-problems',
      icon: Icons.terminal_rounded,
      color: AppColors.coding,
    ),
    _SearchDestination(
      title: 'Aptitude Practice',
      subtitle: 'Company PYQs, quantitative & reasoning tests',
      path: '/aptitude',
      icon: Icons.psychology_rounded,
      color: AppColors.aptitude,
    ),
    _SearchDestination(
      title: 'AI Mock Interviews',
      subtitle: 'Technical & behavioral voice interview simulations',
      path: '/interviews',
      icon: Icons.video_call_rounded,
      color: AppColors.interviews,
    ),
    _SearchDestination(
      title: 'My Subjects & Live Classes',
      subtitle: 'Enrolled subjects, teachers & live classroom sessions',
      path: '/classes',
      icon: Icons.cast_for_education_rounded,
      color: AppColors.primary,
    ),
    _SearchDestination(
      title: 'Attendance & Results',
      subtitle: 'Class attendance logs, aptitude & coding progress',
      path: '/student/progress',
      icon: Icons.fact_check_rounded,
      color: AppColors.info,
    ),
    _SearchDestination(
      title: 'Learning Roadmap',
      subtitle: 'Week-by-week curriculum tailored to your role',
      path: '/roadmap',
      icon: Icons.map_rounded,
      color: AppColors.roadmap,
    ),
    _SearchDestination(
      title: 'Resume Analysis',
      subtitle: 'ATS score, skill match & AI improvement feedback',
      path: '/resume-report',
      icon: Icons.description_rounded,
      color: AppColors.resume,
    ),
    _SearchDestination(
      title: 'Leaderboard',
      subtitle: 'Candidate rankings, points, and achievement medals',
      path: '/leaderboard',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFF59E0B),
    ),
    _SearchDestination(
      title: 'Profile',
      subtitle: 'Target roles, companies, resume & academic info',
      path: '/profile',
      icon: Icons.person_rounded,
      color: AppColors.primary,
    ),
    _SearchDestination(
      title: 'Settings',
      subtitle: 'Theme, daily reminders & code editor preferences',
      path: '/settings',
      icon: Icons.settings_rounded,
      color: AppColors.textLightSecondary,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    List<CodingProblemModel> allProblems = [];
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      allProblems = container.read(codingProblemsProvider).value ?? [];
    } catch (_) {}

    final q = _query.trim().toLowerCase();

    final matchedDestinations = q.isEmpty
        ? _destinations.take(4).toList()
        : _destinations
              .where(
                (d) =>
                    d.title.toLowerCase().contains(q) ||
                    d.subtitle.toLowerCase().contains(q),
              )
              .toList();

    final matchedProblems = q.isEmpty
        ? allProblems.take(4).toList()
        : allProblems
              .where(
                (p) =>
                    p.title.toLowerCase().contains(q) ||
                    p.category.toLowerCase().contains(q) ||
                    p.difficulty.toLowerCase().contains(q),
              )
              .take(6)
              .toList();

    final bg = widget.isDark ? AppColors.bgDarkSurface : Colors.white;
    final textPrimary = widget.isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final textMuted = widget.isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightMuted;

    return Dialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: widget.borderSubtle),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Search Input
              TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (val) => setState(() => _query = val),
                style: GoogleFonts.inter(fontSize: 14, color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search destinations, coding problems, topics...',
                  hintStyle: GoogleFonts.inter(fontSize: 13, color: textMuted),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            size: 18,
                            color: textMuted,
                          ),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: widget.isDark
                      ? AppColors.bgDarkSurfaceAlt
                      : const Color(0xFFFAF9F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: widget.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: widget.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Results List
              Flexible(
                child: (matchedDestinations.isEmpty && matchedProblems.isEmpty)
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 36,
                                color: textMuted,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No results found matching "$_query"',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          if (matchedDestinations.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 6,
                                bottom: 6,
                                top: 4,
                              ),
                              child: Text(
                                'DESTINATIONS',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: textMuted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            ...matchedDestinations.map((dest) {
                              return ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 1,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                leading: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: dest.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    dest.icon,
                                    size: 16,
                                    color: dest.color,
                                  ),
                                ),
                                title: Text(
                                  dest.title,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  dest.subtitle,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.go(dest.path);
                                },
                              );
                            }),
                            const SizedBox(height: 10),
                          ],

                          if (matchedProblems.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 6,
                                bottom: 6,
                                top: 4,
                              ),
                              child: Text(
                                'CODING CHALLENGES',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: textMuted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            ...matchedProblems.map((prob) {
                              Color diffColor = AppColors.success;
                              if (prob.difficulty.toLowerCase() == 'medium') {
                                diffColor = AppColors.warning;
                              }
                              if (prob.difficulty.toLowerCase() == 'hard') {
                                diffColor = AppColors.error;
                              }

                              return ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 1,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                leading: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.coding.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.terminal_rounded,
                                    size: 16,
                                    color: AppColors.coding,
                                  ),
                                ),
                                title: Text(
                                  prob.title,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  prob.category,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: textMuted,
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: diffColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    prob.difficulty,
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: diffColor,
                                    ),
                                  ),
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.go('/coding-playground/${prob.id}');
                                },
                              );
                            }),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 2. HEADER NOTIFICATION BELL ICON & DIALOG
// =============================================================================
class _HeaderNotificationBell extends StatelessWidget {
  final bool isDark;
  final Color borderSubtle;

  const _HeaderNotificationBell({
    required this.isDark,
    required this.borderSubtle,
  });

  @override
  Widget build(BuildContext context) {
    bool hasReminder = true;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      hasReminder = container.read(settingsProvider).dailyReminderEnabled;
    } catch (_) {}

    final textMuted = isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightMuted;
    final bg = isDark ? AppColors.bgDarkSurfaceAlt : const Color(0xFFF4F3ED);

    return Tooltip(
      message: 'Notifications & Reminders',
      child: InkWell(
        key: const ValueKey('header_notification_button'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openNotificationDialog(context),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderSubtle),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 18,
                color: textMuted,
              ),
              if (hasReminder)
                Positioned(
                  top: 6,
                  right: 7,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNotificationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) =>
          _NotificationDialog(isDark: isDark, borderSubtle: borderSubtle),
    );
  }
}

class _NotificationDialog extends StatelessWidget {
  final bool isDark;
  final Color borderSubtle;

  const _NotificationDialog({required this.isDark, required this.borderSubtle});

  @override
  Widget build(BuildContext context) {
    SettingsState settings = const SettingsState();
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      settings = container.read(settingsProvider);
    } catch (_) {}

    final bg = isDark ? AppColors.bgDarkSurface : Colors.white;
    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final textMuted = isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightMuted;

    final hourStr = settings.dailyReminderHour.toString().padLeft(2, '0');
    final minuteStr = settings.dailyReminderMinute.toString().padLeft(2, '0');
    final timeStr = '$hourStr:$minuteStr';

    return Dialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Practice Notifications',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          'Automated streak & daily study alerts',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: borderSubtle, height: 1),
              const SizedBox(height: 12),

              // Item 1: Daily Practice Reminder
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  settings.dailyReminderEnabled
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: settings.dailyReminderEnabled
                      ? AppColors.primary
                      : textMuted,
                  size: 20,
                ),
                title: Text(
                  'Daily Practice Reminder',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                subtitle: Text(
                  settings.dailyReminderEnabled
                      ? 'Active at $timeStr daily'
                      : 'Reminder is currently paused',
                  style: GoogleFonts.inter(fontSize: 12, color: textMuted),
                ),
              ),

              // Item 2: Achievement Alerts
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  settings.achievementAlertsEnabled
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: settings.achievementAlertsEnabled
                      ? AppColors.primary
                      : textMuted,
                  size: 20,
                ),
                title: Text(
                  'Achievement & Streak Alerts',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                subtitle: Text(
                  settings.achievementAlertsEnabled
                      ? 'Enabled for milestone celebrations'
                      : 'Alerts paused',
                  style: GoogleFonts.inter(fontSize: 12, color: textMuted),
                ),
              ),

              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Close',
                        style: GoogleFonts.inter(color: textMuted),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        context.go('/settings');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Configure Settings'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 3. HEADER THEME TOGGLE
// =============================================================================
class _HeaderThemeToggle extends StatelessWidget {
  final bool isDark;
  final Color borderSubtle;

  const _HeaderThemeToggle({required this.isDark, required this.borderSubtle});

  @override
  Widget build(BuildContext context) {
    bool hasProviderScope = false;
    try {
      ProviderScope.containerOf(context, listen: false);
      hasProviderScope = true;
    } catch (_) {}

    if (hasProviderScope) {
      return Consumer(
        builder: (ctx, ref, _) {
          final settings = ref.watch(settingsProvider);
          final isCurrentlyDark =
              settings.themeMode == ThemeMode.dark ||
              (settings.themeMode == ThemeMode.system &&
                  Theme.of(ctx).brightness == Brightness.dark);
          return _buildToggle(ctx, isCurrentlyDark, () {
            ref
                .read(settingsProvider.notifier)
                .setThemeMode(
                  isCurrentlyDark ? ThemeMode.light : ThemeMode.dark,
                );
          });
        },
      );
    }

    return _buildToggle(context, isDark, () {});
  }

  Widget _buildToggle(
    BuildContext context,
    bool isCurrentlyDark,
    VoidCallback onTap,
  ) {
    final bg = isDark ? AppColors.bgDarkSurfaceAlt : const Color(0xFFF4F3ED);
    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

    return Tooltip(
      message: isCurrentlyDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: InkWell(
        key: const ValueKey('header_theme_toggle_button'),
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderSubtle),
          ),
          child: Icon(
            isCurrentlyDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            size: 18,
            color: textPrimary,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 4. PROFILE AVATAR DROPDOWN
// =============================================================================
class _ProfileAvatarDropdown extends StatelessWidget {
  final bool isDark;
  final Color borderSubtle;
  final bool showLogoutInDropdown;
  final VoidCallback onLogoutPressed;

  const _ProfileAvatarDropdown({
    required this.isDark,
    required this.borderSubtle,
    required this.showLogoutInDropdown,
    required this.onLogoutPressed,
  });

  @override
  Widget build(BuildContext context) {
    ProfileModel? profile;
    User? user;

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      user = container.read(authStateProvider).value;
      profile = container.read(profileProvider).value;
    } catch (_) {}

    final displayName = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : (user?.displayName?.isNotEmpty == true
              ? user!.displayName!
              : 'Student Candidate');

    final displayEmail =
        user?.email ??
        (profile?.uid.isNotEmpty == true
            ? '${profile!.uid}@anhire.edu'
            : 'student@anhire.edu');

    final displayTag = profile?.preferredRole.isNotEmpty == true
        ? profile!.preferredRole
        : (profile?.branch.isNotEmpty == true
              ? profile!.branch
              : 'Placement Prep');

    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part.isNotEmpty ? part[0].toUpperCase() : '')
        .join();

    final safeInitials = initials.isNotEmpty ? initials : 'SC';

    final dropdownBg = isDark ? AppColors.bgDarkSurface : Colors.white;
    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final textSecondary = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final textMuted = isDark
        ? AppColors.textDarkMuted
        : AppColors.textLightMuted;

    return PopupMenuButton<String>(
      key: const ValueKey('profile_avatar_dropdown_button'),
      tooltip: 'Account & Settings',
      offset: const Offset(0, 48),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderSubtle, width: 1),
      ),
      color: dropdownBg,
      onSelected: (value) {
        switch (value) {
          case 'profile':
            context.go('/profile');
            break;
          case 'leaderboard':
            context.go('/leaderboard');
            break;
          case 'submissions':
            context.go('/profile');
            break;
          case 'bookmarks':
            context.go('/profile');
            break;
          case 'settings':
            context.go('/settings');
            break;
          case 'logout':
            onLogoutPressed();
            break;
        }
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [AppColors.primary, Color(0xFF10A37F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            safeInitials,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
      itemBuilder: (ctx) => [
        // 1. User Information Header
        PopupMenuItem<String>(
          enabled: false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, Color(0xFF10A37F)],
                  ),
                ),
                child: Center(
                  child: Text(
                    safeInitials,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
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
                      displayName,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      displayEmail,
                      style: GoogleFonts.inter(fontSize: 11, color: textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        displayTag,
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),

        // 2. Profile Destination
        PopupMenuItem<String>(
          value: 'profile',
          child: Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                'Profile',
                style: GoogleFonts.inter(fontSize: 13, color: textPrimary),
              ),
            ],
          ),
        ),

        // 3. Leaderboard Destination
        PopupMenuItem<String>(
          value: 'leaderboard',
          child: Row(
            children: [
              Icon(Icons.emoji_events_outlined, size: 18, color: textSecondary),
              const SizedBox(width: 12),
              Text(
                'Leaderboard',
                style: GoogleFonts.inter(fontSize: 13, color: textPrimary),
              ),
            ],
          ),
        ),

        // 4. Submissions Destination
        PopupMenuItem<String>(
          value: 'submissions',
          child: Row(
            children: [
              Icon(Icons.history_edu_outlined, size: 18, color: textSecondary),
              const SizedBox(width: 12),
              Text(
                'Submissions',
                style: GoogleFonts.inter(fontSize: 13, color: textPrimary),
              ),
            ],
          ),
        ),

        // 5. Bookmarks Destination
        PopupMenuItem<String>(
          value: 'bookmarks',
          child: Row(
            children: [
              Icon(
                Icons.bookmark_outline_rounded,
                size: 18,
                color: textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                'Bookmarks',
                style: GoogleFonts.inter(fontSize: 13, color: textPrimary),
              ),
            ],
          ),
        ),

        // 6. Settings Destination
        PopupMenuItem<String>(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings_outlined, size: 18, color: textSecondary),
              const SizedBox(width: 12),
              Text(
                'Settings',
                style: GoogleFonts.inter(fontSize: 13, color: textPrimary),
              ),
            ],
          ),
        ),

        const PopupMenuDivider(),

        // 7. Logout Option
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              const Icon(
                Icons.logout_rounded,
                size: 18,
                color: AppColors.error,
              ),
              const SizedBox(width: 12),
              Text(
                'Logout',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
