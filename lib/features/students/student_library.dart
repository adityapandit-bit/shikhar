import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';

final _db = Supabase.instance.client;

class _Item {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function() next;

  const _Item({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.next,
  });
}

class _ListScreen extends StatefulWidget {
  final String title;
  final String heading;
  final String emptyText;
  final Future<List<_Item>> Function() load;

  const _ListScreen({
    required this.title,
    required this.heading,
    required this.emptyText,
    required this.load,
  });

  @override
  State<_ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<_ListScreen> {
  late Future<List<_Item>> _future;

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
        child: FutureBuilder<List<_Item>>(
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
                    'Could not load. Pull down to retry.\n${snapshot.error}',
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
                            Container(
                              height: 46,
                              width: 46,
                              decoration: BoxDecoration(
                                gradient: AppGradients.primary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                item.icon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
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
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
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

class StudentClassesScreen extends StatelessWidget {
  const StudentClassesScreen({super.key});

  static Future<List<_Item>> _load() async {
    final data = await _db
        .from('learning_classes')
        .select()
        .eq('is_active', true)
        .order('name');

    return List<Map<String, dynamic>>.from(data).map((c) {
      return _Item(
        title: c['name'].toString(),
        subtitle: 'Open subjects',
        icon: Icons.school_outlined,
        next: () => _SubjectsScreen(
          classId: c['id'].toString(),
          className: c['name'].toString(),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _ListScreen(
      title: 'MY CLASSES',
      heading: 'Choose your class',
      emptyText: 'No classes available yet.',
      load: _load,
    );
  }
}

class _SubjectsScreen extends StatelessWidget {
  final String classId;
  final String className;

  const _SubjectsScreen({required this.classId, required this.className});

  Future<List<_Item>> _load() async {
    final data = await _db
        .from('learning_subjects')
        .select()
        .eq('class_id', classId)
        .eq('is_active', true)
        .order('name');

    return List<Map<String, dynamic>>.from(data).map((s) {
      return _Item(
        title: s['name'].toString(),
        subtitle: 'Open chapters',
        icon: Icons.menu_book_outlined,
        next: () => _ChaptersScreen(
          subjectId: s['id'].toString(),
          subjectName: s['name'].toString(),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _ListScreen(
      title: className.toUpperCase(),
      heading: 'Subjects',
      emptyText: 'No subjects added yet.',
      load: _load,
    );
  }
}

class _ChaptersScreen extends StatelessWidget {
  final String subjectId;
  final String subjectName;

  const _ChaptersScreen({
    required this.subjectId,
    required this.subjectName,
  });

  Future<List<_Item>> _load() async {
    final data = await _db
        .from('learning_chapters')
        .select()
        .eq('subject_id', subjectId)
        .eq('is_published', true)
        .order('chapter_number');

    return List<Map<String, dynamic>>.from(data).map((c) {
      return _Item(
        title: c['title']?.toString() ?? 'Untitled',
        subtitle: c['description']?.toString() ?? '',
        icon: Icons.library_books_outlined,
        next: () => _ChapterScreen(chapter: c),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _ListScreen(
      title: subjectName.toUpperCase(),
      heading: 'Chapters',
      emptyText: 'No chapters published yet.',
      load: _load,
    );
  }
}

class _ChapterScreen extends StatefulWidget {
  final Map<String, dynamic> chapter;

  const _ChapterScreen({required this.chapter});

  @override
  State<_ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<_ChapterScreen> {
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
      final id = widget.chapter['id'];

      final t = await _db
          .from('learning_topics')
          .select()
          .eq('chapter_id', id)
          .eq('is_published', true)
          .order('topic_order');

      final r = await _db
          .from('learning_resources')
          .select()
          .eq('chapter_id', id)
          .eq('is_published', true)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        topics = List<Map<String, dynamic>>.from(t);
        resources = List<Map<String, dynamic>>.from(r);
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
      final url = await _db.storage
          .from('learning-resources')
          .createSignedUrl(resource['file_path'].toString(), 3600);

      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );

      if (!ok && mounted) _message('Could not open this file.');
    } catch (e) {
      if (mounted) _message('Could not open file: $e');
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.cyan,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.3,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: onTap,
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          (widget.chapter['title'] ?? 'Chapter').toString(),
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
                        'Could not load: $error',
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
                        _label('TOPICS'),
                        if (topics.isEmpty)
                          const Text(
                            'No topics published yet.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ...topics.map((topic) {
                          return _row(
                            icon: Icons.topic_outlined,
                            title: topic['title']?.toString() ?? 'Untitled',
                            subtitle: topic['content']?.toString() ?? '',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _TopicScreen(topic: topic),
                              ),
                            ),
                          );
                        }),
                        _label('NOTES & PDFS'),
                        if (resources.isEmpty)
                          const Text(
                            'No files published yet.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ...resources.map((resource) {
                          return _row(
                            icon: Icons.picture_as_pdf,
                            title:
                                resource['title']?.toString() ?? 'Untitled',
                            subtitle:
                                resource['description']?.toString() ?? '',
                            onTap: () => _openResource(resource),
                          );
                        }),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _TopicScreen extends StatelessWidget {
  final Map<String, dynamic> topic;

  const _TopicScreen({required this.topic});

  @override
  Widget build(BuildContext context) {
    final content = (topic['content'] ?? '').toString().trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          (topic['title'] ?? 'Topic').toString(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              (topic['title'] ?? 'Topic').toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 18),
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: SelectableText(
                content.isEmpty ? 'No content added for this topic.' : content,
                style: const TextStyle(
                  color: AppColors.textSecondary,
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
