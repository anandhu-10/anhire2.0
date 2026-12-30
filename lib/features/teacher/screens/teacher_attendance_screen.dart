import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../widgets/app_components.dart';
import '../../../widgets/responsive_grid.dart';
import '../providers/teacher_provider.dart';

class TeacherAttendanceScreen extends ConsumerStatefulWidget {
  const TeacherAttendanceScreen({super.key});

  @override
  ConsumerState<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState
    extends ConsumerState<TeacherAttendanceScreen> {
  String? _selectedClassId;
  String? _selectedSubjectId;

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final rem = seconds % 60;
    if (mins == 0) return '${rem}s';
    return '${mins}m ${rem}s';
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(teacherAssignedSubjectsProvider).value ?? [];
    final classes = ref.watch(teacherClassesProvider).value ?? [];
    final enrollments =
        ref.watch(teacherAuthorizedEnrollmentsProvider).value ?? [];
    final students = ref.watch(teacherAuthorizedStudentsProvider).value ?? [];
    final attendance = ref.watch(teacherAttendanceProvider).value ?? [];

    final filteredClasses = _selectedSubjectId == null
        ? classes
        : classes.where((c) => c.subjectId == _selectedSubjectId).toList();

    final ClassSessionModel? selectedClass = filteredClasses.isEmpty
        ? null
        : filteredClasses.firstWhere(
            (c) => c.classId == _selectedClassId,
            orElse: () => filteredClasses.first,
          );

    final classAttendance = selectedClass == null
        ? <AttendanceModel>[]
        : attendance
            .where((a) => a.classId == selectedClass.classId)
            .toList();

    final presentStudentIds =
        classAttendance.map((a) => a.studentId).toSet();

    final enrolledInClassSubject = selectedClass == null
        ? <String>{}
        : enrollments
            .where((e) => e.subjectId == selectedClass.subjectId)
            .map((e) => e.studentId)
            .toSet();

    final absentStudents = students
        .where(
          (s) =>
              enrolledInClassSubject.contains(s.uid) &&
              !presentStudentIds.contains(s.uid),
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
                Text(
                  'Attendance & Subject Reports',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Inspect joined & absent students, join/leave durations, and subject-wise attendance summaries',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Subject-wise Summary Cards
                if (subjects.isNotEmpty) ...[
                  Text(
                    'Subject-Wise Attendance Summary',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ResponsiveGrid(
                    minItemWidth: 230,
                    spacing: 12,
                    children: subjects.map((subj) {
                      final subjClasses = classes
                          .where(
                            (c) =>
                                c.subjectId == subj.subjectId && !c.isCancelled,
                          )
                          .toList();
                      final subjEnrollCount = enrollments
                          .where((e) => e.subjectId == subj.subjectId)
                          .length;
                      final subjAttendance = attendance
                          .where((a) => a.subjectId == subj.subjectId)
                          .toList();
                      final expectedTotal =
                          subjClasses.length * subjEnrollCount;
                      final pct = expectedTotal > 0
                          ? ((subjAttendance.length / expectedTotal) * 100)
                              .clamp(0, 100)
                              .round()
                          : 0;
                      return AppMetricCard(
                        title: subj.subjectName,
                        value: '$pct%',
                        subtitle:
                            '${subjAttendance.length} check-ins • ${subjClasses.length} classes',
                        icon: Icons.assessment_outlined,
                        iconColor: AppColors.primary,
                        onTap: () => setState(
                          () => _selectedSubjectId = subj.subjectId,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                ],

                // Filters
                LayoutBuilder(
                  builder: (context, constraints) {
                    final subjectDropdown = DropdownButtonFormField<String?>(
                      value: _selectedSubjectId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filter by Subject',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'All Assigned Subjects',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...subjects.map(
                          (s) => DropdownMenuItem<String?>(
                            value: s.subjectId,
                            child: Text(
                              s.subjectName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() {
                        _selectedSubjectId = v;
                        _selectedClassId = null;
                      }),
                    );

                    final classDropdown = DropdownButtonFormField<String?>(
                      value: selectedClass?.classId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Class Session',
                      ),
                      items: filteredClasses
                          .map(
                            (c) => DropdownMenuItem<String?>(
                              value: c.classId,
                              child: Text(
                                '${c.title} (${c.status})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedClassId = v),
                    );

                    if (constraints.maxWidth < 560) {
                      return Column(
                        children: [
                          subjectDropdown,
                          const SizedBox(height: 12),
                          classDropdown,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: subjectDropdown),
                        const SizedBox(width: 12),
                        Expanded(child: classDropdown),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),

                if (selectedClass == null)
                  const EmptyStateCard(
                    icon: Icons.fact_check_outlined,
                    title: 'No Class Selected',
                    subtitle:
                        'Schedule and run a class session to inspect student attendance details.',
                  )
                else ...[
                  // Joined Students
                  Text(
                    'Joined Students (${classAttendance.length})',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (classAttendance.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.person_off_outlined,
                      title: 'No Joined Students',
                      subtitle:
                          'No students have joined this class session yet.',
                    )
                  else
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: classAttendance.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: context.appBorder),
                        itemBuilder: (ctx, i) {
                          final a = classAttendance[i];
                          return ListTile(
                            leading: const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                            ),
                            title: Text(
                              a.studentName.isNotEmpty
                                  ? a.studentName
                                  : a.studentId,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Joined: ${a.joinedAt.toLocal().toString().substring(11, 19)}'
                              '${a.leftAt != null ? " • Left: ${a.leftAt!.toLocal().toString().substring(11, 19)}" : " • Active in room"}',
                            ),
                            trailing: StatusBadge(
                              label: _formatDuration(a.duration),
                              color: AppColors.primary,
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 20),

                  // Absent Students
                  Text(
                    'Absent Students (${absentStudents.length})',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (absentStudents.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.celebration_outlined,
                      title: 'Zero Absentees',
                      subtitle:
                          'All enrolled students for this subject attended (or none enrolled yet).',
                    )
                  else
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: absentStudents.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: context.appBorder),
                        itemBuilder: (ctx, i) {
                          final s = absentStudents[i];
                          return ListTile(
                            leading: const Icon(
                              Icons.cancel_outlined,
                              color: AppColors.error,
                            ),
                            title: Text(
                              s.name.isNotEmpty ? s.name : s.email,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(s.email),
                            trailing: const StatusBadge(
                              label: 'ABSENT',
                              color: AppColors.error,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
