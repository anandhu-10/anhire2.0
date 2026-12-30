import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/app_user_model.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../widgets/app_components.dart';
import '../providers/admin_portal_provider.dart';

class AdminSubjectsScreen extends ConsumerStatefulWidget {
  const AdminSubjectsScreen({super.key});

  @override
  ConsumerState<AdminSubjectsScreen> createState() =>
      _AdminSubjectsScreenState();
}

class _AdminSubjectsScreenState extends ConsumerState<AdminSubjectsScreen> {
  Future<void> _openSubjectEditor({
    SubjectModel? existing,
    required List<AppUserModel> approvedTeachers,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.subjectName ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final selectedTeachers = Set<String>.from(existing?.teacherIds ?? []);
    bool isActive = existing?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Text(existing == null ? 'Create Subject' : 'Edit Subject'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Code (e.g. CS301)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Subject Active'),
                      value: isActive,
                      onChanged: (v) => setDialogState(() => isActive = v),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Assign Approved Teachers',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (approvedTeachers.isEmpty)
                      Text(
                        'No approved teachers available yet.',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.appTextMuted,
                        ),
                      )
                    else
                      ...approvedTeachers.map((t) {
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${t.name} (${t.email})'),
                          value: selectedTeachers.contains(t.uid),
                          onChanged: (v) {
                            setDialogState(() {
                              if (v == true) {
                                selectedTeachers.add(t.uid);
                              } else {
                                selectedTeachers.remove(t.uid);
                              }
                            });
                          },
                        );
                      }),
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
                  if (nameCtrl.text.trim().isEmpty) return;
                  final subj = SubjectModel(
                    subjectId: existing?.subjectId ?? '',
                    subjectName: nameCtrl.text.trim(),
                    code: codeCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    teacherIds: selectedTeachers.toList(),
                    isActive: isActive,
                    createdAt: existing?.createdAt ?? DateTime.now(),
                  );
                  await ref.read(portalRepositoryProvider).saveSubject(subj);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(existing == null ? 'Create' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openEnrollmentDialog({
    required SubjectModel subject,
    required List<AppUserModel> allStudents,
    required List<EnrollmentModel> currentEnrollments,
  }) async {
    final enrolledIds = currentEnrollments
        .where(
          (e) => e.subjectId == subject.subjectId && e.status == 'active',
        )
        .map((e) => e.studentId)
        .toSet();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Text('Enrollments — ${subject.subjectName}'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480, maxHeight: 420),
              child: SizedBox(
                width: double.maxFinite,
                height: 360,
                child: allStudents.isEmpty
                  ? const Center(child: Text('No registered students found.'))
                  : ListView.builder(
                      itemCount: allStudents.length,
                      itemBuilder: (_, i) {
                        final st = allStudents[i];
                        final isEnrolled = enrolledIds.contains(st.uid);
                        return CheckboxListTile(
                          title: Text(st.name.isNotEmpty ? st.name : st.email),
                          subtitle: Text(st.email),
                          value: isEnrolled,
                          onChanged: (v) async {
                            final repo = ref.read(portalRepositoryProvider);
                            if (v == true) {
                              await repo.enrollStudent(
                                studentId: st.uid,
                                subjectId: subject.subjectId,
                              );
                              setDialogState(() => enrolledIds.add(st.uid));
                            } else {
                              await repo.removeEnrollment(
                                studentId: st.uid,
                                subjectId: subject.subjectId,
                              );
                              setDialogState(() => enrolledIds.remove(st.uid));
                            }
                          },
                        );
                      },
                    ),
            ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminAllUsersProvider).value ?? [];
    final subjectsAsync = ref.watch(adminSubjectsProvider);
    final enrollments = ref.watch(adminEnrollmentsProvider).value ?? [];

    final approvedTeachers =
        users.where((u) => u.isTeacherApproved).toList();
    final students = users
        .where((u) => u.role == UserRole.student && u.status == AccountStatus.active)
        .toList();
    final userNameById = <String, String>{
      for (final u in users) u.uid: u.name.isNotEmpty ? u.name : u.email,
    };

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
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subject & Assignment Management',
                          style: GoogleFonts.inter(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: context.appTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Create subjects, assign approved teachers, and manage student enrollments',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openSubjectEditor(
                        approvedTeachers: approvedTeachers,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Create Subject'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                subjectsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (e, _) => EmptyStateCard(
                    icon: Icons.error_outline,
                    title: 'Failed to load subjects',
                    subtitle: e.toString(),
                  ),
                  data: (subjects) {
                    if (subjects.isEmpty) {
                      return EmptyStateCard(
                        icon: Icons.menu_book_outlined,
                        title: 'No Subjects Created Yet',
                        subtitle:
                            'Create subjects and assign approved teachers and students.',
                        action: ElevatedButton.icon(
                          onPressed: () => _openSubjectEditor(
                            approvedTeachers: approvedTeachers,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Create First Subject'),
                        ),
                      );
                    }

                    return Column(
                      children: subjects.map((subj) {
                        final teacherNames = subj.teacherIds
                            .map((id) => userNameById[id] ?? id)
                            .join(', ');
                        final enrolledCount = enrollments
                            .where(
                              (e) =>
                                  e.subjectId == subj.subjectId &&
                                  e.status == 'active',
                            )
                            .length;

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
                                          subj.subjectName,
                                          style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (subj.code.isNotEmpty)
                                          StatusBadge(
                                            label: subj.code,
                                            color: AppColors.info,
                                          ),
                                        StatusBadge(
                                          label: subj.isActive
                                              ? 'ACTIVE'
                                              : 'INACTIVE',
                                          color: subj.isActive
                                              ? AppColors.success
                                              : AppColors.error,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subj.description.isNotEmpty
                                          ? subj.description
                                          : 'No description',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: context.appTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Teachers: ${teacherNames.isNotEmpty ? teacherNames : "Unassigned"} • Enrolled Students: $enrolledCount',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: context.appTextPrimary,
                                      ),
                                    ),
                                  ],
                                );
                                final actions = Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () => _openEnrollmentDialog(
                                        subject: subj,
                                        allStudents: students,
                                        currentEnrollments: enrollments,
                                      ),
                                      icon: const Icon(
                                        Icons.group_add_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Enroll Students'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () => _openSubjectEditor(
                                        existing: subj,
                                        approvedTeachers: approvedTeachers,
                                      ),
                                      child: const Text('Edit / Assign'),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        final ok = await showConfirmDialog(
                                          context,
                                          title: 'Delete Subject',
                                          message:
                                              'Delete "${subj.subjectName}" permanently?',
                                          confirmLabel: 'Delete',
                                          confirmColor: AppColors.error,
                                        );
                                        if (ok) {
                                          await ref
                                              .read(portalRepositoryProvider)
                                              .deleteSubject(subj.subjectId);
                                        }
                                      },
                                      child: const Text(
                                        'Delete',
                                        style:
                                            TextStyle(color: AppColors.error),
                                      ),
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
                                      actions,
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    details,
                                    const SizedBox(height: 12),
                                    actions,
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
