import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/subject_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import 'practice_test_runner.dart';

SupabaseClient get _db => Supabase.instance.client;

// =========================================================
// ENTRY POINT: STUDENT'S ASSIGNED PROGRAMME -> SUBJECTS
// =========================================================

class StudentTestsHome extends StatefulWidget {
  const StudentTestsHome({super.key});

  @override
  State<StudentTestsHome> createState() => _StudentTestsHomeState();
}

class _StudentTestsHomeState extends State<StudentTestsHome> {
  bool _loading = true;
  String? _error;
  String _programme = 'No programme assigned';
  bool _programmeRecognised = false;
  bool _unassigned = false;
  List<Map<String, dynamic>> _subjects = [];
  List<SubjectManifestEntry> _packManifest = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = _db.auth.currentUser;
      if (user == null) throw Exception('No active session.');

      final profile = await _db
          .from('profiles')
          .select('assigned_class_id, learning_classes(name)')
          .eq('id', user.id)
          .maybeSingle();

      final classId = profile?['assigned_class_id']?.toString();
      if (classId == null || classId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _programme = 'No programme assigned';
          _programmeRecognised = false;
          _unassigned = true;
          _subjects = [];
          _packManifest = const [];
          _loading = false;
        });
        return;
      }

      final classData = profile?['learning_classes'];
      final className = classData is Map && classData['name'] != null
          ? classData['name'].toString()
          : null;

      // Bundled tests are scoped strictly to the assigned programme.
      final programmeKey =
          await CurriculumRepository.programmeKeyForClassName(className);
      final manifest = programmeKey == null
          ? const <SubjectManifestEntry>[]
          : await CurriculumRepository.instance.loadManifest(
              programme: programmeKey,
            );

      final subjectData = await _db
          .from('learning_subjects')
          .select('id, name')
          .eq('class_id', classId)
          .eq('is_active', true)
          .order('name');

      if (!mounted) return;
      setState(() {
        _programme = className ?? 'My Programme';
        _programmeRecognised = programmeKey != null;
        _unassigned = false;
        _subjects = List<Map<String, dynamic>>.from(subjectData);
        _packManifest = manifest;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TEST CORNER'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load subjects.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                      children: [
                        Text(
                          _programme,
                          style: AppFonts.heading(
                            size: 28,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Take recorded school tests or practise with 5 tiered tests per chapter (10 MCQ + 10 Written).',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13.8,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (!_unassigned && _subjects.isNotEmpty) ...[
                          const SectionLabel('SCHOOL TESTS (RECORDED)'),
                          ..._subjects.map(_subjectCard),
                          const SizedBox(height: 16),
                        ],
                        if (_packManifest.isNotEmpty) ...[
                          SectionLabel(
                            '${_programme.toUpperCase()} PRACTICE PACKS (${_packManifest.fold<int>(0, (s, e) => s + e.testCount)} TESTS)',
                          ),
                          ..._packManifest.map(_packSubjectCard),
                        ] else if (_unassigned)
                          const EmptyStateCard(
                            icon: Icons.lock_outline_rounded,
                            title: 'Programme not assigned',
                            subtitle:
                                'Only your admin-assigned programme appears here. Ask your administrator to assign your class to a programme.',
                          )
                        else if (_subjects.isEmpty)
                          EmptyStateCard(
                            icon: Icons.quiz_outlined,
                            title: 'No subjects available',
                            subtitle: _programmeRecognised
                                ? 'Tests will appear once your school admin publishes them.'
                                : 'Your assigned programme has no bundled pack or published subjects yet.',
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _subjectCard(Map<String, dynamic> s) {
    final title = s['name']?.toString() ?? 'Subject';
    final style = SubjectStyle.resolve(title);

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _TestListScreen(
                subjectId: s['id'].toString(),
                subjectName: title,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: style.gradient,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(style.icon, color: Colors.white, size: 23),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title, style: AppFonts.heading(size: 16)),
                      ),
                      const SizedBox(width: 8),
                      const StatusBadge(label: 'Live', color: AppColors.success),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'View published school tests & past attempts',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textMuted,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  Widget _packSubjectCard(SubjectManifestEntry entry) {
    final style = SubjectStyle.resolve(entry.canonicalSubject);
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _SubjectPackTestsScreen(
                entry: entry,
                style: style,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: style.softBg,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: style.accent.withValues(alpha: 0.25)),
              ),
              child: Icon(style.icon, color: style.accent, size: 23),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.name, style: AppFonts.heading(size: 15.8)),
                  const SizedBox(height: 3),
                  Text(
                    '${entry.chapterCount} chapters · ${entry.testCount} tests · ${entry.questionCount} questions',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.2,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: style.accent.withValues(alpha: 0.7),
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TEST LIST FOR A SUBJECT (WITH PAST ATTEMPT REVIEW)
// =========================================================

class _TestListScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const _TestListScreen({required this.subjectId, required this.subjectName});

  @override
  State<_TestListScreen> createState() => _TestListScreenState();
}

class _TestListScreenState extends State<_TestListScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tests = [];
  final Map<String, List<Map<String, dynamic>>> _attemptsByTest = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _db
          .from('learning_tests')
          .select()
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('created_at');

      final list = List<Map<String, dynamic>>.from(data);
      final grouped = <String, List<Map<String, dynamic>>>{};

      final user = _db.auth.currentUser;
      if (list.isNotEmpty && user != null) {
        final ids = list.map((t) => t['id'].toString()).toList();
        final attempts = await _db
            .from('test_attempts')
            .select('id, test_id, submitted_at, mcq_score, mcq_total')
            .eq('student_id', user.id)
            .inFilter('test_id', ids)
            .order('submitted_at', ascending: false);

        for (final a in List<Map<String, dynamic>>.from(attempts)) {
          final id = a['test_id'].toString();
          grouped.putIfAbsent(id, () => []).add(a);
        }
      }

      if (!mounted) return;
      setState(() {
        _tests = list;
        _attemptsByTest
          ..clear()
          ..addAll(grouped);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  String _attemptSummary(List<Map<String, dynamic>> attempts) {
    if (attempts.isEmpty) return 'Not attempted';
    final countLabel =
        '${attempts.length} attempt${attempts.length == 1 ? '' : 's'}';

    int? bestScore;
    var bestTotal = 0;
    for (final a in attempts) {
      final total = (a['mcq_total'] as num?)?.toInt() ?? 0;
      if (total > 0) {
        final score = (a['mcq_score'] as num?)?.toInt() ?? 0;
        if (bestScore == null ||
            AppFormatters.scorePercent(score, total) >
                AppFormatters.scorePercent(bestScore, bestTotal)) {
          bestScore = score;
          bestTotal = total;
        }
      }
    }

    if (bestScore == null) {
      return 'Submitted • $countLabel';
    }
    return 'Best: $bestScore/$bestTotal • $countLabel';
  }

  Future<void> _startTest(Map<String, dynamic> test) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _TakeTestScreen(test: test)),
    );
    if (mounted) _load();
  }

  Future<void> _reviewAttempt(
    Map<String, dynamic> test,
    Map<String, dynamic> attempt,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _SavedAttemptReviewScreen(
          test: test,
          attempt: attempt,
        ),
      ),
    );
  }

  Future<void> _onTapTest(Map<String, dynamic> test) async {
    final attempts = _attemptsByTest[test['id'].toString()] ?? const [];
    if (attempts.isEmpty) {
      await _startTest(test);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                test['title']?.toString() ?? 'Untitled test',
                style: AppFonts.heading(size: 18),
              ),
              const SizedBox(height: 4),
              Text(
                _attemptSummary(attempts),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              GradientButton(
                label: 'RETAKE TEST',
                icon: Icons.play_arrow_rounded,
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _startTest(test);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _reviewAttempt(test, attempts.first);
                },
                icon: const Icon(Icons.fact_check_outlined, size: 19),
                label: const Text('Review latest attempt'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName.toUpperCase()),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load tests.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                      children: [
                        Text(
                          widget.subjectName,
                          style: AppFonts.heading(
                            size: 27,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionLabel(
                          '${_tests.length} PUBLISHED TEST${_tests.length == 1 ? '' : 'S'}',
                        ),
                        if (_tests.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.quiz_outlined,
                            title: 'No tests published yet',
                            subtitle:
                                'Your teacher has not published a test for this subject.',
                          )
                        else
                          ..._tests.map((test) {
                            final id = test['id'].toString();
                            final attempts = _attemptsByTest[id] ?? const [];
                            final attempted = attempts.isNotEmpty;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassCard(
                                onTap: () => _onTapTest(test),
                                child: Row(
                                  children: [
                                    Container(
                                      height: 46,
                                      width: 46,
                                      decoration: BoxDecoration(
                                        color: (attempted
                                                ? AppColors.success
                                                : AppColors.primary)
                                            .withValues(alpha: 0.11),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        attempted
                                            ? Icons.task_alt_rounded
                                            : Icons.assignment_outlined,
                                        color: attempted
                                            ? AppColors.success
                                            : AppColors.primary,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            test['title']?.toString() ??
                                                'Untitled test',
                                            style: AppFonts.heading(size: 15),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${AppFormatters.formatTestType(test['test_type'])} • ${_attemptSummary(attempts)}',
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: AppColors.textMuted,
                                      size: 15,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// =========================================================
// TAKE TEST
// =========================================================

class _TakeTestScreen extends StatefulWidget {
  final Map<String, dynamic> test;

  const _TakeTestScreen({required this.test});

  @override
  State<_TakeTestScreen> createState() => _TakeTestScreenState();
}

class _TakeTestScreenState extends State<_TakeTestScreen> {
  bool _loading = true;
  bool _submitting = false;
  bool _allowLeave = false;
  String? _error;

  List<Map<String, dynamic>> _questions = [];
  final Map<String, String> _selected = {};
  final Map<String, TextEditingController> _written = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _disposeWrittenControllers();
    super.dispose();
  }

  void _disposeWrittenControllers() {
    for (final c in _written.values) {
      c.dispose();
    }
    _written.clear();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _db
          .from('test_questions')
          .select()
          .eq('test_id', widget.test['id'])
          .order('question_order');

      final list = List<Map<String, dynamic>>.from(data);

      _disposeWrittenControllers();
      _selected.clear();

      for (final q in list) {
        if (q['question_type'] == 'written') {
          _written[q['id'].toString()] = TextEditingController();
        }
      }

      if (!mounted) return;
      setState(() {
        _questions = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  int get _answeredCount {
    var count = _selected.length;
    for (final c in _written.values) {
      if (c.text.trim().isNotEmpty) count++;
    }
    return count;
  }

  Future<void> _handleBackAttempt() async {
    if (_submitting) return;
    if (_answeredCount == 0 || _questions.isEmpty) {
      setState(() => _allowLeave = true);
      if (mounted) Navigator.pop(context);
      return;
    }

    final leave = await showConfirmDialog(
      context,
      title: 'Leave test?',
      message:
          'You have answered $_answeredCount of ${_questions.length} question(s). Leaving now will discard your answers.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
      destructive: true,
    );
    if (leave && mounted) {
      setState(() => _allowLeave = true);
      Navigator.pop(context);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final user = _db.auth.currentUser;
    if (user == null) {
      showAppSnackBar(
        context,
        'Your session expired. Please sign in again.',
        isError: true,
      );
      return;
    }

    final unanswered = _questions.length - _answeredCount;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Submit test?',
      message: unanswered > 0
          ? '$unanswered question${unanswered == 1 ? ' is' : 's are'} unanswered. Submit anyway?'
          : 'You answered every question. Submit now?',
      confirmLabel: 'Submit',
      cancelLabel: 'Keep working',
    );
    if (!confirmed || !mounted) return;

    setState(() => _submitting = true);

    Object? createdAttemptId;
    try {
      var score = 0;
      var mcqTotal = 0;

      for (final q in _questions) {
        if (q['question_type'] == 'mcq') {
          mcqTotal++;
          final picked = _selected[q['id'].toString()];
          final correct =
              AppFormatters.normalizeMcqOption(q['correct_option']);
          if (picked != null && picked == correct) {
            score++;
          }
        }
      }

      final attempt = await _db
          .from('test_attempts')
          .insert({
            'test_id': widget.test['id'],
            'student_id': user.id,
            'submitted_at': DateTime.now().toUtc().toIso8601String(),
            'mcq_score': score,
            'mcq_total': mcqTotal,
            'status': 'submitted',
          })
          .select('id')
          .single();

      createdAttemptId = attempt['id'];

      final writtenText = <String, String>{};
      final rows = <Map<String, dynamic>>[];

      for (final q in _questions) {
        final id = q['id'].toString();
        if (q['question_type'] == 'mcq') {
          final pick = _selected[id];
          final correct =
              AppFormatters.normalizeMcqOption(q['correct_option']);
          rows.add({
            'attempt_id': createdAttemptId,
            'question_id': q['id'],
            'selected_option': pick,
            'is_correct': pick != null && pick == correct,
          });
        } else {
          final text = _written[id]?.text.trim() ?? '';
          writtenText[id] = text;
          rows.add({
            'attempt_id': createdAttemptId,
            'question_id': q['id'],
            'written_answer': text,
          });
        }
      }

      if (rows.isNotEmpty) {
        await _db.from('test_answers').insert(rows);
      }

      if (!mounted) return;
      _allowLeave = true;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => _ResultScreen(
            title: widget.test['title']?.toString() ?? 'Test',
            questions: _questions,
            selected: Map<String, String>.from(_selected),
            written: writtenText,
            score: score,
            total: mcqTotal,
          ),
        ),
      );
    } catch (e) {
      if (createdAttemptId != null) {
        try {
          await _db.from('test_attempts').delete().eq('id', createdAttemptId);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        'Could not submit test: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  Widget _mcqCard(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();
    final marks = AppFormatters.parseMarks(q['marks']);
    final options = <String, String>{
      'a': (q['option_a'] ?? '').toString(),
      'b': (q['option_b'] ?? '').toString(),
      'c': (q['option_c'] ?? '').toString(),
      'd': (q['option_d'] ?? '').toString(),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(label: 'Q$number • MCQ', color: AppColors.primary),
                const Spacer(),
                Text(
                  '$marks mark${marks == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              (q['question_text'] ?? '').toString(),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            ...options.entries.map((entry) {
              final isPicked = _selected[id] == entry.key;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selected[id] = entry.key),
                    child: Ink(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isPicked
                            ? AppColors.violet.withValues(alpha: 0.10)
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isPicked ? AppColors.violet : AppColors.border,
                          width: isPicked ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 26,
                            width: 26,
                            decoration: BoxDecoration(
                              color: isPicked
                                  ? AppColors.violet
                                  : AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isPicked
                                    ? AppColors.violet
                                    : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                entry.key.toUpperCase(),
                                style: TextStyle(
                                  color: isPicked
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: isPicked
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _writtenCard(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();
    final marks = AppFormatters.parseMarks(q['marks']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: 'Q$number • Written',
                  color: AppColors.violet,
                ),
                const Spacer(),
                Text(
                  '$marks mark${marks == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              (q['question_text'] ?? '').toString(),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _written[id],
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Write your answer here...',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _questions.length;
    final answered = _answeredCount;
    final progress = total == 0 ? 0.0 : answered / total;
    final description = (widget.test['description'] ?? '').toString().trim();

    return PopScope(
      canPop: _allowLeave || answered == 0 || total == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackAttempt();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text((widget.test['title'] ?? 'Test').toString()),
        ),
        body: AppBackground(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? ErrorStateView(
                      message: 'Could not load questions.\n$_error',
                      onRetry: _load,
                    )
                  : _questions.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: EmptyStateCard(
                              icon: Icons.quiz_outlined,
                              title: 'No questions yet',
                              subtitle:
                                  'This test does not have any questions yet.',
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                border: Border(
                                  bottom: BorderSide(color: AppColors.border),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '$answered of $total answered',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${(progress * 100).round()}%',
                                        style: const TextStyle(
                                          color: AppColors.violet,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 6,
                                      backgroundColor: AppColors.surfaceMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.all(18),
                                children: [
                                  if (description.isNotEmpty) ...[
                                    Text(
                                      description,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13.5,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  for (var i = 0; i < _questions.length; i++)
                                    _questions[i]['question_type'] == 'mcq'
                                        ? _mcqCard(i + 1, _questions[i])
                                        : _writtenCard(i + 1, _questions[i]),
                                  const SizedBox(height: 8),
                                  GradientButton(
                                    label: 'SUBMIT TEST',
                                    icon: Icons.check_rounded,
                                    isLoading: _submitting,
                                    onPressed: _submitting ? null : _submit,
                                  ),
                                  const SizedBox(height: 30),
                                ],
                              ),
                            ),
                          ],
                        ),
        ),
      ),
    );
  }
}

// =========================================================
// LOAD A PAST ATTEMPT FROM DB FOR REVIEW
// =========================================================

class _SavedAttemptReviewScreen extends StatefulWidget {
  final Map<String, dynamic> test;
  final Map<String, dynamic> attempt;

  const _SavedAttemptReviewScreen({
    required this.test,
    required this.attempt,
  });

  @override
  State<_SavedAttemptReviewScreen> createState() =>
      _SavedAttemptReviewScreenState();
}

class _SavedAttemptReviewScreenState extends State<_SavedAttemptReviewScreen> {
  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _questions = [];
  Map<String, String> _selected = {};
  Map<String, String> _written = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _db
            .from('test_questions')
            .select()
            .eq('test_id', widget.test['id'])
            .order('question_order'),
        _db
            .from('test_answers')
            .select()
            .eq('attempt_id', widget.attempt['id']),
      ]);

      final questions = List<Map<String, dynamic>>.from(results[0]);
      final answers = List<Map<String, dynamic>>.from(results[1]);

      final selected = <String, String>{};
      final written = <String, String>{};
      for (final a in answers) {
        final qid = a['question_id'].toString();
        final opt = AppFormatters.normalizeMcqOption(a['selected_option']);
        if (opt != null) selected[qid] = opt;
        if (a['written_answer'] != null) {
          written[qid] = a['written_answer'].toString();
        }
      }

      if (!mounted) return;
      setState(() {
        _questions = questions;
        _selected = selected;
        _written = written;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('RESULT')),
        body: const AppBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('RESULT')),
        body: AppBackground(
          child: ErrorStateView(
            message: 'Could not load your past attempt.\n$_error',
            onRetry: _load,
          ),
        ),
      );
    }

    return _ResultScreen(
      title: widget.test['title']?.toString() ?? 'Test',
      submittedAt: widget.attempt['submitted_at'],
      questions: _questions,
      selected: _selected,
      written: _written,
      score: (widget.attempt['mcq_score'] as num?)?.toInt() ?? 0,
      total: (widget.attempt['mcq_total'] as num?)?.toInt() ?? 0,
    );
  }
}

// =========================================================
// RESULT SCREEN
// =========================================================

class _ResultScreen extends StatelessWidget {
  final String title;
  final Object? submittedAt;
  final List<Map<String, dynamic>> questions;
  final Map<String, String> selected;
  final Map<String, String> written;
  final int score;
  final int total;

  const _ResultScreen({
    required this.title,
    this.submittedAt,
    required this.questions,
    required this.selected,
    required this.written,
    required this.score,
    required this.total,
  });

  String _optionText(Map<String, dynamic> q, String? key) {
    if (key == null) return 'Not answered';
    final text = (q['option_$key'] ?? '').toString();
    return '${key.toUpperCase()}. $text';
  }

  Widget _mcqResult(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();
    final picked = AppFormatters.normalizeMcqOption(selected[id]);
    final correct = AppFormatters.normalizeMcqOption(q['correct_option']);
    final isRight = picked != null && picked == correct;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Q$number. ${q['question_text'] ?? ''}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isRight ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: isRight ? AppColors.success : AppColors.danger,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Your answer: ${_optionText(q, picked)}',
              style: TextStyle(
                color: isRight ? AppColors.success : AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (!isRight) ...[
              const SizedBox(height: 4),
              Text(
                'Correct answer: ${_optionText(q, correct)}',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _writtenResult(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();
    final answer = (written[id] ?? '').trim();
    final model = (q['model_answer'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q$number. ${q['question_text'] ?? ''}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'YOUR ANSWER',
              style: TextStyle(
                color: AppColors.violet,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              answer.isEmpty ? 'Not answered' : answer,
              style: const TextStyle(color: AppColors.textPrimary, height: 1.45),
            ),
            if (model.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'MODEL ANSWER',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                model,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final percent = AppFormatters.scorePercent(score, total);
    final hasWritten = questions.any((q) => q['question_type'] != 'mcq');

    return Scaffold(
      appBar: AppBar(title: const Text('RESULT')),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            GlassCard(
              glow: true,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (submittedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.formatTimestamp(submittedAt),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (total > 0) ...[
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          AppGradients.primary.createShader(bounds),
                      child: Text(
                        '$score / $total',
                        style: AppFonts.heading(
                          size: 46,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'MCQ score: $percent%',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else ...[
                    const Icon(
                      Icons.task_alt_rounded,
                      color: AppColors.success,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Submitted',
                      style: AppFonts.heading(
                        size: 26,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    hasWritten
                        ? 'Written answers are saved. Compare them with the model answers below.'
                        : 'Review each question and its correct answer below.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionLabel('REVIEW'),
            for (var i = 0; i < questions.length; i++)
              questions[i]['question_type'] == 'mcq'
                  ? _mcqResult(i + 1, questions[i])
                  : _writtenResult(i + 1, questions[i]),
            const SizedBox(height: 8),
            GradientButton(
              label: 'BACK TO TESTS',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// SUBJECT -> CHAPTER-GROUPED PRACTICE TESTS (ASSIGNED PROGRAMME)
// =========================================================

class _SubjectPackTestsScreen extends StatefulWidget {
  final SubjectManifestEntry entry;
  final SubjectStyle style;

  const _SubjectPackTestsScreen({
    required this.entry,
    required this.style,
  });

  @override
  State<_SubjectPackTestsScreen> createState() =>
      _SubjectPackTestsScreenState();
}

class _SubjectPackTestsScreenState extends State<_SubjectPackTestsScreen> {
  final TextEditingController _search = TextEditingController();
  bool _loading = true;
  CurriculumSubject? _subject;
  String _selectedUnit = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await CurriculumRepository.instance.loadSubject(widget.entry.key);
    if (!mounted) return;
    setState(() {
      _subject = s;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final chapters = _subject?.chapters ?? const <CurriculumChapter>[];
    final units = _subject?.units ?? const <String>[];
    final q = _search.text.trim().toLowerCase();

    final visible = chapters.where((c) {
      if (_selectedUnit != 'All' && c.unit != _selectedUnit) return false;
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          c.unit.toLowerCase().contains(q) ||
          'ch ${c.number}'.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('${style.shortName.toUpperCase()} TESTS'),
      ),
      body: AppBackground(
        tintColor: style.accent,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 36),
                children: [
                  Text(
                    '${widget.entry.name} Practice Bank',
                    style: AppFonts.heading(size: 22, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.entry.testCount} chapter tests · 10 MCQ + 10 Written each · Instant solutions',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Filter by chapter name...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                  if (units.length > 1) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _unitChip('All'),
                          for (final u in units) _unitChip(u),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (visible.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.search_off_rounded,
                      title: 'No matching chapters',
                      subtitle: 'Try another search term or unit.',
                    )
                  else
                    for (final ch in visible) _chapterAccordion(ch, style),
                ],
              ),
      ),
    );
  }

  Widget _unitChip(String unit) {
    final active = _selectedUnit == unit;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(unit),
        selected: active,
        onSelected: (_) => setState(() => _selectedUnit = unit),
        selectedColor: widget.style.accent.withValues(alpha: 0.16),
        backgroundColor: AppColors.surface,
        side: BorderSide(
          color: active ? widget.style.accent : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: active ? widget.style.accent : AppColors.textSecondary,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12.2,
        ),
      ),
    );
  }

  Widget _chapterAccordion(CurriculumChapter ch, SubjectStyle style) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: style.accent.withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: style.softBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text(
                ch.number.toString().padLeft(2, '0'),
                style: AppFonts.heading(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: style.accent,
                ),
              ),
            ),
            title: Text(
              ch.title,
              style: AppFonts.heading(size: 14.5),
            ),
            subtitle: Text(
              '${ch.unit} · ${ch.tests.length} tests (100 Qs)',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            children: [
              for (final test in ch.tests)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    tileColor: AppColors.surfaceMuted.withValues(alpha: 0.45),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: style.accent.withValues(alpha: 0.14),
                      child: Text(
                        'T${test.order}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: style.accent,
                        ),
                      ),
                    ),
                    title: Text(
                      test.tier,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '${test.mcqCount} MCQ + ${test.writtenCount} Written · ${test.totalMarks} marks',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.8,
                      ),
                    ),
                    trailing: Icon(
                      Icons.play_arrow_rounded,
                      color: style.accent,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PracticeTestRunnerScreen.fromPack(
                            test: test,
                            subjectName: widget.entry.name,
                            chapterTitle: ch.title,
                            accent: style.accent,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
