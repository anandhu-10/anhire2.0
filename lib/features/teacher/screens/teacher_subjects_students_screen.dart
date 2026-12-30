import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../models/profile_model.dart';
import '../../../widgets/app_components.dart';
import '../providers/teacher_provider.dart';

class TeacherSubjectsStudentsScreen extends ConsumerStatefulWidget {
  const TeacherSubjectsStudentsScreen({super.key});

  @override
  ConsumerState<TeacherSubjectsStudentsScreen> createState() =>
      _TeacherSubjectsStudentsScreenState();
}

class _TeacherSubjectsStudentsScreenState
    extends ConsumerState<TeacherSubjectsStudentsScreen> {
  String? _selectedSubjectId;
  String _search = '';

  void _showStudentProfileDialog(
    BuildContext context,
    AppUserModel student,
    ProfileModel? profile,
    List<SubjectModel> enrolledInTeacherSubjects,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(student.name.isNotEmpty ? student.name : 'Student Profile'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileRow('Email', student.email),
                  _ProfileRow('Account Status', student.status.label),
                  _ProfileRow('Branch', profile?.branch ?? 'Not set'),
                  _ProfileRow('Semester', profile?.targetSemester ?? 'Not set'),
                  _ProfileRow('Preferred Role', profile?.preferredRole ?? 'Not set'),
                  _ProfileRow(
                    'CGPA',
                    profile?.cgpa != null ? '${profile!.cgpa}' : 'Not provided',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Enrolled Subjects (Assigned to You)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.appTextMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: enrolledInTeacherSubjects
                        .map((s) => Chip(label: Text(s.subjectName)))
                        .toList(),
                  ),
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(teacherAssignedSubjectsProvider);
    final enrollmentsAsync = ref.watch(teacherAuthorizedEnrollmentsProvider);
    final studentsAsync = ref.watch(teacherAuthorizedStudentsProvider);
    final profiles = ref.watch(teacherAllStudentProfilesProvider).value ?? [];

    final subjects = subjectsAsync.value ?? [];
    final enrollments = enrollmentsAsync.value ?? [];
    final students = studentsAsync.value ?? [];

    final profileByUid = <String, ProfileModel>{
      for (final p in profiles) p.uid: p,
    };

    final filteredStudents = students.where((s) {
      if (_selectedSubjectId != null) {
        final enrolledInSelected = enrollments.any(
          (e) => e.studentId == s.uid && e.subjectId == _selectedSubjectId,
        );
        if (!enrolledInSelected) return false;
      }
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return s.name.toLowerCase().contains(q) ||
            s.email.toLowerCase().contains(q);
      }
      return true;
    }).toList();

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
                  'My Subjects & Students',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'View your assigned subjects and authorized students enrolled in them',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Assigned Subjects Filter Cards
                if (subjectsAsync.isLoading)
                  const LinearProgressIndicator()
                else if (subjects.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.menu_book_outlined,
                    title: 'No Assigned Subjects',
                    subtitle:
                        'An Administrator must assign subjects to you before you can manage students or schedule classes.',
                  )
                else ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ChoiceChip(
                        label: Text('All Subjects (${students.length})'),
                        selected: _selectedSubjectId == null,
                        onSelected: (_) =>
                            setState(() => _selectedSubjectId = null),
                      ),
                      ...subjects.map((subj) {
                        final count = enrollments
                            .where((e) => e.subjectId == subj.subjectId)
                            .length;
                        return ChoiceChip(
                          label: Text('${subj.subjectName} ($count)'),
                          selected: _selectedSubjectId == subj.subjectId,
                          onSelected: (_) => setState(
                            () => _selectedSubjectId = subj.subjectId,
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Search Bar
                  TextField(
                    onChanged: (v) => setState(() => _search = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search authorized students by name or email...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Students List
                  if (filteredStudents.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.people_outline,
                      title: 'No Enrolled Students Found',
                      subtitle:
                          'Students enrolled in your selected subject(s) will appear here.',
                    )
                  else
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredStudents.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: context.appBorder),
                        itemBuilder: (ctx, i) {
                          final st = filteredStudents[i];
                          final prof = profileByUid[st.uid];
                          final stSubjectIds = enrollments
                              .where((e) => e.studentId == st.uid)
                              .map((e) => e.subjectId)
                              .toSet();
                          final stSubjects = subjects
                              .where((s) => stSubjectIds.contains(s.subjectId))
                              .toList();

                          final viewBtn = OutlinedButton(
                            onPressed: () => _showStudentProfileDialog(
                              context,
                              st,
                              prof,
                              stSubjects,
                            ),
                            child: const Text('View Profile'),
                          );
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth < 480) {
                                return Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: AppColors.primary
                                                .withValues(alpha: 0.14),
                                            child: Text(
                                              st.name.isNotEmpty
                                                  ? st.name[0].toUpperCase()
                                                  : 'S',
                                              style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  st.name.isNotEmpty
                                                      ? st.name
                                                      : st.email,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                Text(
                                                  '${st.email} • ${prof?.branch ?? "Branch N/A"} • Subjects: ${stSubjects.map((s) => s.subjectName).join(", ")}',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color:
                                                        context.appTextSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      viewBtn,
                                    ],
                                  ),
                                );
                              }
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      AppColors.primary.withValues(alpha: 0.14),
                                  child: Text(
                                    st.name.isNotEmpty
                                        ? st.name[0].toUpperCase()
                                        : 'S',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  st.name.isNotEmpty ? st.name : st.email,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${st.email} • ${prof?.branch ?? "Branch N/A"} • Subjects: ${stSubjects.map((s) => s.subjectName).join(", ")}',
                                ),
                                trailing: viewBtn,
                              );
                            },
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

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileRow(this.label, this.value);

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
