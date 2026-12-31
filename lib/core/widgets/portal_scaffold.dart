import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/app_logo_widget.dart';

class PortalNavItem {
  final String label;
  final String route;
  final IconData icon;
  final IconData activeIcon;
  final int? badgeCount;

  const PortalNavItem({
    required this.label,
    required this.route,
    required this.icon,
    required this.activeIcon,
    this.badgeCount,
  });
}

/// Responsive sidebar + top bar shell for Teacher and Admin portals.
class PortalScaffold extends ConsumerStatefulWidget {
  final String portalTitle;
  final Color portalAccent;
  final List<PortalNavItem> navItems;
  final Widget child;

  const PortalScaffold({
    super.key,
    required this.portalTitle,
    required this.portalAccent,
    required this.navItems,
    required this.child,
  });

  @override
  ConsumerState<PortalScaffold> createState() => _PortalScaffoldState();
}

class _PortalScaffoldState extends ConsumerState<PortalScaffold> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _currentPath(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.path;
    } catch (_) {
      return '';
    }
  }

  bool _isItemActive(String currentPath, String itemRoute) {
    return currentPath == itemRoute || currentPath.startsWith('$itemRoute/');
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Sign Out'),
        content: const Text('Are you sure you want to sign out of ANHIRE?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              performSignOut(context, ref);
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = _currentPath(context);
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 920.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appUser = ref.watch(appUserProvider).value;
    final settings = ref.watch(settingsProvider);
    final isCurrentlyDark =
        settings.themeMode == ThemeMode.dark ||
        (settings.themeMode == ThemeMode.system && isDark);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: context.appRootBg,
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: context.appSurface,
              child: SafeArea(
                child: _SidebarContent(
                  portalTitle: widget.portalTitle,
                  portalAccent: widget.portalAccent,
                  navItems: widget.navItems,
                  currentPath: path,
                  isItemActive: _isItemActive,
                  userName: appUser?.name ?? 'User',
                  userEmail: appUser?.email ?? '',
                  roleLabel: appUser?.role.label ?? '',
                  onNavigate: (route) {
                    Navigator.pop(context);
                    context.go(route);
                  },
                  onLogout: () {
                    Navigator.pop(context);
                    _confirmLogout(context);
                  },
                ),
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            SizedBox(
              width: 260,
              child: Material(
                color: context.appSurface,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      right: BorderSide(color: context.appBorder, width: 1),
                    ),
                  ),
                  child: _SidebarContent(
                    portalTitle: widget.portalTitle,
                    portalAccent: widget.portalAccent,
                    navItems: widget.navItems,
                    currentPath: path,
                    isItemActive: _isItemActive,
                    userName: appUser?.name ?? 'User',
                    userEmail: appUser?.email ?? '',
                    roleLabel: appUser?.role.label ?? '',
                    onNavigate: (route) => context.go(route),
                    onLogout: () => _confirmLogout(context),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: EdgeInsets.symmetric(
                    horizontal: width < 600 ? 12 : 20,
                  ),
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    border: Border(
                      bottom: BorderSide(color: context.appBorder, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (!isDesktop) ...[
                        IconButton(
                          icon: const Icon(Icons.menu_rounded),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          onPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: widget.portalAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.portalTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: widget.portalAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: const ValueKey('portal_theme_toggle_button'),
                            tooltip: isCurrentlyDark
                                ? 'Switch to Light Mode'
                                : 'Switch to Dark Mode',
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(
                              minWidth: width < 420 ? 36 : 40,
                              minHeight: width < 420 ? 36 : 40,
                            ),
                            icon: Icon(
                              isCurrentlyDark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 20,
                            ),
                            onPressed: () {
                              ref
                                  .read(settingsProvider.notifier)
                                  .setThemeMode(
                                    isCurrentlyDark
                                        ? ThemeMode.light
                                        : ThemeMode.dark,
                                  );
                            },
                          ),
                          SizedBox(width: width < 420 ? 2 : 6),
                          IconButton(
                            key: const ValueKey('portal_settings_button'),
                            tooltip: 'Settings',
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(
                              minWidth: width < 420 ? 36 : 40,
                              minHeight: width < 420 ? 36 : 40,
                            ),
                            icon: const Icon(Icons.settings_outlined, size: 20),
                            onPressed: () => context.go('/settings'),
                          ),
                          SizedBox(width: width < 420 ? 4 : 8),
                          if (width >= 480)
                            OutlinedButton.icon(
                              key: const ValueKey('portal_sign_out_button'),
                              onPressed: () => _confirmLogout(context),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(
                                  color: AppColors.error.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 16),
                              label: const Text('Sign Out'),
                            )
                          else
                            IconButton(
                              key: const ValueKey('portal_sign_out_button'),
                              tooltip: 'Sign Out',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              icon: const Icon(
                                Icons.logout_rounded,
                                size: 20,
                                color: AppColors.error,
                              ),
                              onPressed: () => _confirmLogout(context),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  final String portalTitle;
  final Color portalAccent;
  final List<PortalNavItem> navItems;
  final String currentPath;
  final bool Function(String, String) isItemActive;
  final String userName;
  final String userEmail;
  final String roleLabel;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;

  const _SidebarContent({
    required this.portalTitle,
    required this.portalAccent,
    required this.navItems,
    required this.currentPath,
    required this.isItemActive,
    required this.userName,
    required this.userEmail,
    required this.roleLabel,
    required this.onNavigate,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Row(
            children: [
              const AppLogoWidget(size: 32, textSize: 18),
            ],
          ),
        ),
        Divider(height: 1, color: context.appBorder),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Text(
                  portalTitle.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: context.appTextMuted,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ...navItems.map((item) {
                final active = isItemActive(currentPath, item.route);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    tileColor: active
                        ? portalAccent.withValues(alpha: 0.14)
                        : Colors.transparent,
                    leading: Icon(
                      active ? item.activeIcon : item.icon,
                      size: 20,
                      color: active ? portalAccent : context.appTextSecondary,
                    ),
                    title: Text(
                      item.label,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? portalAccent : context.appTextPrimary,
                      ),
                    ),
                    trailing: item.badgeCount != null && item.badgeCount! > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${item.badgeCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : null,
                    onTap: () => onNavigate(item.route),
                  ),
                );
              }),
            ],
          ),
        ),
        Divider(height: 1, color: context.appBorder),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.appSurfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.appBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: portalAccent,
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.appTextPrimary,
                        ),
                      ),
                      Text(
                        '$roleLabel • $userEmail',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: context.appTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign Out',
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
                  onPressed: onLogout,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  factory StatusBadge.fromStatus(String status) {
    final s = status.toLowerCase();
    Color color = AppColors.info;
    if (s == 'active' || s == 'approved' || s == 'published' || s == 'live') {
      color = AppColors.success;
    } else if (s == 'pending' || s == 'pending_approval' || s == 'scheduled') {
      color = AppColors.warning;
    } else if (s == 'rejected' ||
        s == 'suspended' ||
        s == 'deactivated' ||
        s == 'cancelled') {
      color = AppColors.error;
    } else if (s == 'draft' || s == 'completed') {
      color = AppColors.textLightMuted;
    }
    return StatusBadge(label: status.replaceAll('_', ' ').toUpperCase(), color: color);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: context.appTextMuted),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: context.appTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: context.appTextSecondary,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  Color confirmColor = AppColors.primary,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}
