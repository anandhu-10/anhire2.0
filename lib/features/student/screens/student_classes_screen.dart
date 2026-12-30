import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/student_portal_provider.dart';

class StudentClassesScreen extends ConsumerWidget {
  const StudentClassesScreen({super.key});

  String _formatDateTime(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $h:$m $ampm';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(enrolledSubjectsProvider);
    final classesAsync = ref.watch(studentClassesProvider);
    final publishedQuestionsAsync =
        ref.watch(studentPublishedQuestionsProvider);

    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 14 : 22,
          vertical: isMobile ? 16 : 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Subjects & Live Classes',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Join currently live sessions, view upcoming schedules, and review subject question banks',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 22),

                // Live & Upcoming Classes
                classesAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  ),
                  error: (err, _) => EmptyStateCard(
                    icon: Icons.error_outline,
                    title: 'Could not load classes',
                    subtitle: err.toString(),
                  ),
                  data: (classes) {
                    final liveClasses =
                        classes.where((c) => c.isLive).toList();
                    final upcomingClasses =
                        classes.where((c) => c.isScheduled).toList();
                    final completedClasses =
                        classes.where((c) => c.isCompleted).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (liveClasses.isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.sensors_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Currently Live Classes (${liveClasses.length})',
                                  style: GoogleFonts.inter(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: context.appTextPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...liveClasses.map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _StudentClassCard(
                                session: c,
                                dateLabel: _formatDateTime(c.scheduledAt),
                                onJoin: () =>
                                    context.go('/classroom/${c.classId}'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        Text(
                          'Upcoming Classes (${upcomingClasses.length})',
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (upcomingClasses.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.event_note_outlined,
                            title: 'No Upcoming Classes',
                            subtitle:
                                'Scheduled sessions for your enrolled subjects will appear here.',
                          )
                        else
                          ...upcomingClasses.map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _StudentClassCard(
                                session: c,
                                dateLabel: _formatDateTime(c.scheduledAt),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),

                        // Enrolled Subjects Section
                        Text(
                          'Enrolled Subjects',
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        subjectsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (subjects) {
                            if (subjects.isEmpty) {
                              return const EmptyStateCard(
                                icon: Icons.menu_book_outlined,
                                title: 'No Enrolled Subjects Yet',
                                subtitle:
                                    'Ask your Administrator to enroll you in subjects to access live classes and study materials.',
                              );
                            }

                            final allPublished =
                                publishedQuestionsAsync.value ?? [];

                            return ResponsiveGrid(
                              minItemWidth: 320,
                              spacing: 14,
                              children: subjects.map((subject) {
                                final subjectClasses = classes
                                    .where(
                                      (c) => c.subjectId == subject.subjectId,
                                    )
                                    .toList();
                                final teacherNames = subjectClasses
                                    .map((c) => c.teacherName)
                                    .where((n) => n.isNotEmpty)
                                    .toSet()
                                    .join(', ');
                                final qCount = allPublished
                                    .where(
                                      (q) => q.subjectId == subject.subjectId,
                                    )
                                    .length;

                                return AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Icon(
                                              Icons.book_outlined,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  subject.subjectName,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        context.appTextPrimary,
                                                  ),
                                                ),
                                                if (subject.code.isNotEmpty)
                                                  Text(
                                                    subject.code,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          context.appTextMuted,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        subject.description.isNotEmpty
                                            ? subject.description
                                            : 'Core curriculum subject',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: context.appTextSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Teacher: ${teacherNames.isNotEmpty ? teacherNames : "${subject.teacherIds.length} assigned"}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: context.appTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '$qCount published questions',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: context.appTextMuted,
                                            ),
                                          ),
                                          if (qCount > 0)
                                            TextButton(
                                              onPressed: () =>
                                                  _showPublishedQuestionsModal(
                                                context,
                                                subject,
                                                allPublished
                                                    .where(
                                                      (q) =>
                                                          q.subjectId ==
                                                          subject.subjectId,
                                                    )
                                                    .toList(),
                                              ),
                                              child: const Text(
                                                'Practice Q-Bank',
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),

                        if (completedClasses.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            'Completed Classes (${completedClasses.length})',
                            style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: context.appTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...completedClasses.take(5).map(
                                (c) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _StudentClassCard(
                                    session: c,
                                    dateLabel: _formatDateTime(c.scheduledAt),
                                  ),
                                ),
                              ),
                        ],
                      ],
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

  void _showPublishedQuestionsModal(
    BuildContext context,
    SubjectModel subject,
    List<QuestionBankItemModel> questions,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text('${subject.subjectName} — Question Bank'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 440),
          child: SizedBox(
            width: double.maxFinite,
            height: 400,
          child: ListView.separated(
            itemCount: questions.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, idx) {
              final q = questions[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Q${idx + 1}. ${q.question} (${q.marks} marks)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    ...List.generate(q.options.length, (oIdx) {
                      final isCorrect = oIdx == q.correctAnswer;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '${String.fromCharCode(65 + oIdx)}) ${q.options[oIdx]}${isCorrect ? " ✓" : ""}',
                          style: TextStyle(
                            color: isCorrect ? AppColors.success : null,
                            fontWeight: isCorrect ? FontWeight.w600 : null,
                          ),
                        ),
                      );
                    }),
                    if (q.explanation.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Explanation: ${q.explanation}',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _StudentClassCard extends StatelessWidget {
  final ClassSessionModel session;
  final String dateLabel;
  final VoidCallback? onJoin;

  const _StudentClassCard({
    required this.session,
    required this.dateLabel,
    this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final joinButton = (session.isLive && onJoin != null)
        ? ElevatedButton.icon(
            onPressed: session.isFull ? null : onJoin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
            ),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: Text(session.isFull ? 'Class Full' : 'Join Live'),
          )
        : null;

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              session.title,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.appTextPrimary,
              ),
            ),
            StatusBadge.fromStatus(session.status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${session.subjectName.isNotEmpty ? session.subjectName : "Subject"} • Teacher: ${session.teacherName.isNotEmpty ? session.teacherName : "Faculty"}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: context.appTextSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$dateLabel • ${session.duration} mins • Capacity: ${session.activeParticipantsCount}/${session.maxParticipants}',
          style: TextStyle(fontSize: 12, color: context.appTextMuted),
        ),
        if (session.description.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            session.description,
            style: TextStyle(
              fontSize: 12.5,
              color: context.appTextSecondary,
            ),
          ),
        ],
      ],
    );

    return AppCard(
      borderColor: session.isLive ? AppColors.error.withValues(alpha: 0.45) : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 480;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (session.isLive
                              ? AppColors.error
                              : AppColors.primary)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      session.isLive
                          ? Icons.videocam_rounded
                          : Icons.calendar_today_rounded,
                      color: session.isLive
                          ? AppColors.error
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: infoColumn),
                  if (!isCompact && joinButton != null) ...[
                    const SizedBox(width: 12),
                    joinButton,
                  ],
                ],
              ),
              if (isCompact && joinButton != null) ...[
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: joinButton),
              ],
            ],
          );
        },
      ),
    );
  }
}
