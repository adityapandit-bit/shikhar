import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/data/student_repository.dart';
import '../../core/state/study_progress.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/study_theme.dart';
import '../../shared/ui.dart';
import 'student_tests.dart';

/// Learn tab: every subject the teacher published for the student's class.
class StudentLibraryView extends StatelessWidget {
  const StudentLibraryView({
    super.key,
    required this.profile,
    required this.subjects,
    required this.onRefresh,
    required this.onOpenSubject,
  });

  final StudentProfile? profile;
  final List<SubjectSummary> subjects;
  final Future<void> Function() onRefresh;
  final ValueChanged<SubjectSummary> onOpenSubject;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final totalChapters =
        subjects.fold<int>(0, (sum, subject) => sum + subject.chapterCount);

    return SafeArea(
      child: RefreshIndicator(
        color: palette.accent,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            const Wordmark(),
            const SizedBox(height: 22),
            Text(
              'Your shelf',
              style: AppFonts.display(size: 29, color: palette.ink),
            ),
            const SizedBox(height: 6),
            Text(
              '${subjects.length} subjects · $totalChapters chapters, '
              'all from your class.',
              style: AppFonts.body(size: 13.5, color: palette.body),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                TagPill(
                  text: (profile?.className ?? 'NOT ASSIGNED').toUpperCase(),
                  color: palette.amber,
                  background: palette.amberSoft,
                  icon: Icons.school_outlined,
                ),
                const SizedBox(width: 8),
                TagPill(
                  text: '${StudyProgress.instance.chaptersOpened} OPENED',
                  color: palette.accent,
                  background: palette.accentSoft,
                  icon: Icons.bookmark_border_rounded,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionLabel('SUBJECTS'),
            if (subjects.isEmpty)
              const EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'Nothing on the shelf yet',
                subtitle:
                    'Your teacher has not published subjects for your class. '
                    'Check back after the next update.',
              )
            else
              for (var i = 0; i < subjects.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SubjectCard(
                    subject: subjects[i],
                    index: i,
                    onTap: () => onOpenSubject(subjects[i]),
                  ),
                ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Published by Ramas Academy teachers',
                style: AppFonts.label(
                  size: 9.5,
                  color: palette.muted,
                  spacing: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.subject,
    required this.index,
    required this.onTap,
  });

  final SubjectSummary subject;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final opened = StudyProgress.instance.chaptersOpenedIn(subject.name);
    final ratio = subject.chapterCount == 0
        ? 0.0
        : (opened / subject.chapterCount).clamp(0.0, 1.0).toDouble();

    final accents = [
      palette.green,
      const Color(0xFF3F8F8A),
      palette.amber,
      palette.blue,
      const Color(0xFF6C55A8),
    ];
    final tint = accents[index % accents.length];

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  _iconFor(subject.name),
                  color: tint,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.name,
                      style: AppFonts.heading(
                        size: 16,
                        color: palette.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      opened == 0
                          ? '${subject.chapterCount} chapters · not started'
                          : 'Chapter $opened of ${subject.chapterCount} in progress',
                      style: AppFonts.body(size: 12, color: palette.body),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: palette.muted),
            ],
          ),
          if (subject.chapterCount > 0) ...[
            const SizedBox(height: 14),
            TrackBar(value: ratio, height: 4, color: tint),
          ],
        ],
      ),
    );
  }

  static IconData _iconFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('math')) return Icons.functions_rounded;
    if (lower.contains('science') ||
        lower.contains('physics') ||
        lower.contains('chem') ||
        lower.contains('bio')) {
      return Icons.science_outlined;
    }
    if (lower.contains('social') || lower.contains('history')) {
      return Icons.public_rounded;
    }
    if (lower.contains('english') || lower.contains('hindi')) {
      return Icons.translate_rounded;
    }
    if (lower.contains('computer')) return Icons.memory_rounded;
    return Icons.menu_book_outlined;
  }
}

/// Chapters of one subject.
class SubjectChaptersScreen extends StatefulWidget {
  const SubjectChaptersScreen({
    super.key,
    required this.subject,
    required this.className,
  });

