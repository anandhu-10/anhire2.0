import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/teacher_provider.dart';

class TeacherDashboardScreen extends ConsumerWidget {
  const TeacherDashboardScreen({super.key});

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  void _showEditProfileDialog(BuildContext context, WidgetRef ref) {
    final appUser = ref.read(appUserProvider).value;
    if (appUser == null) return;

    final nameCtrl = TextEditingController(text: appUser.name);
    final qualCtrl = TextEditingController(text: appUser.qualification ?? '');
    final expCtrl = TextEditingController(text: appUser.experience ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: const Text('Update Teacher Profile'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qualCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Qualification'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: expCtrl,
                    decoration: const InputDecoration(labelText: 'Experience'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref.read(portalRepositoryProvider).updateTeacherProfile(
                    uid: appUser.uid,
                    name: nameCtrl.text,
                    qualification: qualCtrl.text,
                    experience: expCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appUser = ref.watch(appUserProvider).value;
    final subjects = ref.watch(teacherAssignedSubjectsProvider).value ?? [];
    final students = ref.watch(teacherAuthorizedStudentsProvider).value ?? [];
    final classes = ref.watch(teacherClassesProvider).value ?? [];
    final qBank = ref.watch(teacherQuestionBankProvider).value ?? [];

    final now = DateTime.now();
    final liveClasses = classes.where((c) => c.isLive).toList();
    final upcomingClasses = classes.where((c) => c.isScheduled).toList();
    final todaysClasses = classes
        .where(
          (c) =>
              c.scheduledAt.year == now.year &&
              c.scheduledAt.month == now.month &&
              c.scheduledAt.day == now.day &&
              !c.isCancelled,
        )
        .toList();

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
                // Welcome Banner & Teacher Profile
                AppCard(
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Welcome, ${appUser?.name ?? "Teacher"}',
                                style: GoogleFonts.inter(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: context.appTextPrimary,
                                ),
                              ),
                              const StatusBadge(
                                label: 'APPROVED FACULTY',
                                color: AppColors.success,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${appUser?.email ?? ""} • ${appUser?.qualification?.isNotEmpty == true ? appUser!.qualification : "Faculty"} • ${appUser?.experience?.isNotEmpty == true ? appUser!.experience : "Experience not set"}',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showEditProfileDialog(context, ref),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Edit Profile'),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => context.go('/teacher/classes'),
                            icon: const Icon(Icons.video_call_rounded, size: 18),
                            label: const Text('Schedule / Start Class'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // KPI Cards
                ResponsiveGrid(
                  minItemWidth: 210,
                  spacing: 14,
                  children: [
                    AppMetricCard(
                      title: 'Assigned Subjects',
                      value: '${subjects.length}',
                      subtitle: 'Active subjects assigned',
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.primary,
                      onTap: () => context.go('/teacher/subjects'),
                    ),
                    AppMetricCard(
                      title: 'Assigned Students',
                      value: '${students.length}',
                      subtitle: 'Enrolled across your subjects',
                      icon: Icons.groups_rounded,
                      iconColor: AppColors.info,
                      onTap: () => context.go('/teacher/subjects'),
                    ),
                    AppMetricCard(
                      title: "Today's Classes",
                      value: '${todaysClasses.length}',
                      subtitle: '${liveClasses.length} live • ${upcomingClasses.length} scheduled',
                      icon: Icons.today_rounded,
                      iconColor: AppColors.coding,
                      onTap: () => context.go('/teacher/classes'),
                    ),
                    AppMetricCard(
                      title: 'Question Bank Items',
                      value: '${qBank.length}',
                      subtitle: 'Drafts, pending & published',
                      icon: Icons.quiz_outlined,
                      iconColor: AppColors.interviews,
                      onTap: () => context.go('/teacher/question-bank'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Quick Actions
                Text(
                  'Quick Actions',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => context.go('/teacher/classes'),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Create Live Class'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/teacher/question-bank'),
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Upload PDF Question Paper'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/teacher/attendance'),
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Attendance Reports'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/teacher/subjects'),
                      icon: const Icon(Icons.people_outline, size: 18),
                      label: const Text('View My Students'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Currently Live Classes
                if (liveClasses.isNotEmpty) ...[
                  Text(
                    'Currently Live Classes',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: context.appTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...liveClasses.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        borderColor: AppColors.error.withValues(alpha: 0.4),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompact = constraints.maxWidth < 460;
                            final enterBtn = ElevatedButton(
                              onPressed: () =>
                                  context.go('/classroom/${c.classId}'),
                              child: const Text('Enter Classroom'),
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.sensors_rounded,
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            '${c.subjectName} • ${c.activeParticipantsCount}/${c.maxParticipants} participants',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: context.appTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isCompact) enterBtn,
                                  ],
                                ),
                                if (isCompact) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: enterBtn,
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Today's & Upcoming Classes
                Text(
                  "Today's & Upcoming Classes",
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (upcomingClasses.isEmpty)
                  EmptyStateCard(
                    icon: Icons.calendar_today_outlined,
                    title: 'No Scheduled Classes',
                    subtitle:
                        'Schedule a live session for one of your assigned subjects.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/teacher/classes'),
                      child: const Text('Schedule Class'),
                    ),
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: upcomingClasses.take(6).length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: context.appBorder),
                      itemBuilder: (ctx, i) {
                        final c = upcomingClasses[i];
                        return ListTile(
                          leading: const Icon(
                            Icons.video_camera_front_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            c.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${c.subjectName} • ${c.scheduledAt.toLocal().toString().substring(0, 10)} at ${_formatTime(c.scheduledAt)} (${c.duration} min)',
                          ),
                          trailing: ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                await ref
                                    .read(portalRepositoryProvider)
                                    .startLiveClass(c.classId);
                                if (context.mounted) {
                                  context.go('/classroom/${c.classId}');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error starting class: $e'),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: const Text('Start'),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
