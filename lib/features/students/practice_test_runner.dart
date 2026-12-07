import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

enum _SectionFilter { all, mcq, written }

/// Unified calm test runner supporting both:
/// - **Bundled SHIKHAR Programme Practice Tests** (local instant grading + model answers / NDA explanations)
/// - **Live School Supabase Tests** (persists to `test_attempts` & `test_answers`)
class PracticeTestRunnerScreen extends StatefulWidget {
  final String title;
  final String subjectName;
  final String chapterTitle;
  final String? subtitle;
  final String? tierLabel;
  final Color accent;
  final List<CurriculumQuestion> questions;

  /// When non-null, submits attempt and answers to Supabase tables.
  final String? supabaseTestId;

  const PracticeTestRunnerScreen({
    super.key,
    required this.title,
    required this.subjectName,
    required this.chapterTitle,
    required this.accent,
    required this.questions,
    this.subtitle,
    this.tierLabel,
    this.supabaseTestId,
  });

  /// Convenience builder for a bundled [CurriculumTest].
  factory PracticeTestRunnerScreen.fromPack({
    required CurriculumTest test,
    required String subjectName,
    required String chapterTitle,
    required Color accent,
  }) {
    return PracticeTestRunnerScreen(
      title: test.title,
      subjectName: subjectName,
      chapterTitle: chapterTitle,
      subtitle: test.description,
      tierLabel: test.tier,
      accent: accent,
      questions: test.questions,
    );
  }

  /// Convenience builder from Supabase `test_questions` rows.
  factory PracticeTestRunnerScreen.fromSupabase({
    required String testId,
    required String title,
    required String subjectName,
    required String chapterTitle,
    required Color accent,
    required List<Map<String, dynamic>> questionRows,
    String? subtitle,
    String? tierLabel,
  }) {
    final parsed = <CurriculumQuestion>[];
    for (var i = 0; i < questionRows.length; i++) {
      final r = questionRows[i];
      parsed.add(
        CurriculumQuestion(
          order: (r['question_order'] as num?)?.toInt() ?? (i + 1),
          type: (r['question_type']?.toString() ?? 'mcq').toLowerCase(),
          text: r['question_text']?.toString() ?? '',
          a: r['option_a']?.toString(),
          b: r['option_b']?.toString(),
          c: r['option_c']?.toString(),
          d: r['option_d']?.toString(),
          ans: r['correct_option']?.toString().toLowerCase(),
          model: r['model_answer']?.toString(),
          marks: (r['marks'] as num?)?.toInt() ?? 1,
        ),
      );
    }
    return PracticeTestRunnerScreen(
      title: title,
      subjectName: subjectName,
      chapterTitle: chapterTitle,
      subtitle: subtitle,
      tierLabel: tierLabel,
      accent: accent,
      questions: parsed,
      supabaseTestId: testId,
    );
  }

  @override
  State<PracticeTestRunnerScreen> createState() =>
      _PracticeTestRunnerScreenState();
}

class _PracticeTestRunnerScreenState extends State<PracticeTestRunnerScreen> {
  final Map<int, String> _selectedMcq = {};
  final Map<int, TextEditingController> _writtenControllers = {};
  final Set<int> _selfCheckedWritten = {};
  final Set<int> _revealedModels = {};

  _SectionFilter _filter = _SectionFilter.all;
  bool _submitted = false;
  bool _submitting = false;
  int _mcqCorrect = 0;
  int _mcqTotal = 0;

  late final List<(int idx, CurriculumQuestion q)> _mcqs;
  late final List<(int idx, CurriculumQuestion q)> _writtens;

  @override
  void initState() {
    super.initState();
    _mcqs = [];
    _writtens = [];
    for (var i = 0; i < widget.questions.length; i++) {
      final q = widget.questions[i];
      if (q.isMcq) {
        _mcqs.add((i, q));
      } else {
        _writtens.add((i, q));
        _writtenControllers[i] = TextEditingController();
      }
    }
    _mcqTotal = _mcqs.length;
  }

