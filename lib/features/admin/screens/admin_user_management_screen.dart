import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../providers/admin_portal_provider.dart';

class AdminUserManagementScreen extends ConsumerStatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  ConsumerState<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState
    extends ConsumerState<AdminUserManagementScreen> {
  String _search = '';
  String _roleFilter = 'all';
  final Set<String> _busyIds = {};

  static const List<String> _teacherPermissions = [
    'create_classes',
    'upload_papers',
    'manage_attendance',
    'moderate_chat',
  ];

  Future<void> _toggleActivation(AppUserModel target) async {
    final currentUid = ref.read(appUserProvider).value?.uid;
    if (target.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot modify your own privileged account status.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final isCurrentlyActive = target.status == AccountStatus.active ||
        target.status == AccountStatus.approved;
    final nextStatus = isCurrentlyActive
        ? 'deactivated'
        : (target.role == UserRole.teacher ? 'approved' : 'active');

    final confirmed = await showConfirmDialog(
      context,
      title: isCurrentlyActive ? 'Deactivate Account' : 'Activate Account',
      message:
          'Change ${target.name.isNotEmpty ? target.name : target.email} status to ${nextStatus.toUpperCase()}?',
      confirmLabel: isCurrentlyActive ? 'Deactivate' : 'Activate',
      confirmColor: isCurrentlyActive ? AppColors.error : AppColors.primary,
    );
    if (!confirmed) return;

    setState(() => _busyIds.add(target.uid));
    try {
      await ref.read(portalRepositoryProvider).updateUserAccount(
            targetUid: target.uid,
            adminUid: currentUid ?? '',
            status: nextStatus,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated ${target.email} to $nextStatus.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(target.uid));
    }
  }

  Future<void> _showUserDetailsDialog(AppUserModel target) async {
    final selectedPerms = Set<String>.from(target.permissions);
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Text(target.name.isNotEmpty ? target.name : target.email),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DetailRow('UID', target.uid),
                    _DetailRow('Email', target.email),
                    _DetailRow('Role', target.role.label),
                    _DetailRow('Status', target.status.label),
                    _DetailRow(
                      'Created',
                      target.createdAt.toLocal().toString().substring(0, 16),
                    ),
                    if (target.qualification != null)
                      _DetailRow('Qualification', target.qualification!),
                    if (target.experience != null)
                      _DetailRow('Experience', target.experience!),
                    if (target.role == UserRole.teacher) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Teacher Permissions',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ..._teacherPermissions.map((perm) {
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(perm.replaceAll('_', ' ').toUpperCase()),
                          value: selectedPerms.contains(perm),
                          onChanged: (v) {
                            setDialogState(() {
                              if (v == true) {
                                selectedPerms.add(perm);
                              } else {
                                selectedPerms.remove(perm);
                              }
                            });
                          },
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              if (target.role == UserRole.teacher)
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final adminUid = ref.read(appUserProvider).value?.uid ?? '';
                    await ref.read(portalRepositoryProvider).updateUserAccount(
                          targetUid: target.uid,
                          adminUid: adminUid,
                          permissions: selectedPerms.toList(),
                        );
                  },
                  child: const Text('Save Permissions'),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = ref.watch(appUserProvider).value?.uid;
    final usersAsync = ref.watch(adminAllUsersProvider);

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'User Management',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Search users, filter by role, activate/deactivate accounts, and manage teacher permissions',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _search = v.trim()),
                        decoration: const InputDecoration(
                          hintText: 'Search by name or email...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['all', 'student', 'teacher', 'admin'].map((r) {
                    return ChoiceChip(
                      label: Text(r.toUpperCase()),
                      selected: _roleFilter == r,
                      onSelected: (_) => setState(() => _roleFilter = r),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                usersAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (e, _) => EmptyStateCard(
                    icon: Icons.error_outline,
                    title: 'Failed to load users',
                    subtitle: e.toString(),
                  ),
                  data: (users) {
                    final filtered = users.where((u) {
                      if (_roleFilter != 'all' && u.role.value != _roleFilter) {
                        return false;
                      }
                      if (_search.isNotEmpty) {
                        final q = _search.toLowerCase();
                        return u.name.toLowerCase().contains(q) ||
                            u.email.toLowerCase().contains(q);
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return const EmptyStateCard(
                        icon: Icons.people_outline,
                        title: 'No Matching Users',
                        subtitle: 'Try clearing your search or role filter.',
                      );
                    }

                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: context.appBorder),
                        itemBuilder: (ctx, i) {
                          final u = filtered[i];
                          final isSelf = u.uid == currentUid;
                          final isBusy = _busyIds.contains(u.uid);
                          final isActive = u.status == AccountStatus.active ||
                              u.status == AccountStatus.approved;

                          final trailingWidget = isBusy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () =>
                                          _showUserDetailsDialog(u),
                                      child: const Text('Details'),
                                    ),
                                    if (!isSelf)
                                      TextButton(
                                        onPressed: () => _toggleActivation(u),
                                        child: Text(
                                          isActive ? 'Deactivate' : 'Activate',
                                          style: TextStyle(
                                            color: isActive
                                                ? AppColors.error
                                                : AppColors.primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                          final avatar = CircleAvatar(
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.14),
                            child: Text(
                              u.name.isNotEmpty ? u.name[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                          final titleWidget = Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                u.name.isNotEmpty ? u.name : u.email,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              StatusBadge(
                                label: u.role.label.toUpperCase(),
                                color: u.role == UserRole.admin
                                    ? AppColors.interviews
                                    : (u.role == UserRole.teacher
                                          ? AppColors.info
                                          : AppColors.primary),
                              ),
                              StatusBadge.fromStatus(u.status.value),
                            ],
                          );
                          final subtitleText =
                              '${u.email}${isSelf ? " (You)" : ""}';

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth < 600) {
                                return Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          avatar,
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                titleWidget,
                                                const SizedBox(height: 4),
                                                Text(
                                                  subtitleText,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: context
                                                        .appTextSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      trailingWidget,
                                    ],
                                  ),
                                );
                              }
                              return ListTile(
                                leading: avatar,
                                title: titleWidget,
                                subtitle: Text(subtitleText),
                                trailing: trailingWidget,
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: context.appTextMuted, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