  final SubjectSummary subject;
  final String className;

  @override
  State<SubjectChaptersScreen> createState() => _SubjectChaptersScreenState();
}

class _SubjectChaptersScreenState extends State<SubjectChaptersScreen> {
  bool _loading = true;
  String? _error;
  List<ChapterSummary> _chapters = const [];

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
      final chapters = await StudentRepository.loadChapters(widget.subject.id);
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return StudentPage(
      title: widget.subject.name,
      actions: [
        IconButton(
          onPressed: _load,
          icon: Icon(Icons.refresh_rounded, size: 20, color: palette.body),
        ),
      ],
      child: _loading
          ? const LoadingState(label: 'Loading chapters')
          : _error != null
              ? ErrorState(message: 'Could not load chapters.\n$_error', onRetry: _load)
              : RefreshIndicator(
                  color: palette.accent,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Text(
                        widget.subject.name,
                        style: AppFonts.display(size: 28, color: palette.ink),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.className} · ${_chapters.length} chapters',
                        style: AppFonts.body(size: 13, color: palette.body),
                      ),
                      const SizedBox(height: 18),
                      TrackBar(
                        value: _chapters.isEmpty
                            ? 0.0
                            : (StudyProgress.instance
                                        .chaptersOpenedIn(widget.subject.name) /
                                    _chapters.length)
                                .clamp(0.0, 1.0)
                                .toDouble(),
                        height: 4,
                      ),
                      const SizedBox(height: 22),
                      const SectionLabel('CHAPTERS'),
                      if (_chapters.isEmpty)
                        const EmptyState(
                          icon: Icons.library_books_outlined,
                          title: 'No chapters published',
                          subtitle: 'Published chapters will appear here.',
                        )
                      else
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < _chapters.length; i++) ...[
                                _ChapterRow(
                                  chapter: _chapters[i],
                                  subject: widget.subject,
                                  className: widget.className,
                                  total: _chapters.length,
                                ),
                                if (i != _chapters.length - 1)
                                  Divider(height: 1, color: palette.hairline),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.chapter,
    required this.subject,
    required this.className,
    required this.total,
  });

  final ChapterSummary chapter;
  final SubjectSummary subject;
  final String className;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return ActionRow(
      iconWidget: Container(
        height: 36,
        width: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.accentSoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          chapter.number.isEmpty ? '•' : chapter.number,
          style: AppFonts.heading(
            size: 14,
            color: palette.accent,
            weight: FontWeight.w700,
          ),
        ),
      ),
      title: chapter.title,
      subtitle: '${chapter.topicCount} topics · '
          '${chapter.resourceCount} resources',
      dense: true,
      onTap: () {
        StudyProgress.instance.recordChapterOpen(
          chapter.id,
          subject: subject.name,
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChapterScreen(
              chapter: chapter,
              subject: subject,
              className: className,
              total: total,
            ),
          ),
        );
      },
    );
  }
}

/// The chapter hub — practice, tests, homework, PDFs, the whole subject.
class ChapterScreen extends StatefulWidget {
  const ChapterScreen({
    super.key,
    required this.chapter,
    required this.subject,
    required this.className,
    required this.total,
  });

