import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/subject_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

/// Admin tool to idempotently sync ANY bundled SHIKHAR Curriculum Pack
/// (CBSE / NCERT Classes 6-10: 355 chapters, 1,775 tests; UPSC NDA:
/// 49 chapters, 245 UPSC-pattern tests) into the school's Supabase tables
/// so teachers can edit, record official student scores, and customise
/// chapter content.  Students only see their admin-assigned programme.
class CurriculumPackScreen extends StatefulWidget {
  const CurriculumPackScreen({super.key});

  @override
  State<CurriculumPackScreen> createState() => _CurriculumPackScreenState();
}

class _CurriculumPackScreenState extends State<CurriculumPackScreen> {
  SupabaseClient get _db => Supabase.instance.client;

  bool _loading = true;
  String? _error;
  List<ProgrammeManifestEntry> _programmes = [];
  List<SubjectManifestEntry> _manifest = [];
  List<Map<String, dynamic>> _classes = [];
  String? _selectedClassId;
  String _packProgramme = 'class10';

  final Set<String> _selectedKeys = {};
  bool _includeTests = true;
  bool _publishImmediately = false;

  bool _syncing = false;
  bool _cancelRequested = false;
  double _progress = 0;
  String _statusLine = '';
  final List<String> _logs = [];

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
      final programmes =
          await CurriculumRepository.instance.loadProgrammes();
      final manifest = await CurriculumRepository.instance.loadManifest();
      final classes = List<Map<String, dynamic>>.from(
        await _db.from('learning_classes').select('id, name').order('name'),
      );

      // Keep the selection valid for the currently chosen pack programme.
      final packKeys = manifest
          .where((m) => m.programme == _packProgramme)
          .map((m) => m.key)
          .toList(growable: false);
      final valid = _selectedKeys.where(packKeys.contains).toList();
      final selected = valid.isNotEmpty
          ? valid.toSet()
          : packKeys.toSet();

      String? pick = AppFormatters.safeDropdownValue(
        _selectedClassId,
        classes.map((c) => c['id'].toString()),
      );
      if (pick == null && classes.isNotEmpty) {
        // Prefer an existing programme row for the currently selected pack.
        ProgrammeManifestEntry? pack;
        for (final p in programmes) {
          if (p.key == _packProgramme) pack = p;
        }
        for (final c in classes) {
          final name = (c['name']?.toString() ?? '').toLowerCase();
          final matches = pack == null
              ? false
              : pack.aliases.any((a) => name.contains(a)) || name.contains(pack.shortName.toLowerCase());
          if (matches) {
            pick = c['id'].toString();
            break;
          }
        }
        pick ??= classes.first['id'].toString();
      }

