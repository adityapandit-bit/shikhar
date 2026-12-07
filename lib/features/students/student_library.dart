import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/subject_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/rich_notes_view.dart';
import 'practice_test_runner.dart';

SupabaseClient get _db => Supabase.instance.client;

// =========================================================
// DEDICATED SUBJECT SECTIONS HUB
// Combines live Supabase subjects with the bundled SHIKHAR
// Curriculum Packs (Classes 6-10 & NDA) — students see ONLY
// their admin-assigned programme.
// =========================================================

class StudentClassesScreen extends StatefulWidget {
  /// Optional canonical key (`maths`, `science`, `sst`, `hindi`, `english`)
  /// to jump straight into a specific subject section from the dashboard.
  final String? initialSubjectKey;

  const StudentClassesScreen({super.key, this.initialSubjectKey});

  @override
  State<StudentClassesScreen> createState() => _StudentClassesScreenState();
}

class _MergedSubjectEntry {
  final String displayName;
  final String description;
  final SubjectStyle style;
  final String? supabaseSubjectId;
  final SubjectManifestEntry? packManifest;

  const _MergedSubjectEntry({
    required this.displayName,
    required this.description,
    required this.style,
    this.supabaseSubjectId,
    this.packManifest,
  });
}

class _StudentClassesScreenState extends State<StudentClassesScreen> {
  bool _loading = true;
  String? _error;
  String _programme = 'No programme assigned';
  bool _hasAssignedProgramme = false;
  bool _programmeRecognised = false;
  List<_MergedSubjectEntry> _entries = [];
  bool _didAutoNavigate = false;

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

      List<Map<String, dynamic>> liveSubjects = [];
      String programmeLabel = 'No programme assigned';
      bool hasAssigned = false;
      String? programmeKey;

      if (user != null) {
        final profile = await _db
            .from('profiles')
            .select('assigned_class_id, learning_classes(name)')
            .eq('id', user.id)
            .maybeSingle();

        final classId = profile?['assigned_class_id']?.toString();
        if (classId != null && classId.isNotEmpty) {
          hasAssigned = true;
          final classData = profile?['learning_classes'];
          String? className;
          if (classData is Map && classData['name'] != null) {
            className = classData['name'].toString();
            programmeLabel = className;
          } else {
            programmeLabel = 'My Programme';
          }
          programmeKey =
              await CurriculumRepository.programmeKeyForClassName(className);
          final rows = await _db
              .from('learning_subjects')
              .select('id, name, description')
              .eq('class_id', classId)
              .eq('is_active', true)
              .order('name');
          liveSubjects = List<Map<String, dynamic>>.from(rows);
        }
      }

      // Bundled packs are scoped strictly to the assigned programme.
      // Students with no recognised programme see NO bundled subjects.
      final bundled = programmeKey == null
          ? const <SubjectManifestEntry>[]
          : await CurriculumRepository.instance.loadManifest(
              programme: programmeKey,
            );

      // Index live subjects by canonical key where matched.
      final liveByCanonical = <String, Map<String, dynamic>>{};
      final customLive = <Map<String, dynamic>>[];

      for (final row in liveSubjects) {
        final name = row['name']?.toString() ?? '';
        final key = SubjectStyle.canonicalKey(name, programme: programmeKey);
        if (key != null && !liveByCanonical.containsKey(key)) {
          liveByCanonical[key] = row;
        } else {
          customLive.add(row);
        }
      }

