import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/portal_models.dart';
import '../../../core/repositories/portal_repository.dart';
import '../../../core/widgets/portal_scaffold.dart';
import '../../../providers/resume_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/app_components.dart';
import '../providers/teacher_provider.dart';

class TeacherQuestionBankScreen extends ConsumerStatefulWidget {
  const TeacherQuestionBankScreen({super.key});

  @override
  ConsumerState<TeacherQuestionBankScreen> createState() =>
      _TeacherQuestionBankScreenState();
}

class _TeacherQuestionBankScreenState
    extends ConsumerState<TeacherQuestionBankScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // PDF Paper Tab
  String? _pdfSubjectId;
  final _paperTitleCtrl = TextEditingController();
  final _extractedTextCtrl = TextEditingController();
  String? _uploadedPdfFileName;
  String? _uploadedPdfUrl;
  bool _isProcessingPdf = false;
  String? _editingPaperId;

  // Manual Question Form Tab
  final _qFormKey = GlobalKey<FormState>();
  String? _qSubjectId;
  final _questionCtrl = TextEditingController();
  final _optACtrl = TextEditingController();
  final _optBCtrl = TextEditingController();
  final _optCCtrl = TextEditingController();
  final _optDCtrl = TextEditingController();
  final _explanationCtrl = TextEditingController();
  final _marksCtrl = TextEditingController(text: '2');
  int _correctIndex = 0;
  String _difficulty = 'medium';
  bool _isSavingQuestion = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _paperTitleCtrl.dispose();
    _extractedTextCtrl.dispose();
    _questionCtrl.dispose();
    _optACtrl.dispose();
    _optBCtrl.dispose();
    _optCCtrl.dispose();
    _optDCtrl.dispose();
    _explanationCtrl.dispose();
    _marksCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndExtractPdf(List<SubjectModel> subjects) async {
    if (subjects.isEmpty) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read PDF bytes.')),
        );
      }
      return;
    }

    setState(() => _isProcessingPdf = true);

    try {
      final extracted =
          ref.read(pdfServiceProvider).extractTextFromPdfBytes(bytes);

      String? cloudUrl;
      try {
        cloudUrl = await ref
            .read(cloudinaryServiceProvider)
            .uploadPdf(bytes: bytes, fileName: file.name);
      } catch (_) {
        // Cloudinary optional if env preset isn't configured; extracted text still preserved
      }

      setState(() {
        _uploadedPdfFileName = file.name;
        _uploadedPdfUrl = cloudUrl;
        if (_paperTitleCtrl.text.trim().isEmpty) {
          _paperTitleCtrl.text = file.name.replaceAll('.pdf', '');
        }
        _extractedTextCtrl.text = extracted.isNotEmpty
            ? extracted
            : 'No selectable text detected in PDF. You can type or paste questions here manually.';
      });
    } finally {
      if (mounted) setState(() => _isProcessingPdf = false);
    }
  }

  Future<void> _saveQuestionPaper(
    List<SubjectModel> subjects, {
    required String status, // 'draft' or 'pending_approval'
  }) async {
    final appUser = ref.read(appUserProvider).value;
    if (appUser == null || subjects.isEmpty) return;

    final subjectId = _pdfSubjectId ?? subjects.first.subjectId;
    final subject = subjects.firstWhere(
      (s) => s.subjectId == subjectId,
      orElse: () => subjects.first,
    );

    if (_paperTitleCtrl.text.trim().isEmpty ||
        _extractedTextCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Provide a title and extracted/edited text first.'),
        ),
      );
      return;
    }

    // Never auto-publish extracted PDF content!
    final safeStatus =
        status == 'pending_approval' ? 'pending_approval' : 'draft';

    final now = DateTime.now();
    final paper = QuestionPaperModel(
      paperId: _editingPaperId ?? '',
      subjectId: subject.subjectId,
      subjectName: subject.subjectName,
      teacherId: appUser.uid,
      teacherName: appUser.name,
      title: _paperTitleCtrl.text.trim(),
      fileName: _uploadedPdfFileName ?? '${_paperTitleCtrl.text.trim()}.pdf',
      pdfUrl: _uploadedPdfUrl,
      extractedText: _extractedTextCtrl.text.trim(),
      status: safeStatus,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(portalRepositoryProvider).saveQuestionPaper(paper);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            safeStatus == 'draft'
                ? 'Question paper saved as draft (not auto-published).'
                : 'Question paper submitted for Admin approval.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      setState(() {
        _editingPaperId = null;
        _paperTitleCtrl.clear();
        _extractedTextCtrl.clear();
        _uploadedPdfFileName = null;
        _uploadedPdfUrl = null;
      });
    }
  }

  Future<void> _saveManualQuestion(
    List<SubjectModel> subjects, {
    required String status,
  }) async {
    if (!_qFormKey.currentState!.validate()) return;
    final appUser = ref.read(appUserProvider).value;
    if (appUser == null || subjects.isEmpty) return;

    setState(() => _isSavingQuestion = true);
    try {
      final subjectId = _qSubjectId ?? subjects.first.subjectId;
      final subject = subjects.firstWhere(
        (s) => s.subjectId == subjectId,
        orElse: () => subjects.first,
      );

      final safeStatus =
          status == 'pending_approval' ? 'pending_approval' : 'draft';
      final item = QuestionBankItemModel(
        questionId: '',
        subjectId: subject.subjectId,
        subjectName: subject.subjectName,
        teacherId: appUser.uid,
        teacherName: appUser.name,
        question: _questionCtrl.text.trim(),
        options: [
          _optACtrl.text.trim(),
          _optBCtrl.text.trim(),
          _optCCtrl.text.trim(),
          _optDCtrl.text.trim(),
        ],
        correctAnswer: _correctIndex,
        explanation: _explanationCtrl.text.trim(),
        marks: int.tryParse(_marksCtrl.text.trim()) ?? 1,
        difficulty: _difficulty,
        status: safeStatus,
        createdAt: DateTime.now(),
      );

      await ref.read(portalRepositoryProvider).saveQuestionBankItem(item);
      if (mounted) {
        _questionCtrl.clear();
        _optACtrl.clear();
        _optBCtrl.clear();
        _optCCtrl.clear();
        _optDCtrl.clear();
        _explanationCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              safeStatus == 'draft'
                  ? 'Question saved as draft.'
                  : 'Question submitted for Admin approval.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingQuestion = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(teacherAssignedSubjectsProvider).value ?? [];
    final papers = ref.watch(teacherQuestionPapersProvider).value ?? [];
    final myQuestions = ref.watch(teacherQuestionBankProvider).value ?? [];
    final allPublished =
        ref.watch(teacherPublishedQuestionsProvider).value ?? [];

    final assignedIds = subjects.map((s) => s.subjectId).toSet();
    final publishedForMySubjects = allPublished
        .where((q) => assignedIds.contains(q.subjectId))
        .toList();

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
                  'Question Paper & Question Bank',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload PDF question papers, preview & edit extracted text, and submit questions for Admin approval',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: context.appTextSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                if (subjects.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.lock_outline,
                    title: 'No Assigned Subjects',
                    subtitle:
                        'You can only create question papers and questions for subjects assigned to you by an Admin.',
                  )
                else ...[
                  TabBar(
                    controller: _tabController,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: context.appTextSecondary,
                    indicatorColor: AppColors.primary,
                    tabs: [
                      Tab(text: 'PDF Question Papers (${papers.length})'),
                      Tab(text: 'Create Question (${myQuestions.length})'),
                      Tab(text: 'Published (${publishedForMySubjects.length})'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // TAB 1: PDF Upload & Extracted Text Editor
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Upload & Extract PDF Question Paper',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Extracted text is saved as Draft and requires Admin review before publishing.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: context.appTextMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                        final subjDrop =
                                            DropdownButtonFormField<String>(
                                          isExpanded: true,
                                          value: subjects.any(
                                                  (s) =>
                                                      s.subjectId ==
                                                      _pdfSubjectId)
                                              ? _pdfSubjectId
                                              : subjects.first.subjectId,
                                          decoration: const InputDecoration(
                                            labelText: 'Assigned Subject',
                                          ),
                                          items: subjects
                                              .map(
                                                (s) => DropdownMenuItem(
                                                  value: s.subjectId,
                                                  child: Text(
                                                    s.subjectName,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (v) => setState(
                                            () => _pdfSubjectId = v,
                                          ),
                                        );
                                        final pickBtn = ElevatedButton.icon(
                                          onPressed: _isProcessingPdf
                                              ? null
                                              : () =>
                                                  _pickAndExtractPdf(subjects),
                                          icon: _isProcessingPdf
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.upload_file_rounded,
                                                  size: 18,
                                                ),
                                          label: Text(
                                            _isProcessingPdf
                                                ? 'Extracting...'
                                                : 'Pick PDF & Extract Text',
                                          ),
                                        );
                                        if (constraints.maxWidth < 540) {
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              subjDrop,
                                              const SizedBox(height: 12),
                                              pickBtn,
                                            ],
                                          );
                                        }
                                        return Row(
                                          children: [
                                            Expanded(child: subjDrop),
                                            const SizedBox(width: 12),
                                            pickBtn,
                                          ],
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _paperTitleCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Question Paper Title',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _extractedTextCtrl,
                                      maxLines: 8,
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Preview & Edit Extracted Text',
                                        alignLabelWithHint: true,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => _saveQuestionPaper(
                                            subjects,
                                            status: 'draft',
                                          ),
                                          icon: const Icon(
                                            Icons.save_outlined,
                                            size: 18,
                                          ),
                                          label: const Text('Save Draft'),
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: () => _saveQuestionPaper(
                                            subjects,
                                            status: 'pending_approval',
                                          ),
                                          icon: const Icon(
                                            Icons.send_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Submit for Admin Approval',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Uploaded Papers (${papers.length})',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (papers.isEmpty)
                                const EmptyStateCard(
                                  icon: Icons.description_outlined,
                                  title: 'No Question Papers Yet',
                                  subtitle:
                                      'Upload a PDF question paper above to extract and review its content.',
                                )
                              else
                                ...papers.map(
                                  (p) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: AppCard(
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.picture_as_pdf_outlined,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 8,
                                                  children: [
                                                    Text(
                                                      p.title,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                    StatusBadge.fromStatus(
                                                      p.status,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${p.subjectName} • ${p.fileName} • ${p.extractedText.length} chars',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        context.appTextSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (p.status == 'draft')
                                            TextButton(
                                              onPressed: () {
                                                setState(() {
                                                  _editingPaperId = p.paperId;
                                                  _pdfSubjectId = p.subjectId;
                                                  _paperTitleCtrl.text =
                                                      p.title;
                                                  _extractedTextCtrl.text =
                                                      p.extractedText;
                                                  _uploadedPdfFileName =
                                                      p.fileName;
                                                  _uploadedPdfUrl = p.pdfUrl;
                                                });
                                              },
                                              child: const Text('Edit'),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // TAB 2: Create Manual Question & Manage My Drafts/Submissions
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppCard(
                                child: Form(
                                  key: _qFormKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Create Multiple-Choice Question',
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      LayoutBuilder(
                                        builder: (context, constraints) {
                                          final subjDrop =
                                              DropdownButtonFormField<String>(
                                            isExpanded: true,
                                            value: subjects.any(
                                                    (s) =>
                                                        s.subjectId ==
                                                        _qSubjectId)
                                                ? _qSubjectId
                                                : subjects.first.subjectId,
                                            decoration: const InputDecoration(
                                              labelText: 'Assigned Subject',
                                            ),
                                            items: subjects
                                                .map(
                                                  (s) => DropdownMenuItem(
                                                    value: s.subjectId,
                                                    child: Text(
                                                      s.subjectName,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (v) => setState(
                                              () => _qSubjectId = v,
                                            ),
                                          );
                                          final diffDrop =
                                              DropdownButtonFormField<String>(
                                            isExpanded: true,
                                            value: _difficulty,
                                            decoration: const InputDecoration(
                                              labelText: 'Difficulty',
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 'easy',
                                                child: Text('Easy'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'medium',
                                                child: Text('Medium'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'hard',
                                                child: Text('Hard'),
                                              ),
                                            ],
                                            onChanged: (v) {
                                              if (v != null) {
                                                setState(
                                                  () => _difficulty = v,
                                                );
                                              }
                                            },
                                          );
                                          final marksField = TextFormField(
                                            controller: _marksCtrl,
                                            keyboardType: TextInputType.number,
                                            decoration: const InputDecoration(
                                              labelText: 'Marks',
                                            ),
                                          );
                                          if (constraints.maxWidth < 560) {
                                            return Column(
                                              children: [
                                                subjDrop,
                                                const SizedBox(height: 10),
                                                Row(
                                                  children: [
                                                    Expanded(child: diffDrop),
                                                    const SizedBox(width: 10),
                                                    SizedBox(
                                                      width: 90,
                                                      child: marksField,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            );
                                          }
                                          return Row(
                                            children: [
                                              Expanded(flex: 2, child: subjDrop),
                                              const SizedBox(width: 10),
                                              Expanded(child: diffDrop),
                                              const SizedBox(width: 10),
                                              SizedBox(
                                                width: 90,
                                                child: marksField,
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _questionCtrl,
                                        maxLines: 3,
                                        decoration: const InputDecoration(
                                          labelText: 'Question Text',
                                        ),
                                        validator: (v) =>
                                            v == null || v.trim().isEmpty
                                                ? 'Enter question text'
                                                : null,
                                      ),
                                      const SizedBox(height: 12),
                                      LayoutBuilder(
                                        builder: (context, constraints) {
                                          final optA = TextFormField(
                                            controller: _optACtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Option A',
                                            ),
                                            validator: (v) =>
                                                v == null || v.trim().isEmpty
                                                    ? 'Required'
                                                    : null,
                                          );
                                          final optB = TextFormField(
                                            controller: _optBCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Option B',
                                            ),
                                            validator: (v) =>
                                                v == null || v.trim().isEmpty
                                                    ? 'Required'
                                                    : null,
                                          );
                                          final optC = TextFormField(
                                            controller: _optCCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Option C',
                                            ),
                                            validator: (v) =>
                                                v == null || v.trim().isEmpty
                                                    ? 'Required'
                                                    : null,
                                          );
                                          final optD = TextFormField(
                                            controller: _optDCtrl,
                                            decoration: const InputDecoration(
                                              labelText: 'Option D',
                                            ),
                                            validator: (v) =>
                                                v == null || v.trim().isEmpty
                                                    ? 'Required'
                                                    : null,
                                          );
                                          if (constraints.maxWidth < 480) {
                                            return Column(
                                              children: [
                                                optA,
                                                const SizedBox(height: 10),
                                                optB,
                                                const SizedBox(height: 10),
                                                optC,
                                                const SizedBox(height: 10),
                                                optD,
                                              ],
                                            );
                                          }
                                          return Column(
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(child: optA),
                                                  const SizedBox(width: 10),
                                                  Expanded(child: optB),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              Row(
                                                children: [
                                                  Expanded(child: optC),
                                                  const SizedBox(width: 10),
                                                  Expanded(child: optD),
                                                ],
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      LayoutBuilder(
                                        builder: (context, constraints) {
                                          final correctDrop =
                                              DropdownButtonFormField<int>(
                                            isExpanded: true,
                                            value: _correctIndex,
                                            decoration: const InputDecoration(
                                              labelText: 'Correct Answer',
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 0,
                                                child: Text('Option A'),
                                              ),
                                              DropdownMenuItem(
                                                value: 1,
                                                child: Text('Option B'),
                                              ),
                                              DropdownMenuItem(
                                                value: 2,
                                                child: Text('Option C'),
                                              ),
                                              DropdownMenuItem(
                                                value: 3,
                                                child: Text('Option D'),
                                              ),
                                            ],
                                            onChanged: (v) {
                                              if (v != null) {
                                                setState(
                                                  () => _correctIndex = v,
                                                );
                                              }
                                            },
                                          );
                                          final expField = TextFormField(
                                            controller: _explanationCtrl,
                                            decoration: const InputDecoration(
                                              labelText:
                                                  'Explanation (Optional)',
                                            ),
                                          );
                                          if (constraints.maxWidth < 480) {
                                            return Column(
                                              children: [
                                                correctDrop,
                                                const SizedBox(height: 10),
                                                expField,
                                              ],
                                            );
                                          }
                                          return Row(
                                            children: [
                                              SizedBox(
                                                width: 180,
                                                child: correctDrop,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(child: expField),
                                            ],
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 16),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 10,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: _isSavingQuestion
                                                ? null
                                                : () => _saveManualQuestion(
                                                      subjects,
                                                      status: 'draft',
                                                    ),
                                            icon: const Icon(
                                              Icons.save_outlined,
                                              size: 18,
                                            ),
                                            label: const Text('Save as Draft'),
                                          ),
                                          ElevatedButton.icon(
                                            onPressed: _isSavingQuestion
                                                ? null
                                                : () => _saveManualQuestion(
                                                      subjects,
                                                      status:
                                                          'pending_approval',
                                                    ),
                                            icon: const Icon(
                                              Icons.send_rounded,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Submit for Approval',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'My Drafts & Submitted Questions (${myQuestions.length})',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...myQuestions.map((q) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: AppCard(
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
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge.fromStatus(q.status),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${q.subjectName} • ${q.marks} marks • Correct: Option ${String.fromCharCode(65 + q.correctAnswer)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.appTextSecondary,
                                          ),
                                        ),
                                        if (q.status == 'draft') ...[
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              TextButton(
                                                onPressed: () async {
                                                  await ref
                                                      .read(
                                                        portalRepositoryProvider,
                                                      )
                                                      .deleteQuestionBankItem(
                                                        q.questionId,
                                                      );
                                                },
                                                child: const Text(
                                                  'Delete Draft',
                                                  style: TextStyle(
                                                    color: AppColors.error,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              ElevatedButton(
                                                onPressed: () async {
                                                  await ref
                                                      .read(
                                                        portalRepositoryProvider,
                                                      )
                                                      .saveQuestionBankItem(
                                                        q.copyWith(
                                                          status:
                                                              'pending_approval',
                                                        ),
                                                      );
                                                },
                                                child: const Text(
                                                  'Submit for Approval',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                        // TAB 3: Published Questions
                        publishedForMySubjects.isEmpty
                            ? const EmptyStateCard(
                                icon: Icons.verified_outlined,
                                title: 'No Published Questions Yet',
                                subtitle:
                                    'Once an Admin approves and publishes your submitted questions, they appear here.',
                              )
                            : ListView.separated(
                                itemCount: publishedForMySubjects.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (ctx, i) {
                                  final q = publishedForMySubjects[i];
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
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            StatusBadge.fromStatus(q.status),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ...List.generate(q.options.length, (o) {
                                          final isAns = o == q.correctAnswer;
                                          return Text(
                                            '${String.fromCharCode(65 + o)}) ${q.options[o]}${isAns ? " ✓" : ""}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isAns
                                                  ? AppColors.success
                                                  : context.appTextSecondary,
                                              fontWeight: isAns
                                                  ? FontWeight.w600
                                                  : null,
                                            ),
                                          );
                                        }),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ],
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
