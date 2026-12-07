import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

SupabaseClient get _db => Supabase.instance.client;

// =========================================================
// SUBJECTS: ONLY THE STUDENT'S ASSIGNED PROGRAMME
// =========================================================

class StudentClassesScreen extends StatefulWidget {
  const StudentClassesScreen({super.key});

  @override
  State<StudentClassesScreen> createState() => _StudentClassesScreenState();
}

class _StudentClassesScreenState extends State<StudentClassesScreen> {
  bool _loading = true;
  String? _error;
  String _programme = '';
  bool _unassigned = false;
  List<Map<String, dynamic>> _subjects = [];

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
      if (user == null) {
        throw Exception('No active session.');
      }

      final profile = await _db
          .from('profiles')
          .select('assigned_class_id, learning_classes(name)')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        throw Exception('Student profile not found.');
      }

      final classId = profile['assigned_class_id']?.toString();
      if (classId == null || classId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _programme = 'Not assigned';
          _unassigned = true;
          _subjects = [];
          _loading = false;
        });
        return;
      }

      final classData = profile['learning_classes'];
      final subjectData = await _db
          .from('learning_subjects')
          .select('id, name, description')
          .eq('class_id', classId)
          .eq('is_active', true)
          .order('name');

      if (!mounted) return;
      setState(() {
        _programme = classData is Map && classData['name'] != null
            ? classData['name'].toString()
            : 'My Programme';
        _unassigned = false;
        _subjects = List<Map<String, dynamic>>.from(subjectData);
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
        title: const Text('STUDY'),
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
                    message: 'Could not load your subjects.\n$_error',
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
                          'Choose a subject to continue learning.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SectionLabel('MY SUBJECTS'),
                        if (_unassigned)
                          const EmptyStateCard(
                            icon: Icons.school_outlined,
                            title: 'Programme not assigned',
                            subtitle:
                                'Ask your administrator to assign your class or programme.',
                          )
                        else if (_subjects.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.menu_book_outlined,
                            title: 'No subjects available',
                            subtitle:
                                'Your programme has no active subjects yet.',
                          )
                        else
                          ..._subjects.map(_subjectCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _subjectCard(Map<String, dynamic> subject) {
    final title = subject['name']?.toString() ?? 'Untitled subject';
    final description = subject['description']?.toString().trim() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _ChaptersScreen(
                subjectId: subject['id'].toString(),
                subjectName: title,
                programme: _programme,
              ),
            ),
          );
        },
        child: Row(
          children: [
            AppBrandMark(
              size: 48,
              radius: 15,
              icon: _subjectIcon(title),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.heading(size: 16)),
                  const SizedBox(height: 4),
                  Text(
                    description.isEmpty
                        ? 'Open chapters and learning material'
                        : description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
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

  IconData _subjectIcon(String name) {
    final value = name.toLowerCase();
    if (value.contains('math')) return Icons.calculate_outlined;
    if (value.contains('bio')) return Icons.biotech_outlined;
    if (value.contains('physics') ||
        value.contains('chemistry') ||
        value.contains('science')) {
      return Icons.science_outlined;
    }
    if (value.contains('computer') || value.contains('coding')) {
      return Icons.computer_outlined;
    }
    if (value.contains('history') ||
        value.contains('geography') ||
        value.contains('polity') ||
        value.contains('civics') ||
        value.contains('social')) {
      return Icons.public_outlined;
    }
    if (value.contains('account')) return Icons.account_balance_outlined;
    if (value.contains('business') || value.contains('economics')) {
      return Icons.business_center_outlined;
    }
    if (value.contains('english') ||
        value.contains('hindi') ||
        value.contains('sanskrit') ||
        value.contains('writing') ||
        value.contains('reading')) {
      return Icons.translate_rounded;
    }
    if (value.contains('general') || value.contains('gk')) {
      return Icons.lightbulb_outline_rounded;
    }
    return Icons.menu_book_outlined;
  }
}

// =========================================================
// CHAPTERS
// =========================================================

class _ChaptersScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  final String programme;

  const _ChaptersScreen({
    required this.subjectId,
    required this.subjectName,
    required this.programme,
  });

  @override
  State<_ChaptersScreen> createState() => _ChaptersScreenState();
}

class _ChaptersScreenState extends State<_ChaptersScreen> {
  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  String _query = '';
  List<Map<String, dynamic>> _chapters = [];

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
      final data = await _db
          .from('learning_chapters')
          .select('id, title, description, chapter_number')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('chapter_number');

      if (!mounted) return;
      setState(() {
        _chapters = List<Map<String, dynamic>>.from(data);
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

  List<Map<String, dynamic>> get _visibleChapters {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _chapters;
    return _chapters.where((c) {
      final haystack =
          '${c['title'] ?? ''} ${c['description'] ?? ''}'.toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleChapters;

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
                    message: 'Could not load chapters.\n$_error',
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
                            size: 28,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.programme,
                          style: const TextStyle(
                            color: AppColors.violet,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (_chapters.length > 5) ...[
                          const SizedBox(height: 16),
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Filter chapters...',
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
                        ],
                        const SizedBox(height: 22),
                        SectionLabel(
                          '${visible.length} PUBLISHED CHAPTER${visible.length == 1 ? '' : 'S'}',
                        ),
                        if (_chapters.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.library_books_outlined,
                            title: 'No chapters published',
                            subtitle: 'Published chapters will appear here.',
                          )
                        else if (visible.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.search_off_rounded,
                            title: 'No matching chapters',
                            subtitle: 'Try a different keyword.',
                          )
                        else
                          ...visible.map(_chapterCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _chapterCard(Map<String, dynamic> chapter) {
    final title = chapter['title']?.toString() ?? 'Untitled chapter';
    final description = chapter['description']?.toString().trim() ?? '';
    final number = chapter['chapter_number'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _ChapterDetailScreen(
                chapterId: chapter['id'].toString(),
                chapterTitle: title,
                subjectName: widget.subjectName,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: AppColors.violet.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Text(
                  number?.toString() ?? '•',
                  style: AppFonts.heading(
                    size: 17,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.heading(size: 15.5)),
                  const SizedBox(height: 4),
                  Text(
                    description.isEmpty
                        ? 'Open topics and learning resources'
                        : description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
  }
}

// =========================================================
// CHAPTER DETAILS: TOPICS + PDF RESOURCES
// =========================================================

class _ChapterDetailScreen extends StatefulWidget {
  final String chapterId;
  final String chapterTitle;
  final String subjectName;

  const _ChapterDetailScreen({
    required this.chapterId,
    required this.chapterTitle,
    required this.subjectName,
  });

  @override
  State<_ChapterDetailScreen> createState() => _ChapterDetailScreenState();
}

class _ChapterDetailScreenState extends State<_ChapterDetailScreen> {
  bool _loading = true;
  String? _error;
  String? _openingResourceId;

  List<Map<String, dynamic>> _topics = [];
  List<Map<String, dynamic>> _resources = [];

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
            .from('learning_topics')
            .select('id, title, content, topic_order')
            .eq('chapter_id', widget.chapterId)
            .eq('is_published', true)
            .order('topic_order'),
        _db
            .from('learning_resources')
            .select(
              'id, title, description, resource_type, file_path, created_at',
            )
            .eq('chapter_id', widget.chapterId)
            .eq('is_published', true)
            .order('created_at', ascending: false),
      ]);

      if (!mounted) return;
      setState(() {
        _topics = List<Map<String, dynamic>>.from(results[0]);
        _resources = List<Map<String, dynamic>>.from(results[1]);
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

  Future<void> _openResource(Map<String, dynamic> resource) async {
    if (_openingResourceId != null) return;
    final id = resource['id'].toString();
    final path = resource['file_path']?.toString();

    if (path == null || path.isEmpty) {
      showAppSnackBar(context, 'Resource file is missing.', isError: true);
      return;
    }

    setState(() => _openingResourceId = id);
    try {
      final url = await _db.storage
          .from('learning-resources')
          .createSignedUrl(path, 3600);

      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        showAppSnackBar(
          context,
          'Could not open this resource on your device.',
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not open resource: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _openingResourceId = null);
    }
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
                    message: 'Could not load chapter.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                      children: [
                        Text(
                          widget.chapterTitle,
                          style: AppFonts.heading(
                            size: 27,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_topics.length} topic${_topics.length == 1 ? '' : 's'} • '
                          '${_resources.length} resource${_resources.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SectionLabel('TOPICS (${_topics.length})'),
                        if (_topics.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.topic_outlined,
                            title: 'No topics published',
                            subtitle: 'Published lessons will appear here.',
                          )
                        else
                          for (var i = 0; i < _topics.length; i++)
                            _topicCard(i, _topics[i]),
                        const SizedBox(height: 18),
                        SectionLabel(
                          'NOTES & RESOURCES (${_resources.length})',
                        ),
                        if (_resources.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.folder_open_outlined,
                            title: 'No resources published',
                            subtitle:
                                'PDFs, worksheets and notes will appear here.',
                          )
                        else
                          ..._resources.map(_resourceCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _topicCard(int index, Map<String, dynamic> topic) {
    final title = topic['title']?.toString() ?? 'Untitled topic';
    final content = topic['content']?.toString().trim() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _TopicReadingScreen(
                topics: _topics,
                initialIndex: index,
                chapterTitle: widget.chapterTitle,
              ),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: AppFonts.heading(
                    size: 15,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.heading(size: 15)),
                  const SizedBox(height: 4),
                  Text(
                    content.isEmpty
                        ? 'Open lesson'
                        : content.replaceAll('\n', ' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
  }

  Widget _resourceCard(Map<String, dynamic> resource) {
    final id = resource['id'].toString();
    final title = resource['title']?.toString() ?? 'Untitled resource';
    final description = resource['description']?.toString().trim() ?? '';
    final type = resource['resource_type']?.toString().toUpperCase() ?? 'PDF';
    final isOpening = _openingResourceId == id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: isOpening ? null : () => _openResource(resource),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.picture_as_pdf_outlined,
                color: AppColors.danger,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppFonts.heading(size: 15)),
                  const SizedBox(height: 4),
                  Text(
                    description.isEmpty ? type : '$type • $description',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            isOpening
                ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.violet,
                    size: 19,
                  ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TOPIC READING SCREEN (WITH FONT SIZE & PREV/NEXT NAV)
// =========================================================

class _TopicReadingScreen extends StatefulWidget {
  final List<Map<String, dynamic>> topics;
  final int initialIndex;
  final String chapterTitle;

  const _TopicReadingScreen({
    required this.topics,
    required this.initialIndex,
    required this.chapterTitle,
  });

  @override
  State<_TopicReadingScreen> createState() => _TopicReadingScreenState();
}

class _TopicReadingScreenState extends State<_TopicReadingScreen> {
  final _scrollController = ScrollController();
  late int _index;
  double _fontSize = 15.5;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goTo(int nextIndex) {
    if (nextIndex < 0 || nextIndex >= widget.topics.length) return;
    setState(() => _index = nextIndex);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topics[_index];
    final title = topic['title']?.toString() ?? 'Untitled topic';
    final content = topic['content']?.toString().trim() ?? '';
    final hasPrev = _index > 0;
    final hasNext = _index < widget.topics.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('LESSON ${_index + 1}/${widget.topics.length}'),
        actions: [
          IconButton(
            tooltip: 'Decrease text size',
            onPressed: _fontSize <= 13
                ? null
                : () => setState(() => _fontSize -= 1.5),
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          IconButton(
            tooltip: 'Increase text size',
            onPressed: _fontSize >= 23
                ? null
                : () => setState(() => _fontSize += 1.5),
            icon: const Icon(Icons.text_increase_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            Text(
              widget.chapterTitle,
              style: const TextStyle(
                color: AppColors.violet,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppFonts.heading(size: 27, weight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            GlassCard(
              padding: const EdgeInsets.all(22),
              child: SelectableText(
                content.isEmpty
                    ? 'No lesson content has been added yet.'
                    : content,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: _fontSize,
                  height: 1.72,
                ),
              ),
            ),
            if (widget.topics.length > 1) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasPrev ? () => _goTo(_index - 1) : null,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: hasNext ? () => _goTo(_index + 1) : null,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Next topic'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