      // Merge: one entry per bundled subject of the assigned programme,
      // layered over the school's live subject row when one exists.
      final merged = <_MergedSubjectEntry>[];
      for (final pack in bundled) {
        final canon = pack.canonicalSubject;
        final live = liveByCanonical[canon];
        final style = SubjectStyle.resolve(canon);
        liveByCanonical.remove(canon);
        merged.add(
          _MergedSubjectEntry(
            displayName: live?['name']?.toString().trim().isNotEmpty == true
                ? live!['name'].toString().trim()
                : pack.name,
            description:
                live?['description']?.toString().trim().isNotEmpty == true
                    ? live!['description'].toString().trim()
                    : pack.description,
            style: style,
            supabaseSubjectId: live?['id']?.toString(),
            packManifest: pack,
          ),
        );
      }
      // Any live subject canonical key that matched nothing in the bundled
      // programme (e.g. a Hindi live subject under an NDA programme) is shown
      // under the remaining live-first order.
      for (final entry in liveByCanonical.entries) {
        final row = entry.value;
        final name = row['name']?.toString().trim().isNotEmpty == true
            ? row['name'].toString().trim()
            : 'Subject';
        merged.add(
          _MergedSubjectEntry(
            displayName: name,
            description: row['description']?.toString().trim().isNotEmpty == true
                ? row['description'].toString().trim()
                : 'Notes, resources & practice tests',
            style: SubjectStyle.resolve(entry.key),
            supabaseSubjectId: row['id']?.toString(),
          ),
        );
      }