  @override
  void dispose() {
    for (final ctrl in _writtenControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  bool get _hasAnyInput {
    if (_selectedMcq.isNotEmpty) return true;
    for (final ctrl in _writtenControllers.values) {
      if (ctrl.text.trim().isNotEmpty) return true;
    }
    return false;
  }

  int get _writtenAnsweredCount {
    var count = 0;
    for (final ctrl in _writtenControllers.values) {
      if (ctrl.text.trim().isNotEmpty) count++;
    }
    return count;
  }

  int get _totalMarks =>
      widget.questions.fold(0, (sum, q) => sum + q.marks);

  Future<bool> _confirmExit() async {
    if (_submitted || !_hasAnyInput) return true;
    return showConfirmDialog(
      context,
      title: 'Leave this test?',
      message:
          'Your current answers have not been submitted yet. Leaving now will clear them.',
      confirmLabel: 'Leave test',
      destructive: true,
    );
  }

  Future<void> _submitTest() async {
    final unansweredMcq = _mcqs.length - _selectedMcq.length;
    final unansweredWr = _writtens.length - _writtenAnsweredCount;

    final note = (unansweredMcq > 0 || unansweredWr > 0)
        ? 'You still have '
            '${unansweredMcq > 0 ? '$unansweredMcq unanswered MCQ${unansweredMcq == 1 ? '' : 's'}' : ''}'
            '${unansweredMcq > 0 && unansweredWr > 0 ? ' and ' : ''}'
            '${unansweredWr > 0 ? '$unansweredWr blank written question${unansweredWr == 1 ? '' : 's'}' : ''}. '
            'Submit anyway to review answers and model solutions?'
        : 'Ready to submit and review your MCQ score and written model answers?';

    final confirmed = await showConfirmDialog(
      context,
      title: 'Submit Test',
      message: note,
      confirmLabel: 'Submit',
    );
    if (!confirmed || !mounted) return;

    setState(() => _submitting = true);

    var correct = 0;
    for (final entry in _mcqs) {
      final sel = _selectedMcq[entry.$1];
      if (sel != null && sel == (entry.$2.ans ?? '').toLowerCase()) {
        correct++;
      }
    }

    final testId = widget.supabaseTestId;
    if (testId != null) {
      try {
        final db = Supabase.instance.client;
        final user = db.auth.currentUser;
        if (user == null) {
          throw Exception('Please sign in again to submit.');
        }

        // Load real question IDs for this live test so answers link cleanly.
        final qRows = List<Map<String, dynamic>>.from(
          await db
              .from('test_questions')
              .select('id, question_order, question_type, correct_option')
              .eq('test_id', testId)
              .order('question_order'),
        );

        final attempt = await db
            .from('test_attempts')
            .insert({
              'test_id': testId,
              'student_id': user.id,
              'mcq_score': correct,
              'mcq_total': _mcqTotal,
              'status': 'submitted',
              'submitted_at': DateTime.now().toUtc().toIso8601String(),
            })
            .select('id')
            .single();

        final attemptId = attempt['id'].toString();
        final answerRows = <Map<String, dynamic>>[];
        final count = qRows.length < widget.questions.length
            ? qRows.length
            : widget.questions.length;

        for (var i = 0; i < count; i++) {
          final q = widget.questions[i];
          final qRow = qRows[i];
          if (q.isMcq) {
            final sel = _selectedMcq[i];
            final expected = (qRow['correct_option']?.toString() ?? q.ans ?? '')
                .toLowerCase();
            answerRows.add({
              'attempt_id': attemptId,
              'question_id': qRow['id'],
              'selected_option': sel,
              'is_correct': sel != null && sel == expected,
            });
          } else {
            final text = _writtenControllers[i]?.text.trim() ?? '';
            answerRows.add({
              'attempt_id': attemptId,
              'question_id': qRow['id'],
              'written_answer': text.isEmpty ? null : text,
            });
          }
        }

        if (answerRows.isNotEmpty) {
          await db.from('test_answers').insert(answerRows);
        }
      } catch (e) {
        if (!mounted) return;
        setState(() => _submitting = false);
        showAppSnackBar(
          context,
          'Could not save attempt: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = true;
      _mcqCorrect = correct;
      _filter = _SectionFilter.all;
      // Reveal all written model answers automatically for calm self-check.
      for (final entry in _writtens) {
        _revealedModels.add(entry.$1);
      }
    });
  }

  void _resetForRetry() {
    setState(() {
      _selectedMcq.clear();
      for (final c in _writtenControllers.values) {
        c.clear();
      }
      _selfCheckedWritten.clear();
      _revealedModels.clear();
      _submitted = false;
      _mcqCorrect = 0;
      _filter = _SectionFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalQ = widget.questions.length;
    final answeredTotal = _selectedMcq.length + _writtenAnsweredCount;
    final showMcq =
        _filter == _SectionFilter.all || _filter == _SectionFilter.mcq;
    final showWritten =
        _filter == _SectionFilter.all || _filter == _SectionFilter.written;

    return PopScope(
      canPop: _submitted || !_hasAnyInput,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmExit();
        if (ok && context.mounted) {
          Navigator.of(context).pop(_submitted);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              final ok = await _confirmExit();
              if (ok && context.mounted) {
                Navigator.of(context).pop(_submitted);
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.subjectName,
                style: TextStyle(
                  color: widget.accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.heading(size: 15.5),
              ),
            ],
          ),
          actions: [
            if (_submitted && widget.supabaseTestId == null)
              TextButton.icon(
                onPressed: _resetForRetry,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Retry'),
              ),
          ],
        ),
        body: AppBackground(
          tintColor: widget.accent,
          quiet: true,
          child: Column(
            children: [
              if (totalQ > 0)
                LinearProgressIndicator(
                  value: _submitted ? 1.0 : (answeredTotal / totalQ),
                  minHeight: 3.5,
                  backgroundColor: widget.accent.withValues(alpha: 0.12),
                  color: _submitted ? AppColors.success : widget.accent,
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_submitted) _buildResultSummary(),
                            if (!_submitted) _buildHeaderCard(answeredTotal),
                            const SizedBox(height: 14),
                            _buildFilterBar(),
                            const SizedBox(height: 16),
                            if (showMcq && _mcqs.isNotEmpty) ...[
                              _sectionHeader(
                                'Section A · Multiple Choice',
                                '${_mcqs.length} questions · 1 mark each',
                                Icons.radio_button_checked_rounded,
                              ),
                              const SizedBox(height: 10),
                              for (var pos = 0; pos < _mcqs.length; pos++)
                                _buildMcqCard(
                                  pos + 1,
                                  _mcqs[pos].$1,
                                  _mcqs[pos].$2,
                                ),
                              const SizedBox(height: 12),
                            ],
                            if (showWritten && _writtens.isNotEmpty) ...[
                              _sectionHeader(
                                'Section B · Written Questions',
                                '${_writtens.length} questions · Self-check with model answers',
                                Icons.edit_note_rounded,
                              ),
                              const SizedBox(height: 10),
                              for (var pos = 0; pos < _writtens.length; pos++)
                                _buildWrittenCard(
                                  _mcqs.length + pos + 1,
                                  _writtens[pos].$1,
                                  _writtens[pos].$2,
                                ),
                            ],
                            const SizedBox(height: 16),
                            if (!_submitted)
                              GradientButton(
                                label: widget.supabaseTestId != null
                                    ? 'Submit Official Test'
                                    : 'Submit & View Solutions',
                                icon: Icons.check_circle_outline_rounded,
                                isLoading: _submitting,
                                onPressed: _submitTest,
                              )
                            else
                              Row(
                                children: [
                                  if (widget.supabaseTestId == null) ...[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _resetForRetry,
                                        icon: const Icon(Icons.replay_rounded),
                                        label: const Text('Practice Again'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: widget.accent,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                      ),
                                      onPressed: () =>
                                          Navigator.of(context).pop(true),
                                      icon: const Icon(Icons.done_all_rounded),
                                      label: const Text('Back to Chapter'),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(int answeredTotal) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: widget.supabaseTestId != null
                    ? 'School Test'
                    : 'Practice Pack',
                color: widget.supabaseTestId != null
                    ? AppColors.success
                    : widget.accent,
              ),
              if (widget.tierLabel != null && widget.tierLabel!.isNotEmpty)
                StatusBadge(
                  label: widget.tierLabel!,
                  color: widget.accent,
                ),
              StatusBadge(
                label: '$_totalMarks marks total',
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.chapterTitle,
            style: AppFonts.heading(size: 16.5),
          ),
          if (widget.subtitle != null && widget.subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              widget.subtitle!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.spa_outlined,
                size: 16,
                color: widget.accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Answered $answeredTotal of ${widget.questions.length} · Take your time and read calmly.',
                  style: TextStyle(
                    color: widget.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultSummary() {
    final pct =
        _mcqTotal == 0 ? 100 : ((_mcqCorrect / _mcqTotal) * 100).round();
    final Color tone;
    final String headline;
    if (pct >= 80) {
      tone = AppColors.success;
      headline = 'Calm, accurate work!';
    } else if (pct >= 50) {
      tone = widget.accent;
      headline = 'Solid progress — review the highlights below.';
    } else {
      tone = AppColors.warning;
      headline = 'Good practice run — check the notes and try again.';
    }

    return GlassCard(
      glow: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: tone.withValues(alpha: 0.35)),
                ),
                alignment: Alignment.center,
                child: Text(
                  _mcqTotal > 0 ? '$pct%' : 'Done',
                  style: AppFonts.heading(
                    size: _mcqTotal > 0 ? 20 : 15,
                    weight: FontWeight.w800,
                    color: tone,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: AppFonts.heading(size: 16.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.supabaseTestId != null
                          ? 'Your school test attempt has been saved.'
                          : 'Practice completed — model answers are open below.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (_mcqTotal > 0)
                StatusBadge(
                  label: 'MCQ: $_mcqCorrect / $_mcqTotal correct',
                  color: tone,
                ),
              if (_writtens.isNotEmpty)
                StatusBadge(
                  label:
                      'Written self-checked: ${_selfCheckedWritten.length} / ${_writtens.length}',
                  color: widget.accent,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    Widget chip(_SectionFilter f, String label) {
      final active = _filter == f;
      return ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => setState(() => _filter = f),
        selectedColor: widget.accent.withValues(alpha: 0.16),
        backgroundColor: AppColors.surface,
        side: BorderSide(
          color: active ? widget.accent : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: active ? widget.accent : AppColors.textSecondary,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12.5,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        chip(_SectionFilter.all, 'All (${widget.questions.length})'),
        if (_mcqs.isNotEmpty)
          chip(_SectionFilter.mcq, 'Section A · MCQ (${_mcqs.length})'),
        if (_writtens.isNotEmpty)
          chip(
            _SectionFilter.written,
            'Section B · Written (${_writtens.length})',
          ),
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: widget.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: widget.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppFonts.heading(size: 14.5, color: widget.accent),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMcqCard(int displayNum, int qIdx, CurriculumQuestion q) {
    final selected = _selectedMcq[qIdx];
    final correctOpt = (q.ans ?? '').toLowerCase();
    final isRight = _submitted && selected == correctOpt;
    final options = <(String key, String label, String? text)>[
      ('a', 'A', q.a),
      ('b', 'B', q.b),
      ('c', 'C', q.c),
      ('d', 'D', q.d),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: 'Q$displayNum',
                  color: widget.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  '${q.marks} mark${q.marks == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_submitted)
                  StatusBadge(
                    label: selected == null
                        ? 'Skipped'
                        : (isRight ? 'Correct' : 'Review'),
                    color: selected == null
                        ? AppColors.textSecondary
                        : (isRight ? AppColors.success : AppColors.danger),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              q.text,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.8,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            for (final opt in options)
              if (opt.$3 != null && opt.$3!.trim().isNotEmpty)
                _buildOptionTile(
                  qIdx: qIdx,
                  optKey: opt.$1,
                  letter: opt.$2,
                  text: opt.$3!,
                  selected: selected,
                  correctOpt: correctOpt,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required int qIdx,
    required String optKey,
    required String letter,
    required String text,
    required String? selected,
    required String correctOpt,
  }) {
    final isSelected = selected == optKey;
    final isCorrectOpt = _submitted && optKey == correctOpt;
    final isWrongPick = _submitted && isSelected && optKey != correctOpt;

    Color borderColor = AppColors.border;
    Color bgColor = AppColors.surfaceMuted.withValues(alpha: 0.45);
    Color badgeBg = AppColors.surface;
    Color badgeText = AppColors.textSecondary;

    if (isCorrectOpt) {
      borderColor = AppColors.success;
      bgColor = AppColors.success.withValues(alpha: 0.10);
      badgeBg = AppColors.success;
      badgeText = Colors.white;
    } else if (isWrongPick) {
      borderColor = AppColors.danger;
      bgColor = AppColors.danger.withValues(alpha: 0.09);
      badgeBg = AppColors.danger;
      badgeText = Colors.white;
    } else if (isSelected) {
      borderColor = widget.accent;
      bgColor = widget.accent.withValues(alpha: 0.10);
      badgeBg = widget.accent;
      badgeText = Colors.white;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _submitted
            ? null
            : () => setState(() => _selectedMcq[qIdx] = optKey),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: (isSelected || isCorrectOpt) ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (isSelected || isCorrectOpt || isWrongPick)
                        ? Colors.transparent
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  letter,
                  style: TextStyle(
                    color: badgeText,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (isCorrectOpt)
                const Padding(
                  padding: EdgeInsets.only(left: 6, top: 2),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.success,
                  ),
                )
              else if (isWrongPick)
                const Padding(
                  padding: EdgeInsets.only(left: 6, top: 2),
                  child: Icon(
                    Icons.cancel_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWrittenCard(int displayNum, int qIdx, CurriculumQuestion q) {
    final ctrl = _writtenControllers[qIdx]!;
    final showModel = _revealedModels.contains(qIdx);
    final isChecked = _selfCheckedWritten.contains(qIdx);
    final hasModel = q.model != null && q.model!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: 'Q$displayNum · Written',
                  color: widget.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  '${q.marks} mark${q.marks == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_submitted && isChecked)
                  const StatusBadge(
                    label: 'Reviewed',
                    color: AppColors.success,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              q.text,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.8,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              enabled: !_submitted,
              minLines: 3,
              maxLines: 7,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _submitted
                    ? 'No written answer entered.'
                    : 'Write your step-by-step answer here...',
                filled: true,
                fillColor: AppColors.surfaceMuted.withValues(alpha: 0.5),
              ),
            ),
            if (hasModel && (_submitted || widget.supabaseTestId == null)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        if (showModel) {
                          _revealedModels.remove(qIdx);
                        } else {
                          _revealedModels.add(qIdx);
                        }
                      });
                    },
                    icon: Icon(
                      showModel
                          ? Icons.visibility_off_outlined
                          : Icons.lightbulb_outline_rounded,
                      size: 17,
                      color: widget.accent,
                    ),
                    label: Text(
                      showModel ? 'Hide Model Answer' : 'Show Model Answer',
                      style: TextStyle(color: widget.accent, fontSize: 12.8),
                    ),
                  ),
                  const Spacer(),
                  if (_submitted)
                    FilterChip(
                      label: const Text('Got it right'),
                      selected: isChecked,
                      selectedColor: AppColors.success.withValues(alpha: 0.16),
                      checkmarkColor: AppColors.success,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isChecked
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selfCheckedWritten.add(qIdx);
                          } else {
                            _selfCheckedWritten.remove(qIdx);
                          }
                        });
                      },
                    ),
                ],
              ),
              if (showModel)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border(
                      left: BorderSide(
                        color: AppColors.success.withValues(alpha: 0.8),
                        width: 3,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MODEL ANSWER',
                        style: TextStyle(
                          color: AppColors.success,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SelectableText(
                        q.model!,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.6,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
