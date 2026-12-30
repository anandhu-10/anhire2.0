import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../models/coding_problem_model.dart';
import '../../../providers/resume_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../providers/admin_portal_provider.dart';

class AdminQuestionBankScreen extends ConsumerStatefulWidget {
  const AdminQuestionBankScreen({super.key});

  @override
  ConsumerState<AdminQuestionBankScreen> createState() =>
      _AdminQuestionBankScreenState();
}

class _AdminQuestionBankScreenState
    extends ConsumerState<AdminQuestionBankScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _questionFilter = 'all';
  bool _isUploadingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _uploadAdminPdfPaper(List<SubjectModel> subjects) async {
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a subject first.')),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) return;

    setState(() => _isUploadingPdf = true);
    try {
      final extracted =
          ref.read(pdfServiceProvider).extractTextFromPdfBytes(bytes);
      String? url;
      try {
        url = await ref
            .read(cloudinaryServiceProvider)
            .uploadPdf(bytes: bytes, fileName: file.name);
      } catch (_) {}

      final appUser = ref.read(appUserProvider).value;
      final now = DateTime.now();
      final paper = QuestionPaperModel(
        paperId: '',
        subjectId: subjects.first.subjectId,
        subjectName: subjects.first.subjectName,
        teacherId: appUser?.uid ?? '',
        teacherName: appUser?.name ?? 'Admin',
        title: file.name.replaceAll('.pdf', ''),
        fileName: file.name,
        pdfUrl: url,
        extractedText: extracted,
        status: 'draft', // Never auto-publish extracted content
        createdAt: now,
        updatedAt: now,
      );
      await ref.read(portalRepositoryProvider).saveQuestionPaper(paper);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF uploaded and saved as draft for review.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPdf = false);
    }
  }

  Future<void> _editPaperContent(QuestionPaperModel paper) async {
    final titleCtrl = TextEditingController(text: paper.title);
    final textCtrl = TextEditingController(text: paper.extractedText);
    String status = paper.status;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: const Text('Review & Edit Question Paper'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        DropdownMenuItem(
                          value: 'pending_approval',
                          child: Text('Pending Approval'),
                        ),
                        DropdownMenuItem(
                          value: 'approved',
                          child: Text('Approved'),
                        ),
                        DropdownMenuItem(
                          value: 'published',
                          child: Text('Published'),
                        ),
                        DropdownMenuItem(
                          value: 'rejected',
                          child: Text('Rejected'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => status = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textCtrl,
                      maxLines: 10,
                      decoration: const InputDecoration(
                        labelText: 'Extracted Text',
                        alignLabelWithHint: true,
                      ),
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
                  await ref.read(portalRepositoryProvider).saveQuestionPaper(
                        QuestionPaperModel(
                          paperId: paper.paperId,
                          subjectId: paper.subjectId,
                          subjectName: paper.subjectName,
                          teacherId: paper.teacherId,
                          teacherName: paper.teacherName,
                          title: titleCtrl.text.trim(),
                          fileName: paper.fileName,
                          pdfUrl: paper.pdfUrl,
                          extractedText: textCtrl.text.trim(),
                          status: status,
                          createdAt: paper.createdAt,
                          updatedAt: DateTime.now(),
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _reviewQuestion(String questionId, String status) async {
    try {
      final adminUid = ref.read(appUserProvider).value?.uid ?? '';
      await ref.read(portalRepositoryProvider).reviewQuestionBankItem(
            questionId: questionId,
            adminUid: adminUid,
            status: status,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Question updated to $status.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _addCodingProblemDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final sampleInCtrl = TextEditingController();
    final sampleOutCtrl = TextEditingController();
    String difficulty = 'medium';
    String category = 'arrays';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: const Text('Add Coding Problem'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: difficulty,
                            decoration: const InputDecoration(
                              labelText: 'Difficulty',
                            ),
                            items: const [
                              DropdownMenuItem(value: 'easy', child: Text('Easy')),
                              DropdownMenuItem(
                                value: 'medium',
                                child: Text('Medium'),
                              ),
                              DropdownMenuItem(value: 'hard', child: Text('Hard')),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setDialogState(() => difficulty = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: category,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'arrays',
                                child: Text('Arrays'),
                              ),
                              DropdownMenuItem(
                                value: 'strings',
                                child: Text('Strings'),
                              ),
                              DropdownMenuItem(
                                value: 'dynamic programming',
                                child: Text('Dynamic Programming'),
                              ),
                              DropdownMenuItem(
                                value: 'graphs',
                                child: Text('Graphs'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialogState(() => category = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Problem Description',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: sampleInCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sample Input',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: sampleOutCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sample Output',
                      ),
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
                  if (titleCtrl.text.trim().isEmpty) return;
                  final docRef = FirebaseFirestore.instance
                      .collection('coding_problems')
                      .doc();
                  final model = CodingProblemModel(
                    id: docRef.id,
                    title: titleCtrl.text.trim(),
                    difficulty: difficulty,
                    category: category,
                    description: descCtrl.text.trim(),
                    constraints: const ['1 <= N <= 10^5'],
                    sampleInput: sampleInCtrl.text.trim(),
                    sampleOutput: sampleOutCtrl.text.trim(),
                    testCases: [
                      TestCase(
                        input: sampleInCtrl.text.trim(),
                        output: sampleOutCtrl.text.trim(),
                      ),
                    ],
                    starterCode: const {
                      'python': 'def solve():\n    pass\n\nif __name__ == "__main__":\n    solve()',
                      'java': 'import java.util.*;\npublic class Main {\n    public static void main(String[] args) {\n        \n    }\n}',
                    },
                    timeLimit: 5,
                    memoryLimit: 256,
                  );
                  await docRef.set(model.toMap());
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Problem'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(adminSubjectsProvider).value ?? [];
    final papers = ref.watch(adminQuestionPapersProvider).value ?? [];
    final questions = ref.watch(adminQuestionBankProvider).value ?? [];
    final aptitudeProblems =
        ref.watch(adminAptitudeProblemsProvider).value ?? [];
    final codingProblems = ref.watch(adminCodingProblemsProvider).value ?? [];

    final filteredQuestions = _questionFilter == 'all'
        ? questions
        : questions.where((q) => q.status == _questionFilter).toList();

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question Bank, Papers & Tests',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Approve teacher-submitted questions, manage PDF papers, aptitude tests, and coding problems',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: context.appTextSecondary,
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(text: 'Question Bank (${questions.length})'),
                    Tab(text: 'PDF Papers (${papers.length})'),
                    Tab(text: 'Aptitude (${aptitudeProblems.length})'),
                    Tab(text: 'Coding (${codingProblems.length})'),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: Question Bank Review & Publishing
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              'all',
                              'pending_approval',
                              'approved',
                              'published',
                              'rejected',
                              'draft',
                            ].map((s) {
                              return ChoiceChip(
                                label: Text(
                                  s.replaceAll('_', ' ').toUpperCase(),
                                ),
                                selected: _questionFilter == s,
                                onSelected: (_) =>
                                    setState(() => _questionFilter = s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Expanded(
                            child: filteredQuestions.isEmpty
                                ? const EmptyStateCard(
                                    icon: Icons.quiz_outlined,
                                    title: 'No Questions Found',
                                    subtitle:
                                        'Teacher-submitted questions will appear here for Admin approval and publishing.',
                                  )
                                : ListView.separated(
                                    itemCount: filteredQuestions.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (ctx, i) {
                                      final q = filteredQuestions[i];
                                      return AppCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    q.question,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                StatusBadge.fromStatus(
                                                  q.status,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${q.subjectName} • By ${q.teacherName} • ${q.marks} marks',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: context.appTextSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                if (q.status != 'approved' &&
                                                    q.status != 'published')
                                                  OutlinedButton(
                                                    onPressed: () =>
                                                        _reviewQuestion(
                                                      q.questionId,
                                                      'approved',
                                                    ),
                                                    child:
                                                        const Text('Approve'),
                                                  ),
                                                if (q.status != 'published')
                                                  ElevatedButton(
                                                    onPressed: () =>
                                                        _reviewQuestion(
                                                      q.questionId,
                                                      'published',
                                                    ),
                                                    child:
                                                        const Text('Publish'),
                                                  )
                                                else
                                                  OutlinedButton(
                                                    onPressed: () =>
                                                        _reviewQuestion(
                                                      q.questionId,
                                                      'approved',
                                                    ),
                                                    child: const Text(
                                                      'Unpublish',
                                                    ),
                                                  ),
                                                if (q.status != 'rejected')
                                                  TextButton(
                                                    onPressed: () =>
                                                        _reviewQuestion(
                                                      q.questionId,
                                                      'rejected',
                                                    ),
                                                    child: const Text(
                                                      'Reject',
                                                      style: TextStyle(
                                                        color: AppColors.error,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),

                      // TAB 2: PDF Question Papers
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isUploadingPdf
                                ? null
                                : () => _uploadAdminPdfPaper(subjects),
                            icon: const Icon(Icons.upload_file_rounded, size: 18),
                            label: Text(
                              _isUploadingPdf
                                  ? 'Uploading...'
                                  : 'Upload PDF Question Paper',
                            ),
                          ),
                          const SizedBox(height: 14),
                          Expanded(
                            child: papers.isEmpty
                                ? const EmptyStateCard(
                                    icon: Icons.picture_as_pdf_outlined,
                                    title: 'No Question Papers',
                                    subtitle:
                                        'Upload a PDF or review teacher-submitted question papers here.',
                                  )
                                : ListView.separated(
                                    itemCount: papers.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (ctx, i) {
                                      final p = papers[i];
                                      return AppCard(
                                        child: LayoutBuilder(
                                          builder: (context, constraints) {
                                            final isCompact =
                                                constraints.maxWidth < 500;
                                            final manageBtn = OutlinedButton(
                                              onPressed: () =>
                                                  _editPaperContent(p),
                                              child: const Text(
                                                'Manage / Review',
                                              ),
                                            );
                                            return Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .picture_as_pdf_outlined,
                                                      color: AppColors.primary,
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Wrap(
                                                            spacing: 8,
                                                            runSpacing: 4,
                                                            children: [
                                                              Text(
                                                                p.title,
                                                                style:
                                                                    const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                              StatusBadge
                                                                  .fromStatus(
                                                                p.status,
                                                              ),
                                                            ],
                                                          ),
                                                          Text(
                                                            '${p.subjectName} • By ${p.teacherName} • ${p.extractedText.length} chars',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              color: context
                                                                  .appTextSecondary,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    if (!isCompact) ...[
                                                      const SizedBox(width: 10),
                                                      manageBtn,
                                                    ],
                                                  ],
                                                ),
                                                if (isCompact) ...[
                                                  const SizedBox(height: 10),
                                                  manageBtn,
                                                ],
                                              ],
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),

                      // TAB 3: Aptitude Tests Management
                      SingleChildScrollView(
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aptitude Test Bank (${aptitudeProblems.length} questions)',
                                style: GoogleFonts.inter(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Use the Aptitude Question Importer to add questions manually, batch-parse with AI, or import CSV banks.',
                                style: TextStyle(
                                  color: context.appTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () => context.go('/admin/importer'),
                                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                                label: const Text('Open Aptitude Importer'),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // TAB 4: Coding Questions Management
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _addCodingProblemDialog,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Coding Problem'),
                          ),
                          const SizedBox(height: 14),
                          Expanded(
                            child: codingProblems.isEmpty
                                ? const EmptyStateCard(
                                    icon: Icons.terminal_rounded,
                                    title: 'No Coding Problems in Firestore',
                                    subtitle:
                                        'Add coding challenges here for Python & Java practice.',
                                  )
                                : ListView.separated(
                                    itemCount: codingProblems.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (ctx, i) {
                                      final cp = codingProblems[i];
                                      return AppCard(
                                        child: ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(
                                            cp.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${cp.category} • ${cp.difficulty} • ${cp.testCases.length} test cases',
                                          ),
                                          trailing: StatusBadge(
                                            label: cp.difficulty.toUpperCase(),
                                            color: cp.difficulty == 'hard'
                                                ? AppColors.error
                                                : (cp.difficulty == 'medium'
                                                      ? AppColors.warning
                                                      : AppColors.success),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ],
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