      // Append any additional custom school subjects published by admin.
      for (final row in customLive) {
        final name = row['name']?.toString().trim() ?? 'Subject';
        final style = SubjectStyle.resolve(name);
        merged.add(
          _MergedSubjectEntry(
            displayName: name,
            description: row['description']?.toString().trim().isNotEmpty == true
                ? row['description'].toString().trim()
                : 'Notes, resources & practice tests',
            style: style,
            supabaseSubjectId: row['id']?.toString(),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _programme = programmeLabel;
        _hasAssignedProgramme = hasAssigned;
        _programmeRecognised = programmeKey != null;
        _entries = merged;
        _loading = false;
      });

      final targetKey = widget.initialSubjectKey;
      if (!_didAutoNavigate && targetKey != null) {
        _didAutoNavigate = true;
        _MergedSubjectEntry? match;
        for (final e in merged) {
          if (e.style.key == targetKey) {
            match = e;
            break;
          }
        }
        if (match != null && mounted) {
          final target = match;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => SubjectChaptersScreen(
                  subjectName: target.displayName,
                  style: target.style,
                  supabaseSubjectId: target.supabaseSubjectId,
                  packManifest: target.packManifest,
                ),
              ),
            );
          });
        }
      }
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
    final totalPackChapters = _entries.fold<int>(
      0,
      (s, e) => s + (e.packManifest?.chapterCount ?? 0),
    );
    final totalPackTests = _entries.fold<int>(
      0,
      (s, e) => s + (e.packManifest?.testCount ?? 0),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('SUBJECTS'),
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
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      children: [
                        Text(
                          _programme,
                          style: AppFonts.heading(
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _hasAssignedProgramme
                              ? (_programmeRecognised
                                  ? 'Your school chapters and the complete bundled study pack for your assigned programme.'
                                  : 'Your school subjects for the assigned programme. (No bundled study pack exists for this programme yet.)')
                              : 'Your school admin has not assigned a programme yet. Once assigned, only that programme will appear here.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13.8,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: '${_entries.length} Subjects',
                              color: AppColors.violet,
                            ),
                            if (totalPackChapters > 0)
                              StatusBadge(
                                label: '$totalPackChapters Chapters',
                                color: AppColors.primary,
                              ),
                            if (totalPackTests > 0)
                              StatusBadge(
                                label: '$totalPackTests Practice Tests',
                                color: AppColors.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        if (_entries.isEmpty)
                          EmptyStateCard(
                            icon: Icons.lock_outline_rounded,
                            title: _hasAssignedProgramme
                                ? 'No subjects published yet'
                                : 'Programme not assigned',
                            subtitle: _hasAssignedProgramme
                                ? 'Your school admin has not published any subjects for this programme yet. Check back soon.'
                                : 'Only your admin-assigned programme appears here. Ask your administrator to assign your class to a programme.',
                          )
                        else ...[
                          const SectionLabel('SUBJECT SECTIONS'),
                          for (final entry in _entries) _buildSubjectCard(entry),
                        ],
                        const SizedBox(height: 20),
                        const AppFooter(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildSubjectCard(_MergedSubjectEntry entry) {
    final style = entry.style;
    final pack = entry.packManifest;
    final hasLive = entry.supabaseSubjectId != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: GlassCard(
        padding: const EdgeInsets.all(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubjectChaptersScreen(
                subjectName: entry.displayName,
                style: style,
                supabaseSubjectId: entry.supabaseSubjectId,
                packManifest: pack,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: style.gradient,
                borderRadius: BorderRadius.circular(17),
                boxShadow: [
                  BoxShadow(
                    color: style.accent.withValues(alpha: 0.24),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(style.icon, color: Colors.white, size: 27),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.heading(size: 16.5),
                        ),
                      ),
                      if (hasLive) ...[
                        const SizedBox(width: 8),
                        StatusBadge(label: 'Live', color: style.accent),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.6,
                    ),
                  ),
                  if (pack != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _miniChip(
                          '${pack.chapterCount} ch',
                          style.accent,
                          style.softBg,
                        ),
                        _miniChip(
                          '${pack.topicCount} notes',
                          style.accent,
                          style.softBg,
                        ),
                        _miniChip(
                          '${pack.testCount} tests',
                          AppColors.success,
                          const Color(0xFFEAF7F1),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: style.accent.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// =========================================================
// SUBJECT -> CHAPTERS LIST (Unit Filters + Instant Search)
// =========================================================

class SubjectChaptersScreen extends StatefulWidget {
  final String subjectName;
  final SubjectStyle style;
  final String? supabaseSubjectId;
  final SubjectManifestEntry? packManifest;

  const SubjectChaptersScreen({
    super.key,
    required this.subjectName,
    required this.style,
    this.supabaseSubjectId,
    this.packManifest,
  });

  @override
  State<SubjectChaptersScreen> createState() => _SubjectChaptersScreenState();
}

class _MergedChapterItem {
  final int number;
  final String title;
  final String summary;
  final String unit;
  final int readMinutes;
  final String? supabaseChapterId;
  final CurriculumChapter? packChapter;

  const _MergedChapterItem({
    required this.number,
    required this.title,
    required this.summary,
    required this.unit,
    required this.readMinutes,
    this.supabaseChapterId,
    this.packChapter,
  });
}

class _SubjectChaptersScreenState extends State<SubjectChaptersScreen> {
  final TextEditingController _search = TextEditingController();
  bool _loading = true;
  String? _error;
  List<String> _units = [];
  String _selectedUnit = 'All';
  List<_MergedChapterItem> _chapters = [];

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
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final packFuture = widget.packManifest != null
          ? CurriculumRepository.instance.loadSubject(widget.packManifest!.key)
          : Future<CurriculumSubject?>.value(null);

      List<Map<String, dynamic>> liveChapters = [];
      if (widget.supabaseSubjectId != null) {
        final rows = await _db
            .from('learning_chapters')
            .select('id, title, description, chapter_number')
            .eq('subject_id', widget.supabaseSubjectId!)
            .eq('is_published', true)
            .order('chapter_number');
        liveChapters = List<Map<String, dynamic>>.from(rows);
      }

      final packSubject = await packFuture;
      final merged = <_MergedChapterItem>[];
      final matchedPackNums = <int>{};

      // 1. Live Supabase chapters first (paired with matching NCERT pack chapter if any).
      for (final row in liveChapters) {
        final liveTitle = row['title']?.toString().trim() ?? 'Chapter';
        final liveNum = (row['chapter_number'] as num?)?.toInt() ?? 0;
        final liveDesc = row['description']?.toString().trim() ?? '';
        final normLive = CurriculumRepository.normalizeTitle(liveTitle);

        CurriculumChapter? matchedPack;
        if (packSubject != null) {
          for (final pc in packSubject.chapters) {
            if (matchedPackNums.contains(pc.number)) continue;
            final normPack = CurriculumRepository.normalizeTitle(pc.title);
            if (normPack == normLive ||
                (liveNum > 0 && pc.number == liveNum && normLive.isEmpty) ||
                (normLive.length >= 6 &&
                    (normPack.contains(normLive) ||
                        normLive.contains(normPack)))) {
              matchedPack = pc;
              matchedPackNums.add(pc.number);
              break;
            }
          }
        }

        merged.add(
          _MergedChapterItem(
            number: liveNum > 0 ? liveNum : (matchedPack?.number ?? merged.length + 1),
            title: liveTitle,
            summary: liveDesc.isNotEmpty
                ? liveDesc
                : (matchedPack?.summary ?? 'Structured notes, tests & resources'),
            unit: matchedPack?.unit ?? 'School Chapters',
            readMinutes: matchedPack?.readMinutes ?? 10,
            supabaseChapterId: row['id'].toString(),
            packChapter: matchedPack,
          ),
        );
      }

      // 2. Remaining bundled NCERT chapters.
      if (packSubject != null) {
        for (final pc in packSubject.chapters) {
          if (matchedPackNums.contains(pc.number)) continue;
          merged.add(
            _MergedChapterItem(
              number: pc.number,
              title: pc.title,
              summary: pc.summary,
              unit: pc.unit,
              readMinutes: pc.readMinutes,
              packChapter: pc,
            ),
          );
        }
      }

      merged.sort((a, b) => a.number.compareTo(b.number));

      final unitSet = <String>{};
      if (packSubject != null) {
        unitSet.addAll(packSubject.units);
      }
      for (final c in merged) {
        unitSet.add(c.unit);
      }

      if (!mounted) return;
      setState(() {
        _chapters = merged;
        _units = unitSet.toList();
        _selectedUnit = 'All';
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

  List<_MergedChapterItem> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _chapters.where((ch) {
      if (_selectedUnit != 'All' && ch.unit != _selectedUnit) return false;
      if (q.isEmpty) return true;
      return ch.title.toLowerCase().contains(q) ||
          ch.summary.toLowerCase().contains(q) ||
          ch.unit.toLowerCase().contains(q) ||
          'ch ${ch.number}'.contains(q) ||
          'chapter ${ch.number}'.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final visible = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: Text(style.shortName.toUpperCase()),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        tintColor: style.accent,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load chapters.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
                      children: [
                        // Subject hero banner
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: style.gradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: style.accent.withValues(alpha: 0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Icon(
                                  style.icon,
                                  color: Colors.white,
                                  size: 27,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.subjectName,
                                      style: AppFonts.heading(
                                        size: 20,
                                        weight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${_chapters.length} chapters · Deep notes, tests & resources',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 12.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Search bar
                        TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search ${style.shortName} chapters...',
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
                        if (_units.length > 1) ...[
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _unitChip('All', _chapters.length),
                                for (final u in _units)
                                  _unitChip(
                                    u,
                                    _chapters
                                        .where((c) => c.unit == u)
                                        .length,
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (visible.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.search_off_rounded,
                            title: 'No matching chapters',
                            subtitle:
                                'Try a different keyword or select "All" units.',
                          )
                        else
                          for (final ch in visible) _buildChapterCard(ch),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _unitChip(String unit, int count) {
    final active = _selectedUnit == unit;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$unit ($count)'),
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

  Widget _buildChapterCard(_MergedChapterItem ch) {
    final style = widget.style;
    final pack = ch.packChapter;

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChapterWorkspaceScreen(
                subjectName: widget.subjectName,
                style: style,
                chapterNumber: ch.number,
                chapterTitle: ch.title,
                chapterSummary: ch.summary,
                unitLabel: ch.unit,
                supabaseChapterId: ch.supabaseChapterId,
                packChapter: pack,
              ),
            ),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: style.softBg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: style.accent.withValues(alpha: 0.25),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                ch.number.toString().padLeft(2, '0'),
                style: AppFonts.heading(
                  size: 14.5,
                  weight: FontWeight.w800,
                  color: style.accent,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          ch.unit,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: style.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (ch.supabaseChapterId != null) ...[
                        const SizedBox(width: 8),
                        const StatusBadge(
                          label: 'School',
                          color: AppColors.success,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    ch.title,
                    style: AppFonts.heading(size: 15.2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ch.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.6,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      _metaLabel(
                        Icons.auto_stories_outlined,
                        pack != null
                            ? '${pack.topics.length} Deep Notes'
                            : 'Notes',
                      ),
                      _metaLabel(
                        Icons.assignment_outlined,
                        pack != null
                            ? '${pack.tests.length} Tests (100 Qs)'
                            : 'Tests',
                      ),
                      _metaLabel(
                        Icons.schedule_rounded,
                        '~${ch.readMinutes} min',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaLabel(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// =========================================================
// 3-TAB CHAPTER WORKSPACE:
//   Tab 1: Deep Notes (merged live + bundled NCERT)
//   Tab 2: Tests (live Supabase + 5 tiered NCERT tests)
//   Tab 3: Resources (PDFs + pinch-to-zoom board images!)
// =========================================================

class ChapterWorkspaceScreen extends StatefulWidget {
  final String subjectName;
  final SubjectStyle style;
  final int chapterNumber;
  final String chapterTitle;
  final String chapterSummary;
  final String unitLabel;
  final String? supabaseChapterId;
  final CurriculumChapter? packChapter;
  final int initialTabIndex;

  const ChapterWorkspaceScreen({
    super.key,
    required this.subjectName,
    required this.style,
    required this.chapterNumber,
    required this.chapterTitle,
    required this.chapterSummary,
    required this.unitLabel,
    this.supabaseChapterId,
    this.packChapter,
    this.initialTabIndex = 0,
  });

  @override
  State<ChapterWorkspaceScreen> createState() => _ChapterWorkspaceScreenState();
}

class _ChapterWorkspaceScreenState extends State<ChapterWorkspaceScreen> {
  bool _loading = true;
  List<ReadableTopic> _topics = [];
  List<Map<String, dynamic>> _liveTests = [];
  Map<String, int> _liveTestQCounts = {};
  Map<String, Map<String, dynamic>> _liveAttemptsByTest = {};
  List<Map<String, dynamic>> _resources = [];
  String? _openingResourceId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final combinedTopics = <ReadableTopic>[];
    final seenTitles = <String>{};
    List<Map<String, dynamic>> liveTests = [];
    final qCounts = <String, int>{};
    final attemptsByTest = <String, Map<String, dynamic>>{};
    List<Map<String, dynamic>> resources = [];

    try {
      final chId = widget.supabaseChapterId;
      if (chId != null) {
        final results = await Future.wait<List<Map<String, dynamic>>>([
          _db
              .from('learning_topics')
              .select('id, title, content, topic_order')
              .eq('chapter_id', chId)
              .eq('is_published', true)
              .order('topic_order'),
          _db
              .from('learning_resources')
              .select('id, title, description, resource_type, file_path, created_at')
              .eq('chapter_id', chId)
              .eq('is_published', true)
              .order('created_at', ascending: false),
          _db
              .from('learning_tests')
              .select('id, title, description, test_type, created_at')
              .eq('chapter_id', chId)
              .eq('is_published', true)
              .order('created_at'),
        ]);

        for (final r in results[0]) {
          final t = r['title']?.toString().trim() ?? 'Topic';
          seenTitles.add(CurriculumRepository.normalizeTitle(t));
          combinedTopics.add(
            ReadableTopic(
              title: t,
              content: r['content']?.toString() ?? '',
              isFromSchool: true,
            ),
          );
        }

        resources = List<Map<String, dynamic>>.from(results[1]);
        liveTests = List<Map<String, dynamic>>.from(results[2]);

        if (liveTests.isNotEmpty) {
          final ids = liveTests.map((t) => t['id'].toString()).toList();
          final qRows = List<Map<String, dynamic>>.from(
            await _db
                .from('test_questions')
                .select('test_id')
                .inFilter('test_id', ids),
          );
          for (final q in qRows) {
            final tid = q['test_id']?.toString();
            if (tid != null) qCounts[tid] = (qCounts[tid] ?? 0) + 1;
          }

          final uid = _db.auth.currentUser?.id;
          if (uid != null) {
            final aRows = List<Map<String, dynamic>>.from(
              await _db
                  .from('test_attempts')
                  .select('id, test_id, mcq_score, mcq_total, submitted_at')
                  .eq('student_id', uid)
                  .inFilter('test_id', ids),
            );
            for (final a in aRows) {
              final tid = a['test_id']?.toString();
              if (tid != null) attemptsByTest[tid] = a;
            }
          }
        }
      }
    } catch (_) {
      // Keep bundled curriculum pack gracefully usable even if offline.
    }

    // Merge bundled NCERT deep notes (deduplicated against synced school topics).
    final pack = widget.packChapter;
    if (pack != null) {
      for (final tp in pack.topics) {
        final norm = CurriculumRepository.normalizeTitle(tp.title);
        if (seenTitles.contains(norm)) continue;
        seenTitles.add(norm);
        combinedTopics.add(
          ReadableTopic(title: tp.title, content: tp.content),
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _topics = combinedTopics;
      _liveTests = liveTests;
      _liveTestQCounts = qCounts;
      _liveAttemptsByTest = attemptsByTest;
      _resources = resources;
      _loading = false;
    });
  }

  bool _isImagePath(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');
  }

  Future<void> _openResource(Map<String, dynamic> row) async {
    final id = row['id'].toString();
    final path = row['file_path']?.toString() ?? '';
    final title = row['title']?.toString() ?? 'Resource';
    if (path.isEmpty) {
      showAppSnackBar(context, 'File path is missing.', isError: true);
      return;
    }

    setState(() => _openingResourceId = id);
    try {
      final signedUrl = await _db.storage
          .from('learning-resources')
          .createSignedUrl(path, 300);

      if (!mounted) return;
      if (_isImagePath(path)) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _BoardImageViewerScreen(
              title: title,
              imageUrl: signedUrl,
              accent: widget.style.accent,
            ),
          ),
        );
      } else {
        final uri = Uri.parse(signedUrl);
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched && mounted) {
          showAppSnackBar(
            context,
            'Could not open file viewer on this device.',
            isError: true,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not open resource: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _openingResourceId = null);
    }
  }

  Future<void> _launchLiveTest(Map<String, dynamic> testRow) async {
    final tid = testRow['id'].toString();
    final title = testRow['title']?.toString() ?? 'Chapter Test';
    try {
      final qRows = List<Map<String, dynamic>>.from(
        await _db
            .from('test_questions')
            .select()
            .eq('test_id', tid)
            .order('question_order'),
      );
      if (!mounted) return;
      if (qRows.isEmpty) {
        showAppSnackBar(
          context,
          'This test has no questions yet.',
          isError: true,
        );
        return;
      }
      final didSubmit = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PracticeTestRunnerScreen.fromSupabase(
            testId: tid,
            title: title,
            subjectName: widget.subjectName,
            chapterTitle: widget.chapterTitle,
            subtitle: testRow['description']?.toString(),
            tierLabel: testRow['test_type']?.toString().toUpperCase(),
            accent: widget.style.accent,
            questionRows: qRows,
          ),
        ),
      );
      if (didSubmit == true && mounted) {
        _load();
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not open test: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final packTests = widget.packChapter?.tests ?? const <CurriculumTest>[];
    final liveTestTitles = _liveTests
        .map((t) => CurriculumRepository.normalizeTitle(t['title']?.toString() ?? ''))
        .toSet();
    final extraPackTests = packTests
        .where((t) => !liveTestTitles.contains(CurriculumRepository.normalizeTitle(t.title)))
        .toList();
    final totalTests = _liveTests.length + extraPackTests.length;

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${style.shortName} · Ch ${widget.chapterNumber}',
                style: TextStyle(
                  color: style.accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                widget.chapterTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.heading(size: 15.5),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            labelColor: style.accent,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: style.accent,
            indicatorWeight: 2.8,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            tabs: [
              Tab(text: 'Notes (${_topics.length})'),
              Tab(text: 'Tests ($totalTests)'),
              Tab(text: 'Resources (${_resources.length})'),
            ],
          ),
        ),
        body: AppBackground(
          tintColor: style.accent,
          quiet: true,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  children: [
                    _buildNotesTab(style),
                    _buildTestsTab(style, extraPackTests),
                    _buildResourcesTab(style),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildNotesTab(SubjectStyle style) {
    if (_topics.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: EmptyStateCard(
            icon: Icons.auto_stories_outlined,
            title: 'No notes published yet',
            subtitle: 'Your teacher will publish topic notes for this chapter soon.',
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(label: widget.unitLabel, color: style.accent),
                  StatusBadge(
                    label: '${_topics.length} deep topics',
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.chapterSummary,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.4,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: style.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _openReader(0),
                  icon: const Icon(Icons.menu_book_rounded, size: 19),
                  label: const Text('Start Calm Reading Mode'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('CHAPTER TOPICS'),
        for (var i = 0; i < _topics.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(15),
              onTap: () => _openReader(i),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: style.softBg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: AppFonts.heading(
                        size: 14,
                        weight: FontWeight.w800,
                        color: style.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _topics[i].title,
                                style: AppFonts.heading(size: 14.5),
                              ),
                            ),
                            if (_topics[i].isFromSchool)
                              const StatusBadge(
                                label: 'School',
                                color: AppColors.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '~${CurriculumRepository.estimateReadMinutes(_topics[i].content)} min read · Tap to read with Paper / Sage mode',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: style.accent.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _openReader(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RichNotesReaderScreen(
          chapterTitle: widget.chapterTitle,
          subjectName: widget.subjectName,
          accent: widget.style.accent,
          topics: _topics,
          initialIndex: index,
        ),
      ),
    );
  }

  Widget _buildTestsTab(
    SubjectStyle style,
    List<CurriculumTest> extraPackTests,
  ) {
    if (_liveTests.isEmpty && extraPackTests.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: EmptyStateCard(
            icon: Icons.assignment_outlined,
            title: 'No tests available yet',
            subtitle: 'Tests for this chapter will appear here once published.',
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      children: [
        if (_liveTests.isNotEmpty) ...[
          const SectionLabel('SCHOOL TESTS (RECORDED)'),
          for (final row in _liveTests) _buildLiveTestCard(row, style),
          const SizedBox(height: 10),
        ],
        if (extraPackTests.isNotEmpty) ...[
          const SectionLabel('PRACTICE TESTS (5 TIERS)'),
          for (final t in extraPackTests) _buildPackTestCard(t, style),
        ],
      ],
    );
  }

  Widget _buildLiveTestCard(Map<String, dynamic> row, SubjectStyle style) {
    final id = row['id'].toString();
    final qCount = _liveTestQCounts[id] ?? 0;
    final attempt = _liveAttemptsByTest[id];
    final attempted = attempt != null;
    final score = (attempt?['mcq_score'] as num?)?.toInt() ?? 0;
    final total = (attempt?['mcq_total'] as num?)?.toInt() ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        onTap: attempted ? null : () => _launchLiveTest(row),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (attempted ? AppColors.success : style.accent)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                attempted
                    ? Icons.check_circle_rounded
                    : Icons.assignment_turned_in_outlined,
                color: attempted ? AppColors.success : style.accent,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row['title']?.toString() ?? 'Chapter Test',
                    style: AppFonts.heading(size: 14.8),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      const StatusBadge(
                        label: 'School Test',
                        color: AppColors.success,
                      ),
                      StatusBadge(
                        label: '$qCount Qs',
                        color: style.accent,
                      ),
                      if (attempted && total > 0)
                        StatusBadge(
                          label: 'MCQ $score/$total',
                          color: AppColors.success,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (!attempted)
              Icon(
                Icons.play_arrow_rounded,
                color: style.accent,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackTestCard(CurriculumTest test, SubjectStyle style) {
    final tierColors = [
      const Color(0xFF1F8A70),
      const Color(0xFF4658C7),
      const Color(0xFF6D4CC9),
      const Color(0xFFB86B27),
      const Color(0xFFB5446E),
    ];
    final tierColor = tierColors[(test.order - 1).clamp(0, tierColors.length - 1)];

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PracticeTestRunnerScreen.fromPack(
                test: test,
                subjectName: widget.subjectName,
                chapterTitle: widget.chapterTitle,
                accent: style.accent,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tierColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Text(
                'T${test.order}',
                style: AppFonts.heading(
                  size: 14.5,
                  weight: FontWeight.w800,
                  color: tierColor,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    test.title,
                    style: AppFonts.heading(size: 14.6),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${test.mcqCount} MCQ + ${test.writtenCount} Written · ${test.totalMarks} marks',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      StatusBadge(label: test.tier, color: tierColor),
                      const StatusBadge(
                        label: 'Instant Solutions',
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.play_circle_outline_rounded,
              color: style.accent,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResourcesTab(SubjectStyle style) {
    if (_resources.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: EmptyStateCard(
            icon: Icons.folder_open_outlined,
            title: 'No uploaded resources yet',
            subtitle:
                'PDFs, worksheets, and Teacher Whiteboard snapshots saved to this chapter will appear here.',
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      children: [
        const SectionLabel('PDFS & WHITEBOARD SNAPSHOTS'),
        for (final row in _resources)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(15),
              onTap: _openingResourceId != null
                  ? null
                  : () => _openResource(row),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (_isImagePath(row['file_path']?.toString() ?? '')
                              ? style.accent
                              : AppColors.danger)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _isImagePath(row['file_path']?.toString() ?? '')
                          ? Icons.draw_outlined
                          : Icons.picture_as_pdf_outlined,
                      color: _isImagePath(row['file_path']?.toString() ?? '')
                          ? style.accent
                          : AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row['title']?.toString() ?? 'Resource',
                          style: AppFonts.heading(size: 14.6),
                        ),
                        if (row['description']?.toString().trim().isNotEmpty ==
                            true) ...[
                          const SizedBox(height: 3),
                          Text(
                            row['description'].toString().trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.2,
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          children: [
                            StatusBadge(
                              label: _isImagePath(
                                      row['file_path']?.toString() ?? '')
                                  ? 'Board Image'
                                  : (row['resource_type']
                                          ?.toString()
                                          .toUpperCase() ??
                                      'PDF'),
                              color: style.accent,
                            ),
                            if (row['created_at'] != null)
                              Text(
                                AppFormatters.formatTimestamp(
                                  row['created_at'],
                                ),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.2,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_openingResourceId == row['id'].toString())
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Pinch-to-zoom full-screen viewer for Teacher Whiteboard PNG snapshots.
class _BoardImageViewerScreen extends StatelessWidget {
  final String title;
  final String imageUrl;
  final Color accent;

  const _BoardImageViewerScreen({
    required this.title,
    required this.imageUrl,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Open externally',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => launchUrl(
              Uri.parse(imageUrl),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
      body: AppBackground(
        tintColor: accent,
        quiet: true,
        child: Center(
          child: InteractiveViewer(
            minScale: 0.7,
            maxScale: 5.0,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (_, __, ___) => const EmptyStateCard(
                    icon: Icons.broken_image_outlined,
                    title: 'Could not load image',
                    subtitle: 'Please try refreshing or opening externally.',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
