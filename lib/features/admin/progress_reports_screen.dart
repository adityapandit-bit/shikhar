import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class ProgressReportsScreen extends StatefulWidget {
  const ProgressReportsScreen({super.key});

  @override
  State<ProgressReportsScreen> createState() => _ProgressReportsScreenState();
}

class _ProgressReportsScreenState extends State<ProgressReportsScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  String _query = '';
  String? _selectedClassId;

  List<Map<String, dynamic>> _attempts = [];
  List<Map<String, dynamic>> _classes = [];
  Map<String, Map<String, dynamic>> _studentsById = {};
  Map<String, Map<String, dynamic>> _testsById = {};
  Map<String, Map<String, dynamic>> _subjectsById = {};
  Map<String, String> _classNamesById = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _supabase
            .from('test_attempts')
            .select(
              'id, test_id, student_id, submitted_at, mcq_score, mcq_total, status',
            )
            .order('submitted_at', ascending: false),
        _supabase
            .from('profiles')
            .select('id, email, full_name, assigned_class_id'),
        _supabase
            .from('learning_tests')
            .select('id, subject_id, title, test_type'),
        _supabase.from('learning_subjects').select('id, name, class_id'),
        _supabase.from('learning_classes').select('id, name').order('name'),
      ]);

      if (!mounted) return;

      final attempts = List<Map<String, dynamic>>.from(results[0]);
      final profiles = List<Map<String, dynamic>>.from(results[1]);
      final tests = List<Map<String, dynamic>>.from(results[2]);
      final subjects = List<Map<String, dynamic>>.from(results[3]);
      final classes = List<Map<String, dynamic>>.from(results[4]);

      final studentsById = <String, Map<String, dynamic>>{
        for (final p in profiles) p['id'].toString(): p,
      };
      final testsById = <String, Map<String, dynamic>>{
        for (final t in tests) t['id'].toString(): t,
      };
      final subjectsById = <String, Map<String, dynamic>>{
        for (final s in subjects) s['id'].toString(): s,
      };
      final classNamesById = <String, String>{
        for (final c in classes) c['id'].toString(): c['name'].toString(),
      };

      setState(() {
        _attempts = attempts;
        _classes = classes;
        _studentsById = studentsById;
        _testsById = testsById;
        _subjectsById = subjectsById;
        _classNamesById = classNamesById;
        _selectedClassId = AppFormatters.safeDropdownValue(
          _selectedClassId,
          classes.map((c) => c['id'].toString()),
        );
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

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _attempts.where((a) {
      final student = _studentsById[a['student_id']?.toString() ?? ''];
      final test = _testsById[a['test_id']?.toString() ?? ''];
      final subject = _subjectsById[test?['subject_id']?.toString() ?? ''];

      final classId = subject?['class_id']?.toString() ??
          student?['assigned_class_id']?.toString();
      if (_selectedClassId != null && classId != _selectedClassId) {
        return false;
      }

      if (q.isEmpty) return true;
      final haystack = '${student?['full_name'] ?? ''} '
              '${student?['email'] ?? ''} '
              '${test?['title'] ?? ''} '
              '${subject?['name'] ?? ''}'
          .toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  String _averageMcqPercent(List<Map<String, dynamic>> list) {
    var scoreSum = 0;
    var totalSum = 0;
    for (final a in list) {
      final total = (a['mcq_total'] as num?)?.toInt() ?? 0;
      if (total > 0) {
        scoreSum += (a['mcq_score'] as num?)?.toInt() ?? 0;
        totalSum += total;
      }
    }
    if (totalSum == 0) return '–';
    return '${AppFormatters.scorePercent(scoreSum, totalSum)}%';
  }

  Future<void> _openAttempt(Map<String, dynamic> attempt) async {
    final student = _studentsById[attempt['student_id']?.toString() ?? ''];
    final test = _testsById[attempt['test_id']?.toString() ?? ''];
    final subject = _subjectsById[test?['subject_id']?.toString() ?? ''];
    final studentName = (student?['full_name'] ?? '').toString().trim();
    final studentEmail = (student?['email'] ?? '').toString();

    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => _AdminAttemptReviewScreen(
          attempt: attempt,
          studentDisplay:
              studentName.isEmpty ? (studentEmail.isEmpty ? 'Student' : studentEmail) : studentName,
          studentEmail: studentEmail,
          testTitle: test?['title']?.toString() ?? 'Test',
          subjectName: subject?['name']?.toString() ?? 'Subject',
        ),
      ),
    );
    if (deleted == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final uniqueStudents =
        filtered.map((a) => a['student_id']?.toString()).whereType<String>().toSet().length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PROGRESS & REPORTS'),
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
                    message: 'Could not load reports.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        Text(
                          'Student performance',
                          style: AppFonts.heading(
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Inspect submitted tests, compare written answers, or reset attempts.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 118,
                          child: Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Attempts',
                                  value: filtered.length.toString(),
                                  icon: Icons.fact_check_outlined,
                                  accent: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Students',
                                  value: uniqueStudents.toString(),
                                  icon: Icons.people_outline,
                                  accent: AppColors.violet,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Avg MCQ',
                                  value: _averageMcqPercent(filtered),
                                  icon: Icons.emoji_events_outlined,
                                  accent: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search student, test or subject',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                        const SizedBox(height: 12),
                        AppDropdown(
                          value: _selectedClassId,
                          hint: 'All programmes',
                          allowNull: true,
                          nullLabel: 'All programmes',
                          items: _classes
                              .map(
                                (c) => MapEntry(
                                  c['id'].toString(),
                                  c['name'].toString(),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _selectedClassId = v),
                        ),
                        const SizedBox(height: 22),
                        SectionLabel('SUBMISSIONS (${filtered.length})'),
                        if (filtered.isEmpty)
                          EmptyStateCard(
                            icon: Icons.insights_outlined,
                            title: _attempts.isEmpty
                                ? 'No test submissions yet'
                                : 'No matching attempts',
                            subtitle: _attempts.isEmpty
                                ? 'Student scores and written responses will appear here once tests are submitted.'
                                : 'Try clearing your search or programme filter.',
                          )
                        else
                          ...filtered.map(_attemptCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _attemptCard(Map<String, dynamic> attempt) {
    final student = _studentsById[attempt['student_id']?.toString() ?? ''];
    final test = _testsById[attempt['test_id']?.toString() ?? ''];
    final subject = _subjectsById[test?['subject_id']?.toString() ?? ''];

    final name = (student?['full_name'] ?? '').toString().trim();
    final email = (student?['email'] ?? '').toString();
    final display = name.isEmpty ? (email.isEmpty ? 'Unknown student' : email) : name;

    final classId = subject?['class_id']?.toString() ??
        student?['assigned_class_id']?.toString();
    final className = classId == null ? null : _classNamesById[classId];

    final score = (attempt['mcq_score'] as num?)?.toInt() ?? 0;
    final total = (attempt['mcq_total'] as num?)?.toInt() ?? 0;
    final pct = AppFormatters.scorePercent(score, total);

    final scoreColor = total == 0
        ? AppColors.violet
        : pct >= 75
            ? AppColors.success
            : pct >= 45
                ? AppColors.warning
                : AppColors.danger;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _openAttempt(attempt),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AvatarBadge(name: name, fallback: email, size: 42, radius: 13),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.heading(size: 14.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    test?['title']?.toString() ?? 'Deleted test',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (className != null) className,
                      if (subject?['name'] != null) subject!['name'].toString(),
                      AppFormatters.formatTimestamp(attempt['submitted_at']),
                    ].join(' • '),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(
              label: total == 0 ? 'Written' : '$score/$total ($pct%)',
              color: scoreColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminAttemptReviewScreen extends StatefulWidget {
  final Map<String, dynamic> attempt;
  final String studentDisplay;
  final String studentEmail;
  final String testTitle;
  final String subjectName;

  const _AdminAttemptReviewScreen({
    required this.attempt,
    required this.studentDisplay,
    required this.studentEmail,
    required this.testTitle,
    required this.subjectName,
  });

  @override
  State<_AdminAttemptReviewScreen> createState() =>
      _AdminAttemptReviewScreenState();
}

class _AdminAttemptReviewScreenState extends State<_AdminAttemptReviewScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  bool _resetting = false;
  String? _error;

  List<Map<String, dynamic>> _questions = [];
  Map<String, Map<String, dynamic>> _answersByQuestionId = {};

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
        _supabase
            .from('test_questions')
            .select()
            .eq('test_id', widget.attempt['test_id'])
            .order('question_order'),
        _supabase
            .from('test_answers')
            .select()
            .eq('attempt_id', widget.attempt['id']),
      ]);

      if (!mounted) return;

      final questions = List<Map<String, dynamic>>.from(results[0]);
      final answers = List<Map<String, dynamic>>.from(results[1]);

      setState(() {
        _questions = questions;
        _answersByQuestionId = {
          for (final a in answers) a['question_id'].toString(): a,
        };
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

  Future<void> _resetAttempt() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Reset this attempt?',
      message:
          'Delete ${widget.studentDisplay}\'s submission for "${widget.testTitle}"? This cannot be undone.',
      confirmLabel: 'Reset attempt',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _resetting = true);
    try {
      final attemptId = widget.attempt['id'];
      await _supabase.from('test_answers').delete().eq('attempt_id', attemptId);
      await _supabase.from('test_attempts').delete().eq('id', attemptId);
      if (!mounted) return;
      showAppSnackBar(context, 'Attempt reset successfully', isSuccess: true);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _resetting = false);
      showAppSnackBar(
        context,
        'Could not reset attempt: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  String _optionText(Map<String, dynamic> q, String? key) {
    if (key == null) return 'Not answered';
    final text = (q['option_$key'] ?? '').toString();
    return '${key.toUpperCase()}. $text';
  }

  @override
  Widget build(BuildContext context) {
    final score = (widget.attempt['mcq_score'] as num?)?.toInt() ?? 0;
    final total = (widget.attempt['mcq_total'] as num?)?.toInt() ?? 0;
    final pct = AppFormatters.scorePercent(score, total);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ATTEMPT REVIEW'),
        actions: [
          IconButton(
            tooltip: 'Reset attempt',
            onPressed: _resetting ? null : _resetAttempt,
            icon: _resetting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                  ),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load attempt details.\n$_error',
                    onRetry: _load,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 36),
                    children: [
                      GlassCard(
                        glow: true,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.studentDisplay,
                                        style: AppFonts.heading(size: 18),
                                      ),
                                      if (widget.studentEmail.isNotEmpty)
                                        Text(
                                          widget.studentEmail,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: total == 0
                                      ? 'Written'
                                      : '$score / $total ($pct%)',
                                  color: total == 0
                                      ? AppColors.violet
                                      : pct >= 75
                                          ? AppColors.success
                                          : pct >= 45
                                              ? AppColors.warning
                                              : AppColors.danger,
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Text(
                              widget.testTitle,
                              style: AppFonts.heading(size: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.subjectName} • ${AppFormatters.formatTimestamp(widget.attempt['submitted_at'])}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionLabel('ANSWERS (${_questions.length})'),
                      if (_questions.isEmpty)
                        const EmptyStateCard(
                          icon: Icons.quiz_outlined,
                          title: 'Questions unavailable',
                          subtitle:
                              'The questions for this test were removed or could not be found.',
                        )
                      else
                        for (var i = 0; i < _questions.length; i++)
                          _answerCard(i + 1, _questions[i]),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _resetting ? null : _resetAttempt,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.4),
                          ),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('Reset this attempt'),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _answerCard(int number, Map<String, dynamic> q) {
    final answer = _answersByQuestionId[q['id'].toString()];
    final isMcq = q['question_type'] == 'mcq';
    final marks = AppFormatters.parseMarks(q['marks']);

    if (isMcq) {
      final picked =
          AppFormatters.normalizeMcqOption(answer?['selected_option']);
      final correct = AppFormatters.normalizeMcqOption(q['correct_option']);
      final isRight = picked != null && picked == correct;

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Q$number. ${q['question_text'] ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isRight
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: isRight ? AppColors.success : AppColors.danger,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Student answer: ${_optionText(q, picked)}',
                style: TextStyle(
                  color: isRight ? AppColors.success : AppColors.danger,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (!isRight) ...[
                const SizedBox(height: 4),
                Text(
                  'Correct answer: ${_optionText(q, correct)}',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final written = (answer?['written_answer'] ?? '').toString().trim();
    final model = (q['model_answer'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q$number. ${q['question_text'] ?? ''}  [$marks mark${marks == 1 ? '' : 's'}]',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'STUDENT ANSWER',
              style: TextStyle(
                color: AppColors.violet,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              written.isEmpty ? 'Not answered' : written,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                height: 1.45,
              ),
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
              SelectableText(
                model,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
