import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';

class TopicManagementScreen extends StatefulWidget {
  const TopicManagementScreen({super.key});

  @override
  State<TopicManagementScreen> createState() => _TopicManagementScreenState();
}

class _TopicManagementScreenState extends State<TopicManagementScreen> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  bool saving = false;
  String? error;

  List<Map<String, dynamic>> classes = [];
  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> chapters = [];
  List<Map<String, dynamic>> topics = [];

  String? selectedClassId;
  String? selectedSubjectId;
  String? selectedChapterId;

  @override
  void initState() {
    super.initState();
    loadStructure();
  }

  Future<void> loadStructure() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final c = await supabase
          .from('learning_classes')
          .select('id, name')
          .order('name');
      final s = await supabase
          .from('learning_subjects')
          .select('id, name, class_id')
          .order('name');
      final ch = await supabase
          .from('learning_chapters')
          .select('id, title, subject_id, chapter_number')
          .order('chapter_number');

      if (!mounted) return;

      setState(() {
        classes = List<Map<String, dynamic>>.from(c);
        subjects = List<Map<String, dynamic>>.from(s);
        chapters = List<Map<String, dynamic>>.from(ch);
        loading = false;
      });

      if (selectedChapterId != null) await loadTopics();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> loadTopics() async {
    if (selectedChapterId == null) return;

    try {
      final data = await supabase
          .from('learning_topics')
          .select()
          .eq('chapter_id', selectedChapterId!)
          .order('topic_order');

      if (!mounted) return;
      setState(() => topics = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      message('Could not load topics: $e');
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<Map<String, dynamic>> get filteredSubjects => selectedClassId == null
      ? []
      : subjects
          .where((e) => e['class_id'].toString() == selectedClassId)
          .toList();

  List<Map<String, dynamic>> get filteredChapters => selectedSubjectId == null
      ? []
      : chapters
          .where((e) => e['subject_id'].toString() == selectedSubjectId)
          .toList();

  Future<void> showTopicDialog({Map<String, dynamic>? topic}) async {
    final titleC =
        TextEditingController(text: topic?['title']?.toString() ?? '');
    final contentC =
        TextEditingController(text: topic?['content']?.toString() ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(topic == null ? 'Create topic' : 'Edit topic'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleC,
                decoration: const InputDecoration(labelText: 'Topic title'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: contentC,
                maxLines: 12,
                decoration: const InputDecoration(
                  labelText: 'Topic content',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final title = titleC.text.trim();
    final content = contentC.text.trim();
    titleC.dispose();
    contentC.dispose();

    if (ok != true || title.isEmpty) return;

    await saveTopic(title: title, content: content, topic: topic);
  }

  Future<void> saveTopic({
    required String title,
    required String content,
    Map<String, dynamic>? topic,
  }) async {
    if (selectedChapterId == null || saving) return;

    setState(() => saving = true);

    try {
      if (topic == null) {
        var next = 1;
        for (final t in topics) {
          final n = (t['topic_order'] as num?)?.toInt() ?? 0;
          if (n >= next) next = n + 1;
        }

        await supabase.from('learning_topics').insert({
          'chapter_id': selectedChapterId,
          'title': title,
          'content': content,
          'topic_order': next,
          'is_published': false,
        });
        message('Topic created as draft');
      } else {
        await supabase
            .from('learning_topics')
            .update({'title': title, 'content': content}).eq('id', topic['id']);
        message('Topic updated');
      }

      await loadTopics();
    } catch (e) {
      message('Could not save topic: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> togglePublish(Map<String, dynamic> topic) async {
    try {
      await supabase
          .from('learning_topics')
          .update({'is_published': !(topic['is_published'] == true)}).eq(
              'id', topic['id']);
      await loadTopics();
    } catch (e) {
      message('Update failed: $e');
    }
  }

  Future<void> setAllPublished(bool value) async {
    if (selectedChapterId == null) return;

    try {
      await supabase
          .from('learning_topics')
          .update({'is_published': value}).eq('chapter_id', selectedChapterId!);
      message(value ? 'All topics published' : 'All topics hidden');
      await loadTopics();
    } catch (e) {
      message('Update failed: $e');
    }
  }

  Future<void> deleteTopic(Map<String, dynamic> topic) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete topic?'),
        content: const Text('This topic will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await supabase.from('learning_topics').delete().eq('id', topic['id']);
      message('Topic deleted');
      await loadTopics();
    } catch (e) {
      message('Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LESSON TOPICS'),
        actions: [
          IconButton(
            onPressed: loadStructure,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load.\n$error',
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                    children: [
                      Text(
                        'Build your lessons',
                        style: AppFonts.heading(
                          size: 26,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pick a programme, subject and chapter.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 22),
                      const SectionLabel('PROGRAMME'),
                      _dropdown(
                        value: selectedClassId,
                        hint: 'Choose a programme',
                        items: classes
                            .map((e) => MapEntry(
                                e['id'].toString(), e['name'].toString()))
                            .toList(),
                        onChanged: (v) => setState(() {
                          selectedClassId = v;
                          selectedSubjectId = null;
                          selectedChapterId = null;
                          topics = [];
                        }),
                      ),
                      const SizedBox(height: 16),
                      const SectionLabel('SUBJECT'),
                      _dropdown(
                        value: selectedSubjectId,
                        hint: selectedClassId == null
                            ? 'Select a programme first'
                            : 'Choose a subject',
                        items: filteredSubjects
                            .map((e) => MapEntry(
                                e['id'].toString(), e['name'].toString()))
                            .toList(),
                        onChanged: selectedClassId == null
                            ? null
                            : (v) => setState(() {
                                  selectedSubjectId = v;
                                  selectedChapterId = null;
                                  topics = [];
                                }),
                      ),
                      const SizedBox(height: 16),
                      const SectionLabel('CHAPTER'),
                      _dropdown(
                        value: selectedChapterId,
                        hint: selectedSubjectId == null
                            ? 'Select a subject first'
                            : 'Choose a chapter',
                        items: filteredChapters
                            .map((e) => MapEntry(
                                e['id'].toString(), e['title'].toString()))
                            .toList(),
                        onChanged: selectedSubjectId == null
                            ? null
                            : (v) {
                                setState(() {
                                  selectedChapterId = v;
                                  topics = [];
                                });
                                loadTopics();
                              },
                      ),
                      const SizedBox(height: 26),
                      if (selectedChapterId == null)
                        const GlassCard(
                          padding: EdgeInsets.all(22),
                          child: Text(
                            'Select a chapter to manage its topics.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: SectionLabel(
                                'TOPICS (${topics.length})',
                                padding: EdgeInsets.zero,
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed:
                                  saving ? null : () => showTopicDialog(),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add topic'),
                            ),
                          ],
                        ),
                        if (topics.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => setAllPublished(true),
                                    child: const Text('Publish all'),
                                  ),
                                ),
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => setAllPublished(false),
                                    child: const Text('Unpublish all'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 10),
                        if (topics.isEmpty)
                          const GlassCard(
                            padding: EdgeInsets.all(22),
                            child: Text(
                              'No topics yet. Add the first one.',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        else
                          ...topics.map(_topicCard),
                      ],
                    ],
                  ),
      ),
    );
  }

  Widget _dropdown({
    required String? value,
    required String hint,
    required List<MapEntry<String, String>> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          dropdownColor: Colors.white,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
          items: items.map((e) {
            return DropdownMenuItem<String>(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _topicCard(Map<String, dynamic> topic) {
    final published = topic['is_published'] == true;
    final color = published ? AppColors.success : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              topic['title']?.toString() ?? 'Untitled',
              style: AppFonts.heading(size: 15.5),
            ),
            const SizedBox(height: 6),
            Text(
              (topic['content'] ?? '').toString().replaceAll('\n', ' '),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  published ? Icons.public : Icons.lock_outline,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 5),
                Text(
                  published ? 'Published' : 'Draft',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => showTopicDialog(topic: topic),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                  ),
                ),
                IconButton(
                  tooltip: published ? 'Unpublish' : 'Publish',
                  onPressed: () => togglePublish(topic),
                  icon: Icon(
                    published ? Icons.visibility : Icons.visibility_off,
                    color: AppColors.violet,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => deleteTopic(topic),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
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
