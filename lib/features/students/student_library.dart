import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';

final _db = Supabase.instance.client;

// =========================================================
// SUBJECTS: ONLY THE STUDENT'S ASSIGNED PROGRAMME
// =========================================================

class StudentClassesScreen extends StatefulWidget {
  const StudentClassesScreen({super.key});

  @override
  State<StudentClassesScreen> createState() => _StudentClassesScreenState();
}

class _StudentClassesScreenState extends State<StudentClassesScreen> {
  bool loading = true;
  String? error;
  String programme = '';
  List<Map<String, dynamic>> subjects = [];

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
          programme = 'Not assigned';
          subjects = [];
          loading = false;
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
        programme = classData is Map && classData['name'] != null
            ? classData['name'].toString()
            : 'My Programme';

        subjects = List<Map<String, dynamic>>.from(subjectData);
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
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? _ErrorView(
                    message: 'Could not load your subjects.\n$error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                      children: [
                        Text(
                          programme,
                          style: AppFonts.heading(
                            size: 28,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Choose a subject to continue learning.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SectionLabel('MY SUBJECTS'),
                        if (programme == 'Not assigned')
                          const _EmptyCard(
                            icon: Icons.school_outlined,
                            title: 'Programme not assigned',
                            subtitle:
                                'Ask your administrator to assign your class or programme.',
                          )
                        else if (subjects.isEmpty)
                          const _EmptyCard(
                            icon: Icons.menu_book_outlined,
                            title: 'No subjects available',
                            subtitle:
                                'Your programme has no active subjects yet.',
                          )
                        else
                          ...subjects.map(_subjectCard),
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
            MaterialPageRoute(
              builder: (_) => _ChaptersScreen(
                subjectId: subject['id'].toString(),
                subjectName: title,
                programme: programme,
              ),
            ),
          );
        },
        child: Row(
          children: [
            _GradientIcon(
              icon: _subjectIcon(title),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppFonts.heading(size: 16),
                  ),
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

    if (value.contains('math')) {
      return Icons.calculate_outlined;
    }

    if (value.contains('physics') ||
        value.contains('chemistry') ||
        value.contains('science')) {
      return Icons.science_outlined;
    }

    if (value.contains('computer')) {
      return Icons.computer_outlined;
    }

    if (value.contains('history') ||
        value.contains('geography') ||
        value.contains('social')) {
      return Icons.public_outlined;
    }

    if (value.contains('account')) {
      return Icons.account_balance_outlined;
    }

    if (value.contains('business') || value.contains('economics')) {
      return Icons.business_center_outlined;
    }

    if (value.contains('english') || value.contains('hindi')) {
      return Icons.translate_rounded;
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
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> chapters = [];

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
          .from('learning_chapters')
          .select('id, title, description, chapter_number')
          .eq('subject_id', widget.subjectId)
          .eq('is_published', true)
          .order('chapter_number');

      if (!mounted) return;

      setState(() {
        chapters = List<Map<String, dynamic>>.from(data);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName.toUpperCase()),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? _ErrorView(
                    message: 'Could not load chapters.\n$error',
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
                        const SizedBox(height: 22),
                        SectionLabel(
                          '${chapters.length} PUBLISHED CHAPTERS',
                        ),
                        if (chapters.isEmpty)
                          const _EmptyCard(
                            icon: Icons.library_books_outlined,
                            title: 'No chapters published',
                            subtitle:
                                'Published chapters will appear here.',
                          )
                        else
                          ...chapters.map(_chapterCard),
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
            MaterialPageRoute(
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
                  Text(
                    title,
                    style: AppFonts.heading(size: 15.5),
                  ),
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
  State<_ChapterDetailScreen> createState() =>
      _ChapterDetailScreenState();
}

class _ChapterDetailScreenState extends State<_ChapterDetailScreen> {
  bool loading = true;
  String? error;

  List<Map<String, dynamic>> topics = [];
  List<Map<String, dynamic>> resources = [];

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
      final topicData = await _db
          .from('learning_topics')
          .select('id, title, content, topic_order')
          .eq('chapter_id', widget.chapterId)
          .eq('is_published', true)
          .order('topic_order');

      final resourceData = await _db
          .from('learning_resources')
          .select(
            'id, title, description, resource_type, file_path, created_at',
          )
          .eq('chapter_id', widget.chapterId)
          .eq('is_published', true)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        topics = List<Map<String, dynamic>>.from(topicData);
        resources = List<Map<String, dynamic>>.from(resourceData);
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

  Future<void> _openResource(Map<String, dynamic> resource) async {
    try {
      final path = resource['file_path']?.toString();

      if (path == null || path.isEmpty) {
        _message('Resource file is missing.');
        return;
      }

      final url = await _db.storage
          .from('learning-resources')
          .createSignedUrl(path, 3600);

      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        _message('Could not open this resource.');
      }
    } catch (e) {
      _message('Could not open resource: $e');
    }
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName.toUpperCase()),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? _ErrorView(
                    message: 'Could not load chapter.\n$error',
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
                        const SizedBox(height: 7),
                        Text(
                          '${topics.length} topics • '
                          '${resources.length} resources',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SectionLabel('TOPICS (${topics.length})'),
                        if (topics.isEmpty)
                          const _EmptyCard(
                            icon: Icons.topic_outlined,
                            title: 'No topics published',
                            subtitle:
                                'Published lessons will appear here.',
                          )
                        else
                          ...topics.map(_topicCard),
                        const SizedBox(height: 18),
                        SectionLabel(
                          'NOTES & RESOURCES (${resources.length})',
                        ),
                        if (resources.isEmpty)
                          const _EmptyCard(
                            icon: Icons.folder_open_outlined,
                            title: 'No resources published',
                            subtitle:
                                'PDFs, worksheets and notes will appear here.',
                          )
                        else
                          ...resources.map(_resourceCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _topicCard(Map<String, dynamic> topic) {
    final title = topic['title']?.toString() ?? 'Untitled topic';
    final content = topic['content']?.toString().trim() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _TopicReadingScreen(
                title: title,
                content: content,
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
                color: AppColors.cyan.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.topic_outlined,
                color: AppColors.cyan,
                size: 21,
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
    final title = resource['title']?.toString() ?? 'Untitled resource';
    final description =
        resource['description']?.toString().trim() ?? '';
    final type =
        resource['resource_type']?.toString().toUpperCase() ?? 'PDF';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _openResource(resource),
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
            const Icon(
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
// TOPIC READING SCREEN
// =========================================================

class _TopicReadingScreen extends StatelessWidget {
  final String title;
  final String content;
  final String chapterTitle;

  const _TopicReadingScreen({
    required this.title,
    required this.content,
    required this.chapterTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LESSON'),
      ),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            Text(
              chapterTitle,
              style: const TextStyle(
                color: AppColors.violet,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppFonts.heading(
                size: 28,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
            GlassCard(
              padding: const EdgeInsets.all(22),
              child: SelectableText(
                content.isEmpty
                    ? 'No lesson content has been added yet.'
                    : content,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15.5,
                  height: 1.7,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// REUSABLE WIDGETS
// =========================================================

class _GradientIcon extends StatelessWidget {
  final IconData icon;

  const _GradientIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 48,
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: 23,
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: AppColors.violet.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              icon,
              color: AppColors.violet,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppFonts.heading(size: 16),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _ErrorView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.danger,
                size: 34,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
