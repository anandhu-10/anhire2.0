import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/role_route_guard.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_logo_widget.dart';

class AccessDeniedScreen extends ConsumerWidget {
  final bool isMissingRoleSetup;

  const AccessDeniedScreen({
    super.key,
    this.isMissingRoleSetup = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appUser = ref.watch(appUserProvider).value;
    final hasValidHome =
        !isMissingRoleSetup && appUser != null && appUser.role.value != 'unknown';

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxCardWidthSmall,
            ),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.appBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogoWidget(size: 44),
                  const SizedBox(height: 24),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isMissingRoleSetup
                          ? Icons.admin_panel_settings_outlined
                          : Icons.gpp_bad_outlined,
                      size: 34,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isMissingRoleSetup
                        ? 'Account Setup Incomplete'
                        : 'Access Denied',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isMissingRoleSetup
                        ? 'Your account does not have a valid role assigned in Firestore yet. Please contact your Administrator or sign out and register a valid Student or Teacher account.'
                        : 'You do not have permission to view this portal or route with your current role (${appUser?.role.label ?? "None"}).',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: context.appTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      if (hasValidHome)
                        ElevatedButton.icon(
                          onPressed: () {
                            context.go(RoleRouteGuard.homeRouteFor(appUser));
                          },
                          icon: const Icon(Icons.home_rounded, size: 18),
                          label: const Text('Go to My Dashboard'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(appUserProvider),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Refresh Account'),
                      ),
                      TextButton.icon(
                        onPressed: () => performSignOut(context, ref),
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                        label: const Text(
                          'Sign Out',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
