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

class AdminTeacherApprovalsScreen extends ConsumerStatefulWidget {
  const AdminTeacherApprovalsScreen({super.key});

  @override
  ConsumerState<AdminTeacherApprovalsScreen> createState() =>
      _AdminTeacherApprovalsScreenState();
}

class _AdminTeacherApprovalsScreenState
    extends ConsumerState<AdminTeacherApprovalsScreen> {
  String _filterStatus = 'all';
  final Set<String> _processingIds = {};

  Future<void> _performAction(
    TeacherRequestModel req,
    String action,
  ) async {
    String? reason;
    if (action == 'reject' || action == 'suspend') {
      final reasonCtrl = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          title: Text('${action[0].toUpperCase()}${action.substring(1)} Teacher'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Are you sure you want to $action ${req.name.isNotEmpty ? req.name : req.email}?',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Reason (Optional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action.toUpperCase()),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      reason = reasonCtrl.text.trim();
    } else {
      final confirmed = await showConfirmDialog(
        context,
        title:
            '${action[0].toUpperCase()}${action.substring(1)} Teacher Account',
        message:
            'Grant Teacher Dashboard access to ${req.name.isNotEmpty ? req.name : req.email}?',
        confirmLabel: action.toUpperCase(),
        confirmColor: AppColors.primary,
      );
      if (!confirmed) return;
    }

    setState(() => _processingIds.add(req.teacherId));
    try {
      final adminUid = ref.read(appUserProvider).value?.uid ?? '';
      await ref.read(portalRepositoryProvider).reviewTeacher(
            teacherId: req.teacherId,
            adminUid: adminUid,
            action: action,
            reason: reason,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Teacher ${req.name} updated ($action).'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Action failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processingIds.remove(req.teacherId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(adminTeacherRequestsProvider);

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
                  'Teacher Approval Management',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Approve, reject, suspend, or reactivate teacher accounts via trusted backend verification',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 18),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    'all',
                    'pending',
                    'approved',
                    'rejected',
                    'suspended',
                  ].map((s) {
                    return ChoiceChip(
                      label: Text(s.toUpperCase()),
                      selected: _filterStatus == s,
                      onSelected: (_) => setState(() => _filterStatus = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                requestsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (e, _) => EmptyStateCard(
                    icon: Icons.error_outline,
                    title: 'Failed to load teacher requests',
                    subtitle: e.toString(),
                  ),
                  data: (requests) {
                    final filtered = _filterStatus == 'all'
                        ? requests
                        : requests
                            .where((r) => r.status.value == _filterStatus)
                            .toList();

                    if (filtered.isEmpty) {
                      return const EmptyStateCard(
                        icon: Icons.verified_user_outlined,
                        title: 'No Teacher Requests Matching Filter',
                        subtitle:
                            'New teacher registrations appear here automatically for Admin approval.',
                      );
                    }

                    return Column(
                      children: filtered.map((req) {
                        final isBusy = _processingIds.contains(req.teacherId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: AppCard(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final details = Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          req.name.isNotEmpty
                                              ? req.name
                                              : 'Teacher Applicant',
                                          style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        StatusBadge.fromStatus(
                                          req.status.value,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${req.email}${req.phoneNumber.isNotEmpty ? " • ${req.phoneNumber}" : ""} • Requested: ${req.requestedAt.toLocal().toString().substring(0, 16)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: context.appTextSecondary,
                                      ),
                                    ),
                                    if (req.qualification.isNotEmpty ||
                                        req.experience.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Qualification: ${req.qualification.isNotEmpty ? req.qualification : "N/A"} • Experience: ${req.experience.isNotEmpty ? req.experience : "N/A"}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: context.appTextPrimary,
                                        ),
                                      ),
                                    ],
                                    if (req.approvedBy != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Approved by ${req.approvedBy}${req.approvedAt != null ? " on ${req.approvedAt!.toLocal().toString().substring(0, 16)}" : ""}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: context.appTextMuted,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                                final actionWidget = isBusy
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          if (req.status ==
                                                  AccountStatus.pending ||
                                              req.status ==
                                                  AccountStatus.rejected)
                                            ElevatedButton.icon(
                                              onPressed: () =>
                                                  _performAction(req, 'approve'),
                                              icon: const Icon(
                                                Icons.check_circle_outline,
                                                size: 18,
                                              ),
                                              label: const Text('Approve'),
                                            ),
                                          if (req.status ==
                                              AccountStatus.pending)
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _performAction(req, 'reject'),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppColors.error,
                                                side: const BorderSide(
                                                  color: AppColors.error,
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.cancel_outlined,
                                                size: 18,
                                              ),
                                              label: const Text('Reject'),
                                            ),
                                          if (req.status ==
                                              AccountStatus.approved)
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _performAction(req, 'suspend'),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.warning,
                                                side: const BorderSide(
                                                  color: AppColors.warning,
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.pause_circle_outline,
                                                size: 18,
                                              ),
                                              label: const Text('Suspend'),
                                            ),
                                          if (req.status ==
                                              AccountStatus.suspended)
                                            ElevatedButton.icon(
                                              onPressed: () => _performAction(
                                                req,
                                                'reactivate',
                                              ),
                                              icon: const Icon(
                                                Icons.refresh_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Reactivate'),
                                            ),
                                        ],
                                      );
                                if (constraints.maxWidth >= 760) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: details),
                                      const SizedBox(width: 14),
                                      actionWidget,
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    details,
                                    const SizedBox(height: 12),
                                    actionWidget,
                                  ],
                                );
                              },
                            ),
                          ),
                        );
                      }).toList(),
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
