import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

final _db = Supabase.instance.client;

class _Pick {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function() next;

  const _Pick({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.next,
  });
}

class _PickScreen extends StatefulWidget {
  final String title;
  final String heading;
  final String emptyText;
  final Future<List<_Pick>> Function() load;

  const _PickScreen({
    required this.title,
    required this.heading,
    required this.emptyText,
    required this.load,
  });

  @override
  State<_PickScreen> createState() => _PickScreenState();
}

class _PickScreenState extends State<_PickScreen> {
  late Future<List<_Pick>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  Future<void> _reload() async {
    setState(() => _future = widget.load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppBackground(
        child: FutureBuilder<List<_Pick>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not load.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              );
            }

            final items = snapshot.data ?? [];

            return RefreshIndicator(
              color: AppColors.cyan,
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  Text(
                    widget.heading,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (items.isEmpty)
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        widget.emptyText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => item.next()),
                        ),
                        child: Row(
                          children: [
                            _iconTile(item.icon),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                  if (item.subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      item.subtitle,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: AppColors.cyan,
                              size: 15,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

Widget _iconTile(IconData icon) {
  return Container(
    height: 46,
    width: 46,
    decoration: BoxDecoration(
      gradient: AppGradients.primary,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: Colors.white, size: 22),
  );
}

/// Entry point: classes -> subjects -> tests
class StudentTestsHome extends StatelessWidget {
  const StudentTestsHome({super.key});

  static Future<List<_Pick>> _load() async {
    final data = await _db
        .from('learning_classes')
        .select()
        .eq('is_active', true)
        .order('name');

    return List<Map<String, dynamic>>.from(data).map((c) {
      return _Pick(
        title: c['name'].toString(),
        subtitle: 'Open subjects',
        icon: Icons.school_outlined,
        next: () => _TestSubjects(
          classId: c['id'].toString(),
          className: c['name'].toString(),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _PickScreen(
      title: 'TEST CORNER',
      heading: 'Choose your class',
      emptyText: 'No classes available yet.',
      load: _load,
    );
  }
}

class _TestSubjects extends StatelessWidget {
  final String classId;
  final String className;

  const _TestSubjects({required this.classId, required this.className});

  Future<List<_Pick>> _load() async {
    final data = await _db
        .from('learning_subjects')
        .select()
        .eq('class_id', classId)
        .eq('is_active', true)
        .order('name');

    return List<Map<String, dynamic>>.from(data).map((s) {
      return _Pick(
        title: s['name'].toString(),
        subtitle: 'View tests',
        icon: Icons.quiz_outlined,
        next: () => _TestListScreen(
          subjectId: s['id'].toString(),
          subjectName: s['name'].toString(),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _PickScreen(
      title: className.toUpperCase(),
      heading: 'Subjects',
      emptyText: 'No subjects added yet.',
      load: _load,
    );
  }
}

class _TestListScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const _TestListScreen({
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<_TestListScreen> createState() => _TestListScreenState();
}

class _TestListScreenState extends State<_TestListScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> tests = [];
  final Map<String, int> attemptCount = {};
  final Map<String, int> bestScore = {};
  final Map<String, int> bestTotal = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final data = await _db
          .from('learning_tests')
          .select()
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('created_at');

      final list = List<Map<String, dynamic>>.from(data);

      attemptCount.clear();
      bestScore.clear();
      bestTotal.clear();

      final user = _db.auth.currentUser;

      if (list.isNotEmpty && user != null) {
        final ids = list.map((t) => t['id'].toString()).toList();

        final attempts = await _db
            .from('test_attempts')
            .select('test_id, mcq_score, mcq_total')
            .eq('student_id', user.id)
            .inFilter('test_id', ids);

        for (final a in List<Map<String, dynamic>>.from(attempts)) {
          final id = a['test_id'].toString();
          final score = (a['mcq_score'] as num?)?.toInt() ?? 0;
          final total = (a['mcq_total'] as num?)?.toInt() ?? 0;

          attemptCount[id] = (attemptCount[id] ?? 0) + 1;

          if (!bestScore.containsKey(id) || score > bestScore[id]!) {
            bestScore[id] = score;
            bestTotal[id] = total;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        tests = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  String _typeLabel(Map<String, dynamic> test) {
    final type = (test['test_type'] ?? 'practice').toString();
    if (type.isEmpty) return 'Practice';
    return type[0].toUpperCase() + type.substring(1);
  }

  Future<void> _open(Map<String, dynamic> test) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _TakeTestScreen(test: test)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subjectName.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load tests.\n$error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.cyan,
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(18),
                      children: [
                        const Text(
                          'Tests',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (tests.isEmpty)
                          const GlassCard(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No tests published yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ...tests.map((test) {
                          final id = test['id'].toString();
                          final tries = attemptCount[id] ?? 0;

                          final status = tries == 0
                              ? 'Not attempted'
                              : 'Best MCQ score: ${bestScore[id]}/${bestTotal[id]}'
                                  '  •  $tries attempt${tries == 1 ? '' : 's'}';

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GlassCard(
                              onTap: () => _open(test),
                              child: Row(
                                children: [
                                  _iconTile(Icons.quiz_outlined),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          test['title']?.toString() ??
                                              'Untitled test',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${_typeLabel(test)}  •  $status',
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
                                    color: AppColors.cyan,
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

class _TakeTestScreen extends StatefulWidget {
  final Map<String, dynamic> test;

  const _TakeTestScreen({required this.test});

  @override
  State<_TakeTestScreen> createState() => _TakeTestScreenState();
}

class _TakeTestScreenState extends State<_TakeTestScreen> {
  bool loading = true;
  bool submitting = false;
  String? error;

  List<Map<String, dynamic>> questions = [];
  final Map<String, String> selected = {};
  final Map<String, TextEditingController> written = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in written.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _db
          .from('test_questions')
          .select()
          .eq('test_id', widget.test['id'])
          .order('question_order');

      final list = List<Map<String, dynamic>>.from(data);

      for (final q in list) {
        if (q['question_type'] == 'written') {
          written[q['id'].toString()] = TextEditingController();
        }
      }

      if (!mounted) return;

      setState(() {
        questions = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  int get _answeredCount {
    var count = selected.length;
    for (final c in written.values) {
      if (c.text.trim().isNotEmpty) count++;
    }
    return count;
  }

  Future<bool> _confirmSubmit() async {
    final unanswered = questions.length - _answeredCount;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Submit test?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          unanswered > 0
              ? '$unanswered question(s) are unanswered. Submit anyway?'
              : 'You answered every question. Submit now?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep working'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<void> _submit() async {
    if (submitting) return;

    final user = _db.auth.currentUser;
    if (user == null) return;

    if (!await _confirmSubmit()) return;

    setState(() => submitting = true);

    try {
      var score = 0;
      var mcqTotal = 0;

      for (final q in questions) {
        if (q['question_type'] == 'mcq') {
          mcqTotal++;
          if (selected[q['id'].toString()] == q['correct_option']) {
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
          .select()
          .single();

      final writtenText = <String, String>{};
      final rows = <Map<String, dynamic>>[];

      for (final q in questions) {
        final id = q['id'].toString();

        if (q['question_type'] == 'mcq') {
          final pick = selected[id];
          rows.add({
            'attempt_id': attempt['id'],
            'question_id': q['id'],
            'selected_option': pick,
            'is_correct': pick == null ? false : pick == q['correct_option'],
          });
        } else {
          final text = written[id]?.text.trim() ?? '';
          writtenText[id] = text;
          rows.add({
            'attempt_id': attempt['id'],
            'question_id': q['id'],
            'written_answer': text,
          });
        }
      }

      if (rows.isNotEmpty) {
        await _db.from('test_answers').insert(rows);
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => _ResultScreen(
            title: widget.test['title']?.toString() ?? 'Test',
            questions: questions,
            selected: Map<String, String>.from(selected),
            written: writtenText,
            score: score,
            total: mcqTotal,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit: $e')),
      );
    }
  }

  Widget _mcqCard(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();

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
            Text(
              'Q$number. ${q['question_text']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ...options.entries.map((entry) {
              final isPicked = selected[id] == entry.key;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => selected[id] = entry.key),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isPicked
                          ? AppColors.violet.withValues(alpha: 0.25)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isPicked ? AppColors.cyan : AppColors.border,
                      ),
                    ),
                    child: Text(
                      '${entry.key.toUpperCase()}.  ${entry.value}',
                      style: const TextStyle(color: Colors.white),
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
    final marks = q['marks'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q$number. ${q['question_text']}'
              '${marks != null ? '  [$marks marks]' : ''}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: written[id],
              maxLines: 6,
              style: const TextStyle(color: Colors.white),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          (widget.test['title'] ?? 'Test').toString(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load questions.\n$error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : questions.isEmpty
                    ? const Center(
                        child: Text(
                          'This test has no questions yet.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          Text(
                            '${questions.length} questions',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (var i = 0; i < questions.length; i++)
                            questions[i]['question_type'] == 'mcq'
                                ? _mcqCard(i + 1, questions[i])
                                : _writtenCard(i + 1, questions[i]),
                          const SizedBox(height: 8),
                          GradientButton(
                            label: 'SUBMIT TEST',
                            isLoading: submitting,
                            onPressed: submitting ? null : _submit,
                          ),
                          const SizedBox(height: 30),
                        ],
                      ),
      ),
    );
  }
}

class _ResultScreen extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> questions;
  final Map<String, String> selected;
  final Map<String, String> written;
  final int score;
  final int total;

  const _ResultScreen({
    required this.title,
    required this.questions,
    required this.selected,
    required this.written,
    required this.score,
    required this.total,
  });

  String _optionText(Map<String, dynamic> q, String? key) {
    if (key == null) return 'Not answered';
    final text = (q['option_$key'] ?? '').toString();
    return '${key.toUpperCase()}.  $text';
  }

  Widget _mcqResult(int number, Map<String, dynamic> q) {
    final id = q['id'].toString();
    final picked = selected[id];
    final correct = q['correct_option']?.toString();
    final isRight = picked != null && picked == correct;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q$number. ${q['question_text']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your answer: ${_optionText(q, picked)}',
              style: TextStyle(
                color: isRight ? AppColors.success : AppColors.danger,
              ),
            ),
            if (!isRight) ...[
              const SizedBox(height: 4),
              Text(
                'Correct answer: ${_optionText(q, correct)}',
                style: const TextStyle(color: AppColors.success),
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
              'Q$number. ${q['question_text']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'YOUR ANSWER',
              style: TextStyle(
                color: AppColors.cyan,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              answer.isEmpty ? 'Not answered' : answer,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (model.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'MODEL ANSWER',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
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
    final percent = total == 0 ? 0 : ((score / total) * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'RESULT',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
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
                    ),
                  ),
                  const SizedBox(height: 12),
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        AppGradients.primary.createShader(bounds),
                    child: Text(
                      '$score / $total',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 46,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    total == 0
                        ? 'Written test submitted'
                        : 'MCQ score: $percent%',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Written answers are saved. Compare them with the '
                    'model answers below.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'REVIEW',
              style: TextStyle(
                color: AppColors.cyan,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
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
