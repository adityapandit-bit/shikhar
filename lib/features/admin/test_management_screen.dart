import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../ai/ai_assistant_screen.dart';

enum _TestStatusFilter { all, published, drafts }

class TestManagementScreen extends StatefulWidget {
  const TestManagementScreen({super.key});

  @override
  State<TestManagementScreen> createState() => _TestManagementScreenState();
}

class _TestManagementScreenState extends State<TestManagementScreen> {
  static const Map<String, String> _testTypes = {
    'practice': 'Practice',
    'chapter': 'Chapter Test',
    'quiz': 'Quiz',
    'mock': 'Mock Exam',
    'unit': 'Unit Test',
  };

  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _chapters = [];
  List<Map<String, dynamic>> _tests = [];
  Map<String, int> _questionCounts = {};

  String? _selectedClassId;
  String? _selectedSubjectId;
  _TestStatusFilter _statusFilter = _TestStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _supabase.from('learning_classes').select('id, name').order('name'),
        _supabase
            .from('learning_subjects')
            .select('id, name, class_id')
            .order('name'),
        _supabase
            .from('learning_chapters')
            .select('id, title, subject_id, chapter_number')
            .order('chapter_number'),
        _supabase
            .from('learning_tests')
            .select()
            .order('created_at', ascending: false),
        _supabase.from('test_questions').select('id, test_id'),
      ]);

      if (!mounted) return;

      final nextClasses = List<Map<String, dynamic>>.from(results[0]);
      final nextSubjects = List<Map<String, dynamic>>.from(results[1]);
      final nextChapters = List<Map<String, dynamic>>.from(results[2]);
      final nextTests = List<Map<String, dynamic>>.from(results[3]);
      final qRows = List<Map<String, dynamic>>.from(results[4]);

      final counts = <String, int>{};
      for (final row in qRows) {
        final testId = row['test_id']?.toString();
        if (testId != null) {
          counts[testId] = (counts[testId] ?? 0) + 1;
        }
      }

      final validClassId = AppFormatters.safeDropdownValue(
        _selectedClassId,
        nextClasses.map((e) => e['id'].toString()),
      );
      final validSubjectId = validClassId == null
          ? null
          : AppFormatters.safeDropdownValue(
              _selectedSubjectId,
              nextSubjects
                  .where((e) => e['class_id'].toString() == validClassId)
                  .map((e) => e['id'].toString()),
            );

      setState(() {
        _classes = nextClasses;
        _subjects = nextSubjects;
        _chapters = nextChapters;
        _tests = nextTests;
        _questionCounts = counts;
        _selectedClassId = validClassId;
        _selectedSubjectId = validSubjectId;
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

  List<Map<String, dynamic>> get _filteredSubjects => _selectedClassId == null
      ? []
      : _subjects
          .where((e) => e['class_id'].toString() == _selectedClassId)
          .toList();

  List<Map<String, dynamic>> _chaptersForSubject(String? subjectId) {
    if (subjectId == null) return [];
    return _chapters
        .where((e) => e['subject_id'].toString() == subjectId)
        .toList();
  }

  String _subjectLabel(Object? subjectId) {
    if (subjectId == null) return 'Unknown subject';
    final id = subjectId.toString();
    for (final s in _subjects) {
      if (s['id'].toString() == id) {
        final classId = s['class_id']?.toString();
        String? className;
        for (final c in _classes) {
          if (c['id'].toString() == classId) {
            className = c['name'].toString();
            break;
          }
        }
        return className == null
            ? s['name'].toString()
            : '$className • ${s['name']}';
      }
    }
    return 'Unknown subject';
  }

  String? _chapterTitle(Object? chapterId) {
    if (chapterId == null) return null;
    final id = chapterId.toString();
    for (final c in _chapters) {
      if (c['id'].toString() == id) return c['title'].toString();
    }
    return null;
  }

  List<Map<String, dynamic>> get _filteredTests {
    final classSubjectIds = _selectedClassId == null
        ? null
        : _subjects
            .where((s) => s['class_id'].toString() == _selectedClassId)
            .map((s) => s['id'].toString())
            .toSet();

    return _tests.where((t) {
      final sid = t['subject_id']?.toString();
      if (_selectedSubjectId != null && sid != _selectedSubjectId) {
        return false;
      } else if (classSubjectIds != null && !classSubjectIds.contains(sid)) {
        return false;
      }

      final published = t['is_published'] == true;
      switch (_statusFilter) {
        case _TestStatusFilter.all:
          return true;
        case _TestStatusFilter.published:
          return published;
        case _TestStatusFilter.drafts:
          return !published;
      }
    }).toList();
  }

  Future<void> _showTestDialog({Map<String, dynamic>? test}) async {
    final formKey = GlobalKey<FormState>();
    final titleC = TextEditingController(text: test?['title']?.toString() ?? '');
    final descC =
        TextEditingController(text: test?['description']?.toString() ?? '');

    var subjectId = test?['subject_id']?.toString() ?? _selectedSubjectId;
    var chapterId = test?['chapter_id']?.toString();
    final rawType = (test?['test_type'] ?? 'practice').toString().toLowerCase();
    var testType = _testTypes.containsKey(rawType) ? rawType : 'practice';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) {
          final availableChapters = _chaptersForSubject(subjectId);
          final safeChapterId = AppFormatters.safeDropdownValue(
            chapterId,
            availableChapters.map((e) => e['id'].toString()),
          );

          return AlertDialog(
            title: Text(test == null ? 'Create test' : 'Edit test'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: titleC,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Test title',
                        hintText: 'e.g. Polynomials Practice Test',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Title is required'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: descC,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const SectionLabel(
                      'SUBJECT',
                      padding: EdgeInsets.only(bottom: 6),
                    ),
                    AppDropdown(
                      value: subjectId,
                      hint: 'Choose a subject',
                      items: _subjects
                          .map(
                            (s) => MapEntry(
                              s['id'].toString(),
                              _subjectLabel(s['id']),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDialog(() {
                        subjectId = v;
                        chapterId = null;
                      }),
                    ),
                    const SizedBox(height: 14),
                    const SectionLabel(
                      'CHAPTER (OPTIONAL)',
                      padding: EdgeInsets.only(bottom: 6),
                    ),
                    AppDropdown(
                      value: safeChapterId,
                      hint: 'Full subject / no specific chapter',
                      allowNull: true,
                      nullLabel: 'No specific chapter',
                      items: availableChapters
                          .map(
                            (c) => MapEntry(
                              c['id'].toString(),
                              c['title'].toString(),
                            ),
                          )
                          .toList(),
                      onChanged: subjectId == null
                          ? null
                          : (v) => setDialog(() => chapterId = v),
                    ),
                    const SizedBox(height: 14),
                    const SectionLabel(
                      'TEST TYPE',
                      padding: EdgeInsets.only(bottom: 6),
                    ),
                    AppDropdown(
                      value: testType,
                      hint: 'Test type',
                      items: _testTypes.entries.toList(),
                      onChanged: (v) {
                        if (v != null) setDialog(() => testType = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  if (subjectId == null) {
                    showAppSnackBar(
                      dialogContext,
                      'Please choose a subject.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    final title = titleC.text.trim();
    final desc = descC.text.trim();
    titleC.dispose();
    descC.dispose();
    if (ok != true || title.isEmpty || subjectId == null) return;

    try {
      if (test == null) {
        final created = await _supabase
            .from('learning_tests')
            .insert({
              'subject_id': subjectId,
              'chapter_id': chapterId,
              'title': title,
              'description': desc,
              'test_type': testType,
              'is_published': false,
            })
            .select()
            .single();

        if (!mounted) return;
        showAppSnackBar(context, 'Test created as draft', isSuccess: true);
        await _loadData();
        if (!mounted) return;
        await _openQuestions(Map<String, dynamic>.from(created));
      } else {
        await _supabase.from('learning_tests').update({
          'subject_id': subjectId,
          'chapter_id': chapterId,
          'title': title,
          'description': desc,
          'test_type': testType,
        }).eq('id', test['id']);
        if (mounted) {
          showAppSnackBar(context, 'Test updated', isSuccess: true);
        }
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save test: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _togglePublish(Map<String, dynamic> test) async {
    final next = test['is_published'] != true;
    final id = test['id'].toString();
    final count = _questionCounts[id] ?? 0;

    if (next && count == 0) {
      showAppSnackBar(
        context,
        'Add at least one question before publishing this test.',
      );
      return;
    }

    try {
      await _supabase
          .from('learning_tests')
          .update({'is_published': next})
          .eq('id', test['id']);
      if (mounted) {
        showAppSnackBar(
          context,
          next ? 'Test published for students' : 'Test moved to draft',
          isSuccess: next,
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Update failed: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteTest(Map<String, dynamic> test) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete test?',
      message:
          'Permanently delete "${test['title'] ?? 'this test'}" along with all its questions and student attempts?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _supabase.from('learning_tests').delete().eq('id', test['id']);
      if (mounted) showAppSnackBar(context, 'Test deleted');
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Delete failed: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _openFiveTestScaffolder() async {
    if (_chapters.isEmpty) {
      showAppSnackBar(
        context,
        'Create at least one chapter first to scaffold a 5-test pack.',
      );
      return;
    }

    String? subjectId = _selectedSubjectId ??
        (_subjects.isNotEmpty ? _subjects.first['id'].toString() : null);
    List<Map<String, dynamic>> chsForSub(String? sid) => sid == null
        ? []
        : _chapters.where((c) => c['subject_id'].toString() == sid).toList();
    final initChs = chsForSub(subjectId);
    String? chapterId =
        initChs.isNotEmpty ? initChs.first['id'].toString() : null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final chs = chsForSub(subjectId);
          return AlertDialog(
            title: const Text('Create 5-Test Chapter Pack'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Creates 5 draft tests for a chapter: Foundation, NCERT Mastery, Application, Board Pattern, and Challenge.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: AppFormatters.safeDropdownValue(
                    subjectId,
                    _subjects.map((s) => s['id'].toString()),
                  ),
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: _subjects
                      .map(
                        (s) => DropdownMenuItem(
                          value: s['id'].toString(),
                          child: Text(s['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setDlg(() {
                      subjectId = v;
                      final next = chsForSub(v);
                      chapterId =
                          next.isNotEmpty ? next.first['id'].toString() : null;
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: AppFormatters.safeDropdownValue(
                    chapterId,
                    chs.map((c) => c['id'].toString()),
                  ),
                  decoration: const InputDecoration(labelText: 'Chapter'),
                  items: chs
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['id'].toString(),
                          child: Text(
                            'Ch ${c['chapter_number'] ?? ''}: ${c['title']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDlg(() => chapterId = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: subjectId == null || chapterId == null
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Create 5 Drafts'),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true || subjectId == null || chapterId == null || !mounted) {
      return;
    }

    String chapterTitle = 'Chapter';
    for (final c in _chapters) {
      if (c['id'].toString() == chapterId) {
        chapterTitle = c['title']?.toString() ?? 'Chapter';
        break;
      }
    }

    const tiers = [
      (1, 'Foundation', 'practice'),
      (2, 'NCERT Mastery', 'chapter'),
      (3, 'Application', 'quiz'),
      (4, 'Board Pattern', 'unit'),
      (5, 'Challenge', 'mock'),
    ];

    try {
      final rows = tiers
          .map(
            (t) => {
              'subject_id': subjectId,
              'chapter_id': chapterId,
              'title': '$chapterTitle — Test ${t.$1}: ${t.$2}',
              'description':
                  'Tier ${t.$1} (${t.$2}) chapter test — ready for 10 MCQ + 10 Written questions.',
              'test_type': t.$3,
              'is_published': false,
            },
          )
          .toList();
      await _supabase.from('learning_tests').insert(rows);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Created 5 draft tests for "$chapterTitle".',
        isSuccess: true,
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not scaffold tests: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  Future<void> _openQuestions(Map<String, dynamic> test) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _TestQuestionsScreen(
          test: test,
          subjectLabel: _subjectLabel(test['subject_id']),
        ),
      ),
    );
    if (mounted) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final drafts = _tests.where((t) => t['is_published'] != true).length;
    final published = _tests.length - drafts;
    final visibleTests = _filteredTests;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TEST CORNER'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: _loading || _error != null || _subjects.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showTestDialog(),
              icon: const Icon(Icons.add),
              label: const Text('New test'),
            ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load tests.\n$_error',
                    onRetry: _loadData,
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
                      children: [
                        Text(
                          'Manage tests',
                          style: AppFonts.heading(
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Create, edit and publish tests — including drafts generated by SHIKHAR AI.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const AiAssistantScreen(),
                                  ),
                                );
                                if (mounted) _loadData();
                              },
                              icon: const Icon(
                                Icons.auto_awesome_outlined,
                                size: 17,
                              ),
                              label: const Text('Ask SHIKHAR AI'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _openFiveTestScaffolder,
                              icon: const Icon(
                                Icons.library_add_outlined,
                                size: 17,
                              ),
                              label: const Text('Create 5-Test Pack'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 118,
                          child: Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Total',
                                  value: _tests.length.toString(),
                                  icon: Icons.assignment_outlined,
                                  accent: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Published',
                                  value: published.toString(),
                                  icon: Icons.public,
                                  accent: AppColors.success,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Drafts',
                                  value: drafts.toString(),
                                  icon: Icons.edit_note_rounded,
                                  accent: AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: AppDropdown(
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
                                onChanged: (v) => setState(() {
                                  _selectedClassId = v;
                                  _selectedSubjectId = null;
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppDropdown(
                                value: _selectedSubjectId,
                                hint: 'All subjects',
                                allowNull: true,
                                nullLabel: 'All subjects',
                                items: _filteredSubjects
                                    .map(
                                      (s) => MapEntry(
                                        s['id'].toString(),
                                        s['name'].toString(),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _selectedClassId == null
                                    ? null
                                    : (v) =>
                                        setState(() => _selectedSubjectId = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _statusChip('All', _TestStatusFilter.all),
                              const SizedBox(width: 8),
                              _statusChip('Drafts', _TestStatusFilter.drafts),
                              const SizedBox(width: 8),
                              _statusChip(
                                'Published',
                                _TestStatusFilter.published,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionLabel('TESTS (${visibleTests.length})'),
                        if (_subjects.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.school_outlined,
                            title: 'No subjects available',
                            subtitle:
                                'Create a programme and subject first in Programme Structure.',
                          )
                        else if (visibleTests.isEmpty)
                          EmptyStateCard(
                            icon: Icons.quiz_outlined,
                            title: 'No tests found',
                            subtitle: _tests.isEmpty
                                ? 'Tap "New test" below or ask SHIKHAR AI to generate a practice test.'
                                : 'No tests match your current filters.',
                          )
                        else
                          ...visibleTests.map(_testCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _statusChip(String label, _TestStatusFilter value) {
    final selected = _statusFilter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? AppColors.violet : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      side: BorderSide(
        color: selected ? AppColors.violet : AppColors.border,
      ),
      onSelected: (_) => setState(() => _statusFilter = value),
    );
  }

  Widget _testCard(Map<String, dynamic> test) {
    final id = test['id'].toString();
    final published = test['is_published'] == true;
    final count = _questionCounts[id] ?? 0;
    final chapter = _chapterTitle(test['chapter_id']);
    final desc = (test['description'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _openQuestions(test),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AppColors.violet.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: AppColors.violet,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        test['title']?.toString() ?? 'Untitled test',
                        style: AppFonts.heading(size: 15.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_subjectLabel(test['subject_id'])}'
                        '${chapter != null ? ' • $chapter' : ''}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                StatusBadge(
                  label: published ? 'Published' : 'Draft',
                  color: published ? AppColors.success : AppColors.warning,
                  icon: published ? Icons.public : Icons.lock_outline,
                ),
                const SizedBox(width: 6),
                StatusBadge(
                  label:
                      '${AppFormatters.formatTestType(test['test_type'])} • $count Q',
                  color: AppColors.primary,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit details',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showTestDialog(test: test),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: published ? 'Unpublish' : 'Publish',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _togglePublish(test),
                  icon: Icon(
                    published
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.violet,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _deleteTest(test),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// QUESTIONS MANAGER FOR A SINGLE TEST
// =========================================================

class _TestQuestionsScreen extends StatefulWidget {
  final Map<String, dynamic> test;
  final String subjectLabel;

  const _TestQuestionsScreen({
    required this.test,
    required this.subjectLabel,
  });

  @override
  State<_TestQuestionsScreen> createState() => _TestQuestionsScreenState();
}

class _TestQuestionsScreenState extends State<_TestQuestionsScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  bool _saving = false;
  String? _error;
  late bool _published;
  List<Map<String, dynamic>> _questions = [];

  @override
  void initState() {
    super.initState();
    _published = widget.test['is_published'] == true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _supabase
          .from('test_questions')
          .select()
          .eq('test_id', widget.test['id'])
          .order('question_order');

      if (!mounted) return;
      setState(() {
        _questions = List<Map<String, dynamic>>.from(data);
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

  Future<void> _togglePublish() async {
    final next = !_published;
    if (next && _questions.isEmpty) {
      showAppSnackBar(
        context,
        'Add at least one question before publishing this test.',
      );
      return;
    }

    try {
      await _supabase
          .from('learning_tests')
          .update({'is_published': next})
          .eq('id', widget.test['id']);
      if (!mounted) return;
      setState(() => _published = next);
      showAppSnackBar(
        context,
        next ? 'Test published for students' : 'Test moved to draft',
        isSuccess: next,
      );
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Update failed: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _showQuestionDialog({Map<String, dynamic>? question}) async {
    final formKey = GlobalKey<FormState>();
    var type =
        (question?['question_type']?.toString() == 'written') ? 'written' : 'mcq';

    final textC = TextEditingController(
      text: question?['question_text']?.toString() ?? '',
    );
    final marksC = TextEditingController(
      text: AppFormatters.parseMarks(question?['marks']).toString(),
    );
    final optA =
        TextEditingController(text: question?['option_a']?.toString() ?? '');
    final optB =
        TextEditingController(text: question?['option_b']?.toString() ?? '');
    final optC =
        TextEditingController(text: question?['option_c']?.toString() ?? '');
    final optD =
        TextEditingController(text: question?['option_d']?.toString() ?? '');
    final modelC = TextEditingController(
      text: question?['model_answer']?.toString() ?? '',
    );
    var correct =
        AppFormatters.normalizeMcqOption(question?['correct_option']) ?? 'a';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(question == null ? 'Add question' : 'Edit question'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('MCQ')),
                          selected: type == 'mcq',
                          showCheckmark: false,
                          onSelected: (_) => setDialog(() => type = 'mcq'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Written')),
                          selected: type == 'written',
                          showCheckmark: false,
                          onSelected: (_) => setDialog(() => type = 'written'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: textC,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Question text',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Question text is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: marksC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Marks'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1) return 'Enter marks (1 or more)';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  if (type == 'mcq') ...[
                    _optionField(optA, 'Option A'),
                    const SizedBox(height: 10),
                    _optionField(optB, 'Option B'),
                    const SizedBox(height: 10),
                    _optionField(optC, 'Option C'),
                    const SizedBox(height: 10),
                    _optionField(optD, 'Option D'),
                    const SizedBox(height: 12),
                    const SectionLabel(
                      'CORRECT OPTION',
                      padding: EdgeInsets.only(bottom: 6),
                    ),
                    AppDropdown(
                      value: correct,
                      hint: 'Correct option',
                      items: const [
                        MapEntry('a', 'Option A'),
                        MapEntry('b', 'Option B'),
                        MapEntry('c', 'Option C'),
                        MapEntry('d', 'Option D'),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialog(() => correct = v);
                      },
                    ),
                  ] else
                    TextFormField(
                      controller: modelC,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Model answer (optional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final qText = textC.text.trim();
    final marks = AppFormatters.parseMarks(marksC.text);
    final a = optA.text.trim();
    final b = optB.text.trim();
    final c = optC.text.trim();
    final d = optD.text.trim();
    final model = modelC.text.trim();

    textC.dispose();
    marksC.dispose();
    optA.dispose();
    optB.dispose();
    optC.dispose();
    optD.dispose();
    modelC.dispose();

    if (ok != true || qText.isEmpty) return;

    setState(() => _saving = true);
    try {
      final isMcq = type == 'mcq';
      final payload = <String, dynamic>{
        'question_type': type,
        'question_text': qText,
        'option_a': isMcq ? a : null,
        'option_b': isMcq ? b : null,
        'option_c': isMcq ? c : null,
        'option_d': isMcq ? d : null,
        'correct_option': isMcq ? correct : null,
        'model_answer': isMcq ? null : model,
        'marks': marks,
      };

      if (question == null) {
        payload['test_id'] = widget.test['id'];
        payload['question_order'] =
            AppFormatters.nextOrderNumber(_questions, 'question_order');
        await _supabase.from('test_questions').insert(payload);
        if (mounted) {
          showAppSnackBar(context, 'Question added', isSuccess: true);
        }
      } else {
        await _supabase
            .from('test_questions')
            .update(payload)
            .eq('id', question['id']);
        if (mounted) {
          showAppSnackBar(context, 'Question updated', isSuccess: true);
        }
      }
      await _load();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save question: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _optionField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: (v) =>
          v == null || v.trim().isEmpty ? '$label is required' : null,
    );
  }

  Future<void> _moveQuestion(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _questions.length || _saving) return;

    final current = _questions[index];
    final other = _questions[target];
    final currentOrder =
        (current['question_order'] as num?)?.toInt() ?? index + 1;
    final otherOrder = (other['question_order'] as num?)?.toInt() ?? target + 1;

    setState(() => _saving = true);
    try {
      await Future.wait<dynamic>([
        _supabase
            .from('test_questions')
            .update({'question_order': otherOrder})
            .eq('id', current['id']),
        _supabase
            .from('test_questions')
            .update({'question_order': currentOrder})
            .eq('id', other['id']),
      ]);
      await _load();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not reorder questions: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteQuestion(Map<String, dynamic> q) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete question?',
      message: 'Remove this question from the test permanently?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _supabase.from('test_questions').delete().eq('id', q['id']);
      if (mounted) showAppSnackBar(context, 'Question deleted');
      await _load();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Delete failed: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mcqCount =
        _questions.where((q) => q['question_type'] == 'mcq').length;
    final writtenCount = _questions.length - mcqCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TEST QUESTIONS'),
        actions: [
          TextButton.icon(
            onPressed: _togglePublish,
            icon: Icon(
              _published ? Icons.public : Icons.lock_outline,
              size: 17,
              color: _published ? AppColors.success : AppColors.warning,
            ),
            label: Text(
              _published ? 'Published' : 'Publish',
              style: TextStyle(
                color: _published ? AppColors.success : AppColors.violet,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _loading || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _saving ? null : () => _showQuestionDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add question'),
            ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load questions.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
                      children: [
                        Text(
                          widget.test['title']?.toString() ?? 'Untitled test',
                          style: AppFonts.heading(
                            size: 24,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.subjectLabel} • $mcqCount MCQ • $writtenCount written',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionLabel('QUESTIONS (${_questions.length})'),
                        if (_questions.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.help_outline_rounded,
                            title: 'No questions yet',
                            subtitle:
                                'Add MCQ or written questions below before publishing this test.',
                          )
                        else
                          for (var i = 0; i < _questions.length; i++)
                            _questionCard(i, _questions[i]),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _questionCard(int index, Map<String, dynamic> q) {
    final isMcq = q['question_type'] == 'mcq';
    final marks = AppFormatters.parseMarks(q['marks']);
    final correct = AppFormatters.normalizeMcqOption(q['correct_option']);
    final model = (q['model_answer'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: isMcq ? 'MCQ' : 'Written',
                  color: isMcq ? AppColors.primary : AppColors.violet,
                ),
                const SizedBox(width: 6),
                StatusBadge(
                  label: '$marks mark${marks == 1 ? '' : 's'}',
                  color: AppColors.textSecondary,
                ),
                const Spacer(),
                if (_questions.length > 1) ...[
                  IconButton(
                    tooltip: 'Move up',
                    visualDensity: VisualDensity.compact,
                    onPressed: index == 0 || _saving
                        ? null
                        : () => _moveQuestion(index, -1),
                    icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 22),
                  ),
                  IconButton(
                    tooltip: 'Move down',
                    visualDensity: VisualDensity.compact,
                    onPressed: index == _questions.length - 1 || _saving
                        ? null
                        : () => _moveQuestion(index, 1),
                    icon:
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
                  ),
                ],
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showQuestionDialog(question: q),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                    size: 19,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _deleteQuestion(q),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Q${index + 1}. ${q['question_text'] ?? ''}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            if (isMcq)
              for (final key in const ['a', 'b', 'c', 'd'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        key == correct
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        size: 16,
                        color: key == correct
                            ? AppColors.success
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${key.toUpperCase()}. ${q['option_$key'] ?? ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: key == correct
                                ? AppColors.success
                                : AppColors.textSecondary,
                            fontWeight: key == correct
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
            else
              Text(
                model.isEmpty
                    ? 'No model answer provided.'
                    : 'Model answer: $model',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