  final ChapterSummary chapter;
  final SubjectSummary subject;
  final String className;
  final int total;

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  bool _loading = true;
  String? _error;
  ChapterDetail _detail = const ChapterDetail(topics: [], resources: []);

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
      final detail = await StudentRepository.loadChapter(widget.chapter.id);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _openTopics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TopicsScreen(
          title: widget.chapter.title,
          subject: widget.subject.name,
          topics: _detail.topics,
        ),
      ),
    );
  }

  void _openPdfs() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResourceScreen(
          title: widget.chapter.title,
          resources: _detail.resources,
        ),
      ),
    );
  }

  void _openTests() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentTestsHome()),
    );
  }

  void _openHomework() {
    final homework = _detail.resources
        .where((item) => item.type.toLowerCase().contains('homework'))
        .toList();

    if (homework.isEmpty) {
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Homework', style: AppFonts.display(size: 23)),
              const SizedBox(height: 8),
              Text(
                'No homework yet. When your teacher sets work for this chapter '
                'it will appear here with a due date.',
                style: AppFonts.body(size: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Got it'),
              ),
            ],
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResourceScreen(
          title: '${widget.chapter.title} · homework',
          resources: homework,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final progress = (widget.total == 0)
        ? 0.0
        : (int.tryParse(widget.chapter.number) ?? 1) / widget.total;

    return StudentPage(
      title: null,
      child: _loading
          ? const LoadingState(label: 'Opening chapter')
          : _error != null
              ? ErrorState(message: 'Could not open this chapter.\n$_error', onRetry: _load)
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    Text(
                      '${widget.className.toUpperCase()} · '
                      '${widget.subject.name.toUpperCase()}',
                      style: AppFonts.label(
                        size: 10,
                        color: palette.body,
                        spacing: 1.6,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Chapter ${widget.chapter.number} of ${widget.total}',
                      style: AppFonts.display(size: 26, color: palette.ink),
                    ),
                    const SizedBox(height: 12),
                    TrackBar(
                      value: progress.clamp(0.0, 1.0).toDouble(),
                      height: 3,
                      color: palette.green,
                    ),
                    const SizedBox(height: 22),
                    _PracticeCard(
                      topicCount: _detail.topics.length,
                      onTap: _openTopics,
                    ),
                    const SizedBox(height: 10),
                    _MenuRow(
                      icon: Icons.fact_check_outlined,
                      color: palette.green,
                      title: 'Your Test Corner',
                      subtitle: 'MCQ and written papers for '
                          '${widget.subject.name}',
                      onTap: _openTests,
                    ),
                    _MenuRow(
                      icon: Icons.edit_note_rounded,
                      color: palette.amber,
                      title: 'My Homework',
                      subtitle: 'No homework yet',
                      onTap: _openHomework,
                    ),
                    _MenuRow(
                      icon: Icons.picture_as_pdf_outlined,
                      color: palette.danger,
                      title: 'PDFs',
                      subtitle: '${_detail.pdfs.length} PDFs · assignments, '
                          'notes and tests for the whole subject',
                      onTap: _openPdfs,
                    ),
                    _MenuRow(
                      icon: Icons.play_circle_outline_rounded,
                      color: palette.blue,
                      title: 'Complete Subject',
                      subtitle: '${_detail.topics.length} lessons · the whole '
                          'subject, not one chapter',
                      onTap: _openTopics,
                    ),
                    const SizedBox(height: 18),
                    if (_detail.topics.isNotEmpty) ...[
                      const SectionLabel('LESSONS IN THIS CHAPTER'),
                      for (final topic in _detail.topics)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            onTap: () {
                              StudyProgress.instance.recordTopicRead(
                                topic.id,
                                subject: widget.subject.name,
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TopicReaderScreen(
                                    topic: topic,
                                    chapterTitle: widget.chapter.title,
                                    subject: widget.subject.name,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                IconTile(
                                  icon: Icons.article_outlined,
                                  color: palette.blue,
                                  size: 36,
                                  iconSize: 18,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    topic.title,
                                    style: AppFonts.heading(
                                      size: 14,
                                      color: palette.ink,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 19,
                                  color: palette.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.topicCount, required this.onTap});

  final int topicCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.amberSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.amber.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 20, color: palette.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Practice corner',
                      style: AppFonts.heading(
                        size: 15,
                        color: palette.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$topicCount lessons · flashcards, matching games and '
                      'your mistakes',
                      style: AppFonts.body(size: 11.5, color: palette.body),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: palette.amber),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Column(
      children: [
        ActionRow(
          icon: icon,
          iconColor: color,
          title: title,
          subtitle: subtitle,
          onTap: onTap,
        ),
        Divider(height: 1, color: palette.hairline),
      ],
    );
  }
}

/// All lessons of a chapter as a reading list.
class TopicsScreen extends StatelessWidget {
  const TopicsScreen({
    super.key,
    required this.title,
    required this.subject,
    required this.topics,
  });

  final String title;
  final String subject;
  final List<TopicItem> topics;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return StudentPage(
      title: 'Lessons',
      child: ListView(
        children: [
          Text(title, style: AppFonts.display(size: 26, color: palette.ink)),
          const SizedBox(height: 6),
          Text(
            '$subject · ${topics.length} lessons',
            style: AppFonts.body(size: 13, color: palette.body),
          ),
          const SizedBox(height: 20),
          if (topics.isEmpty)
            const EmptyState(
              icon: Icons.article_outlined,
              title: 'No lessons published',
              subtitle: 'Your teacher has not added lessons to this chapter yet.',
            )
          else
            for (var i = 0; i < topics.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () {
                    StudyProgress.instance.recordTopicRead(
                      topics[i].id,
                      subject: subject,
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TopicReaderScreen(
                          topic: topics[i],
                          chapterTitle: title,
                          subject: subject,
                        ),
                      ),
                    );
                  },
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Text(
                        (i + 1).toString().padLeft(2, '0'),
                        style: AppFonts.label(
                          size: 11,
                          color: palette.muted,
                          spacing: 0.8,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          topics[i].title,
                          style: AppFonts.heading(
                            size: 14.5,
                            color: palette.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 19,
                        color: palette.muted,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class TopicReaderScreen extends StatelessWidget {
  const TopicReaderScreen({
    super.key,
    required this.topic,
    required this.chapterTitle,
    required this.subject,
  });

  final TopicItem topic;
  final String chapterTitle;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return StudentPage(
      title: subject,
      child: ListView(
        children: [
          Text(
            chapterTitle.toUpperCase(),
            style: AppFonts.label(
              size: 9.5,
              color: palette.accent,
              spacing: 1.5,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(topic.title, style: AppFonts.display(size: 27, color: palette.ink)),
          const SizedBox(height: 18),
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: SelectableText(
              topic.content.isEmpty
                  ? 'Your teacher has not written the lesson text yet.'
                  : topic.content,
              style: AppFonts.body(
                size: 14.5,
                color: palette.ink,
                height: 1.75,
              ),
            ),
          ),
          const SizedBox(height: 18),
          GlassCard(
            onTap: () => Navigator.of(context).maybePop(),
            padding: const EdgeInsets.all(16),
            color: palette.accentSoft,
            shadow: false,
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: palette.accent, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Marked as read · +10 XP added to your club',
                    style: AppFonts.body(size: 12.5, color: palette.ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ResourceScreen extends StatelessWidget {
  const ResourceScreen({
    super.key,
    required this.title,
    required this.resources,
  });

  final String title;
  final List<ResourceItem> resources;

  Future<void> _open(BuildContext context, ResourceItem resource) async {
    if (resource.filePath.isEmpty) {
      _toast(context, 'This file is missing.');
      return;
    }

    try {
      final url = await StudentRepository.signedUrl(resource.filePath);
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        _toast(context, 'Could not open this file.');
      }
    } catch (error) {
      if (context.mounted) {
        _toast(context, 'Could not open this file: $error');
      }
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return StudentPage(
      title: 'PDFs & notes',
      child: ListView(
        children: [
          Text(title, style: AppFonts.display(size: 25, color: palette.ink)),
          const SizedBox(height: 6),
          Text(
            '${resources.length} files from your teacher',
            style: AppFonts.body(size: 13, color: palette.body),
          ),
          const SizedBox(height: 18),
          if (resources.isEmpty)
            const EmptyState(
              icon: Icons.picture_as_pdf_outlined,
              title: 'No PDFs yet',
              subtitle: 'Notes, worksheets and papers will appear here.',
            )
          else
            for (final resource in resources)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () => _open(context, resource),
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      IconTile(
                        icon: Icons.picture_as_pdf_outlined,
                        color: palette.danger,
                        size: 38,
                        iconSize: 19,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resource.title,
                              style: AppFonts.heading(
                                size: 14,
                                color: palette.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              resource.description.isEmpty
                                  ? resource.type
                                  : '${resource.type} · ${resource.description}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.body(size: 11.5, color: palette.body),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 17,
                        color: palette.accent,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