      if (!mounted) return;
      setState(() {
        _programmes = programmes;
        _manifest = manifest;
        _classes = classes;
        _selectedClassId = pick;
        _selectedKeys
          ..clear()
          ..addAll(selected);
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

  ProgrammeManifestEntry? get _selectedPack {
    for (final p in _programmes) {
      if (p.key == _packProgramme) return p;
    }
    return null;
  }

  List<SubjectManifestEntry> get _packEntries => _manifest
      .where((m) => m.programme == _packProgramme)
      .toList(growable: false);

  void _selectPack(String? key) {
    if (key == null || key == _packProgramme) return;
    setState(() {
      _packProgramme = key;
      _selectedKeys
        ..clear()
        ..addAll(_manifest
            .where((m) => m.programme == key)
            .map((m) => m.key));
    });
  }

  Future<void> _createProgramme() async {
    final pack = _selectedPack;
    final name = pack?.name ?? 'Class 10 (CBSE)';
    try {
      final inserted = await _db
          .from('learning_classes')
          .insert({'name': name, 'is_active': true})
          .select('id, name')
          .single();
      if (!mounted) return;
      setState(() {
        _classes = [..._classes, inserted];
        _selectedClassId = inserted['id'].toString();
      });
      showAppSnackBar(context, 'Created programme "$name".');
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not create programme: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  void _addLog(String line) {
    if (!mounted) return;
    setState(() {
      _statusLine = line;
      _logs.insert(0, line);
      if (_logs.length > 40) _logs.removeLast();
    });
  }

  Future<void> _startSync() async {
    final classId = _selectedClassId;
    if (classId == null || _selectedKeys.isEmpty) return;

    final chosen =
        _manifest.where((m) => _selectedKeys.contains(m.key)).toList();
    final totalCh = chosen.fold<int>(0, (s, m) => s + m.chapterCount);
    final totalTests =
        _includeTests ? chosen.fold<int>(0, (s, m) => s + m.testCount) : 0;

    final ok = await showConfirmDialog(
      context,
      title: 'Sync Selected Subjects?',
      message: 'This will idempotently sync ${chosen.length} subject'
          '${chosen.length == 1 ? '' : 's'} ($totalCh chapters'
          '${_includeTests ? ', $totalTests tests' : ', notes only'}) '
          'as ${_publishImmediately ? 'Published' : 'Drafts'}.\n\n'
          'Existing chapters, topics, and tests with matching names are skipped automatically.',
      confirmLabel: 'Start Sync',
    );
    if (!ok || !mounted) return;

    setState(() {
      _syncing = true;
      _cancelRequested = false;
      _progress = 0;
      _logs.clear();
      _statusLine = 'Preparing sync...';
    });

    var createdSubjects = 0;
    var createdChapters = 0;
    var createdTopics = 0;
    var createdTests = 0;
    var createdQuestions = 0;
    var processedCh = 0;

    try {
      final existingSubs = List<Map<String, dynamic>>.from(
        await _db
            .from('learning_subjects')
            .select('id, name')
            .eq('class_id', classId),
      );
      final subByCanonical = <String, String>{};
      for (final s in existingSubs) {
        final ck = SubjectStyle.canonicalKey(s['name']?.toString(), programme: _packProgramme);
        if (ck != null) subByCanonical[ck] = s['id'].toString();
      }

      for (final entry in chosen) {
        if (_cancelRequested) break;
        _addLog('Loading ${entry.name}...');
        final subject =
            await CurriculumRepository.instance.loadSubject(entry.key);
        if (subject == null) continue;

        String subjectId;
        final packCanonical = entry.canonicalSubject.toLowerCase();
        if (subByCanonical.containsKey(packCanonical)) {
          subjectId = subByCanonical[packCanonical]!;
        } else {
          final insertedSub = await _db
              .from('learning_subjects')
              .insert({
                'class_id': classId,
                'name': subject.name,
                'description': subject.description,
                'is_active': true,
              })
              .select('id')
              .single();
          subjectId = insertedSub['id'].toString();
          subByCanonical[packCanonical] = subjectId;
          createdSubjects++;
          _addLog('Created subject: ${subject.name}');
        }

        // Load existing chapters for this subject to avoid duplicates.
        final existingChRows = List<Map<String, dynamic>>.from(
          await _db
              .from('learning_chapters')
              .select('id, title, chapter_number')
              .eq('subject_id', subjectId),
        );
        final chByNorm = <String, String>{};
        for (final r in existingChRows) {
          chByNorm[CurriculumRepository.normalizeTitle(
              r['title']?.toString() ?? '')] = r['id'].toString();
        }

        for (final ch in subject.chapters) {
          if (_cancelRequested) break;
          final normTitle = CurriculumRepository.normalizeTitle(ch.title);
          String chapterId;
          if (chByNorm.containsKey(normTitle)) {
            chapterId = chByNorm[normTitle]!;
          } else {
            final insertedCh = await _db
                .from('learning_chapters')
                .insert({
                  'subject_id': subjectId,
                  'title': ch.title,
                  'description': '${ch.unit} · ${ch.summary}',
                  'chapter_number': ch.number,
                  'is_published': _publishImmediately,
                })
                .select('id')
                .single();
            chapterId = insertedCh['id'].toString();
            chByNorm[normTitle] = chapterId;
            createdChapters++;
          }

          // Topics (idempotent by title)
          final existingTopics = List<Map<String, dynamic>>.from(
            await _db
                .from('learning_topics')
                .select('title')
                .eq('chapter_id', chapterId),
          );
          final existingTopicTitles = existingTopics
              .map((t) => CurriculumRepository.normalizeTitle(
                  t['title']?.toString() ?? ''))
              .toSet();
          final newTopics = <Map<String, dynamic>>[];
          for (final tp in ch.topics) {
            if (existingTopicTitles
                .contains(CurriculumRepository.normalizeTitle(tp.title))) {
              continue;
            }
            newTopics.add({
              'chapter_id': chapterId,
              'title': tp.title,
              'content': tp.content,
              'topic_order': tp.order,
              'is_published': _publishImmediately,
            });
          }
          if (newTopics.isNotEmpty) {
            await _db.from('learning_topics').insert(newTopics);
            createdTopics += newTopics.length;
          }

          // Tests + Questions (idempotent by test title)
          if (_includeTests) {
            final existingTests = List<Map<String, dynamic>>.from(
              await _db
                  .from('learning_tests')
                  .select('title')
                  .eq('chapter_id', chapterId),
            );
            final existingTestTitles = existingTests
                .map((t) => CurriculumRepository.normalizeTitle(
                    t['title']?.toString() ?? ''))
                .toSet();

            final qBatch = <Map<String, dynamic>>[];
            for (final test in ch.tests) {
              if (_cancelRequested) break;
              if (existingTestTitles
                  .contains(CurriculumRepository.normalizeTitle(test.title))) {
                continue;
              }
              final insertedTest = await _db
                  .from('learning_tests')
                  .insert({
                    'subject_id': subjectId,
                    'chapter_id': chapterId,
                    'title': test.title,
                    'description': test.description,
                    'test_type': test.testType,
                    'is_published': _publishImmediately,
                  })
                  .select('id')
                  .single();
              final testId = insertedTest['id'].toString();
              createdTests++;

              for (final q in test.questions) {
                qBatch.add({
                  'test_id': testId,
                  'question_type': q.type,
                  'question_text': q.text,
                  'question_order': q.order,
                  'option_a': q.a,
                  'option_b': q.b,
                  'option_c': q.c,
                  'option_d': q.d,
                  'correct_option': q.ans,
                  'model_answer': q.model,
                  'marks': q.marks,
                });
              }
            }

            // Insert questions in crisp 100-row batches for fast reliability.
            for (var start = 0; start < qBatch.length; start += 100) {
              final end =
                  (start + 100 < qBatch.length) ? start + 100 : qBatch.length;
              await _db
                  .from('test_questions')
                  .insert(qBatch.sublist(start, end));
              createdQuestions += (end - start);
            }
          }

          processedCh++;
          if (mounted) {
            setState(() {
              _progress = totalCh == 0 ? 1.0 : processedCh / totalCh;
              _statusLine =
                  'Synced ${subject.shortName} Ch ${ch.number}/${subject.chapters.length}: ${ch.title}';
            });
          }
        }
        _addLog('Finished ${subject.name} (${subject.chapters.length} ch).');
      }

      final summary = _cancelRequested
          ? 'Sync stopped early. Added: $createdSubjects subj, $createdChapters ch, $createdTopics topics, $createdTests tests, $createdQuestions Qs.'
          : 'Sync complete! Added: $createdSubjects subj, $createdChapters ch, $createdTopics topics, $createdTests tests, $createdQuestions Qs.';
      _addLog(summary);

      if (mounted) {
        showAppSnackBar(context, summary);
      }
    } catch (e) {
      _addLog('Error: ${AppFormatters.friendlyError(e)}');
      if (mounted) {
        showAppSnackBar(
          context,
          'Sync paused due to error: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selEntries = _packEntries
        .where((m) => _selectedKeys.contains(m.key))
        .toList();
    final selCh = selEntries.fold<int>(0, (s, m) => s + m.chapterCount);
    final selTopics = selEntries.fold<int>(0, (s, m) => s + m.topicCount);
    final selTests =
        _includeTests ? selEntries.fold<int>(0, (s, m) => s + m.testCount) : 0;
    final selQs = _includeTests
        ? selEntries.fold<int>(0, (s, m) => s + m.questionCount)
        : 0;

    return PopScope(
      canPop: !_syncing,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('CURRICULUM PACKS'),
          actions: [
            if (!_syncing)
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _load,
              ),
          ],
        ),
        body: AppBackground(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? ErrorStateView(message: _error!, onRetry: _load)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                      children: [
                        GlassCard(
                          glow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const StatusBadge(
                                label: 'BUNDLED · 6 PROGRAMMES',
                                color: AppColors.violet,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'SHIKHAR Curriculum Packs',
                                style: AppFonts.heading(
                                  size: 20,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Every bundled pack (Class 6-10 & NDA) ships inside the app and works offline. '
                                'Students only see their admin-assigned programme. '
                                'Pick a pack below to sync it into Supabase — chapters, notes and tests import idempotently.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13.2,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const SectionLabel('1. SELECT PACK & TARGET PROGRAMME'),
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: AppFormatters.safeDropdownValue(
                                  _packProgramme,
                                  _programmes.map((p) => p.key),
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Bundled pack to sync',
                                ),
                                items: _programmes
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p.key,
                                        child: Text(p.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _syncing ? null : _selectPack,
                              ),
                              const SizedBox(height: 12),
                              if (_classes.isNotEmpty)
                                DropdownButtonFormField<String>(
                                  initialValue: AppFormatters.safeDropdownValue(
                                    _selectedClassId,
                                    _classes.map((c) => c['id'].toString()),
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Import into Programme',
                                  ),
                                  items: _classes
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c['id'].toString(),
                                          child: Text(c['name'].toString()),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: _syncing
                                      ? null
                                      : (v) =>
                                          setState(() => _selectedClassId = v),
                                )
                              else
                                const Text(
                                  'No programmes created yet.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed:
                                    _syncing ? null : _createProgramme,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(
                                  'Create "${_selectedPack?.name ?? 'Class 10 (CBSE)'}"',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionLabel(
                          '2. SELECT SUBJECTS — ${(_selectedPack?.shortName ?? 'CLASS 10').toUpperCase()}',
                        ),
                        if (_packEntries.isEmpty)
                          const GlassCard(
                            child: Text('No bundled subjects for this programme.'),
                          )
                        else
                          for (final entry in _packEntries)
                            _subjectCheckTile(entry),
                        const SizedBox(height: 14),
                        const SectionLabel('3. IMPORT OPTIONS'),
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Include 5 tests per chapter (20 Qs each)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.8,
                                  ),
                                ),
                                subtitle: const Text(
                                  'School packs: 10 MCQ + 10 Written with model answers · NDA: 20 UPSC-pattern MCQs with explanations',
                                  style: TextStyle(fontSize: 12),
                                ),
                                value: _includeTests,
                                onChanged: _syncing
                                    ? null
                                    : (v) => setState(() => _includeTests = v),
                              ),
                              const Divider(height: 1),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Publish immediately',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.8,
                                  ),
                                ),
                                subtitle: Text(
                                  _publishImmediately
                                      ? 'Visible to assigned students right away'
                                      : 'Imported safely as editable Drafts',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                value: _publishImmediately,
                                onChanged: _syncing
                                    ? null
                                    : (v) =>
                                        setState(() => _publishImmediately = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: '$selCh chapters',
                              color: AppColors.primary,
                            ),
                            StatusBadge(
                              label: '$selTopics topics',
                              color: AppColors.violet,
                            ),
                            if (_includeTests) ...[
                              StatusBadge(
                                label: '$selTests tests',
                                color: AppColors.success,
                              ),
                              StatusBadge(
                                label: '$selQs Qs',
                                color: AppColors.warning,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_syncing) ...[
                          GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${(_progress * 100).round()}% synced',
                                        style: AppFonts.heading(size: 15),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _cancelRequested
                                          ? null
                                          : () => setState(
                                                () => _cancelRequested = true,
                                              ),
                                      child: Text(
                                        _cancelRequested
                                            ? 'Stopping...'
                                            : 'Cancel',
                                        style: const TextStyle(
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: _progress,
                                  minHeight: 7,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _statusLine,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else
                          GradientButton(
                            label: 'Sync Selected to School Database',
                            icon: Icons.sync_rounded,
                            onPressed: _selectedClassId == null ||
                                    _selectedKeys.isEmpty
                                ? null
                                : _startSync,
                          ),
                        if (_logs.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const SectionLabel('SYNC LOG'),
                          GlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final line in _logs.take(10))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '• $line',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _subjectCheckTile(SubjectManifestEntry entry) {
    final style = SubjectStyle.resolve(entry.canonicalSubject);
    final selected = _selectedKeys.contains(entry.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onTap: _syncing
            ? null
            : () {
                setState(() {
                  if (selected) {
                    _selectedKeys.remove(entry.key);
                  } else {
                    _selectedKeys.add(entry.key);
                  }
                });
              },
        child: Row(
          children: [
            Checkbox(
              value: selected,
              activeColor: style.accent,
              onChanged: _syncing
                  ? null
                  : (v) {
                      setState(() {
                        if (v == true) {
                          _selectedKeys.add(entry.key);
                        } else {
                          _selectedKeys.remove(entry.key);
                        }
                      });
                    },
            ),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: style.softBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(style.icon, color: style.accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.name, style: AppFonts.heading(size: 14.5)),
                  Text(
                    '${entry.chapterCount} ch · ${entry.topicCount} notes · ${entry.testCount} tests (${entry.questionCount} Qs)',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.8,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
