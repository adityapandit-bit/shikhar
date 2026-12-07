import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class TopicManagementScreen extends StatefulWidget {
  const TopicManagementScreen({super.key});

  @override
  State<TopicManagementScreen> createState() => _TopicManagementScreenState();
}

class _TopicManagementScreenState extends State<TopicManagementScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _chapters = [];
  List<Map<String, dynamic>> _topics = [];

  String? _selectedClassId;
  String? _selectedSubjectId;
  String? _selectedChapterId;

  @override
  void initState() {
    super.initState();
    _loadStructure();
  }

  Future<void> _loadStructure() async {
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
      ]);

      if (!mounted) return;

      final nextClasses = List<Map<String, dynamic>>.from(results[0]);
      final nextSubjects = List<Map<String, dynamic>>.from(results[1]);
      final nextChapters = List<Map<String, dynamic>>.from(results[2]);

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
      final validChapterId = validSubjectId == null
          ? null
          : AppFormatters.safeDropdownValue(
              _selectedChapterId,
              nextChapters
                  .where((e) => e['subject_id'].toString() == validSubjectId)
                  .map((e) => e['id'].toString()),
            );

      setState(() {
        _classes = nextClasses;
        _subjects = nextSubjects;
        _chapters = nextChapters;
        _selectedClassId = validClassId;
        _selectedSubjectId = validSubjectId;
        _selectedChapterId = validChapterId;
        if (validChapterId == null) _topics = [];
        _loading = false;
      });

      if (validChapterId != null) await _loadTopics();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadTopics() async {
    final chapterId = _selectedChapterId;
    if (chapterId == null) return;

    try {
      final data = await _supabase
          .from('learning_topics')
          .select()
          .eq('chapter_id', chapterId)
          .order('topic_order');

      if (!mounted) return;
      setState(() => _topics = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not load topics: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredSubjects => _selectedClassId == null
      ? []
      : _subjects
          .where((e) => e['class_id'].toString() == _selectedClassId)
          .toList();

  List<Map<String, dynamic>> get _filteredChapters => _selectedSubjectId == null
      ? []
      : _chapters
          .where((e) => e['subject_id'].toString() == _selectedSubjectId)
          .toList();

  Future<void> _showTopicDialog({Map<String, dynamic>? topic}) async {
    final formKey = GlobalKey<FormState>();
    final titleController =
        TextEditingController(text: topic?['title']?.toString() ?? '');
    final contentController =
        TextEditingController(text: topic?['content']?.toString() ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(topic == null ? 'Create topic' : 'Edit topic'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Topic title'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Topic title is required'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: contentController,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    labelText: 'Topic content',
                    hintText: 'Write clear notes and examples...',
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
    );

    final title = titleController.text.trim();
    final content = contentController.text.trim();
    titleController.dispose();
    contentController.dispose();

    if (ok != true || title.isEmpty) return;

    await _saveTopic(title: title, content: content, topic: topic);
  }

  Future<void> _saveTopic({
    required String title,
    required String content,
    Map<String, dynamic>? topic,
  }) async {
    if (_selectedChapterId == null || _saving) return;

    setState(() => _saving = true);

    try {
      if (topic == null) {
        final next = AppFormatters.nextOrderNumber(_topics, 'topic_order');

        await _supabase.from('learning_topics').insert({
          'chapter_id': _selectedChapterId,
          'title': title,
          'content': content,
          'topic_order': next,
          'is_published': false,
        });
        if (mounted) {
          showAppSnackBar(context, 'Topic created as draft', isSuccess: true);
        }
      } else {
        await _supabase
            .from('learning_topics')
            .update({'title': title, 'content': content})
            .eq('id', topic['id']);
        if (mounted) {
          showAppSnackBar(context, 'Topic updated', isSuccess: true);
        }
      }

      await _loadTopics();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save topic: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _moveTopic(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _topics.length || _saving) return;

    final current = _topics[index];
    final other = _topics[target];
    final currentOrder = (current['topic_order'] as num?)?.toInt() ?? index + 1;
    final otherOrder = (other['topic_order'] as num?)?.toInt() ?? target + 1;

    setState(() => _saving = true);
    try {
      await Future.wait<dynamic>([
        _supabase
            .from('learning_topics')
            .update({'topic_order': otherOrder})
            .eq('id', current['id']),
        _supabase
            .from('learning_topics')
            .update({'topic_order': currentOrder})
            .eq('id', other['id']),
      ]);
      await _loadTopics();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not reorder topics: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _togglePublish(Map<String, dynamic> topic) async {
    final nextPublished = topic['is_published'] != true;
    try {
      await _supabase
          .from('learning_topics')
          .update({'is_published': nextPublished})
          .eq('id', topic['id']);
      await _loadTopics();
      if (mounted) {
        showAppSnackBar(
          context,
          nextPublished ? 'Topic published' : 'Topic moved to draft',
          isSuccess: nextPublished,
        );
      }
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

  Future<void> _setAllPublished(bool value) async {
    final chapterId = _selectedChapterId;
    if (chapterId == null || _topics.isEmpty) return;

    final ok = await showConfirmDialog(
      context,
      title: value ? 'Publish all topics?' : 'Unpublish all topics?',
      message: value
          ? 'All ${_topics.length} topics in this chapter will become visible to students.'
          : 'All ${_topics.length} topics in this chapter will be hidden as drafts.',
      confirmLabel: value ? 'Publish all' : 'Unpublish all',
    );
    if (!ok || !mounted) return;

    try {
      await _supabase
          .from('learning_topics')
          .update({'is_published': value})
          .eq('chapter_id', chapterId);
      if (mounted) {
        showAppSnackBar(
          context,
          value ? 'All topics published' : 'All topics hidden',
          isSuccess: value,
        );
      }
      await _loadTopics();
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

  Future<void> _deleteTopic(Map<String, dynamic> topic) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete topic?',
      message:
          'Permanently delete "${topic['title'] ?? 'this topic'}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _supabase.from('learning_topics').delete().eq('id', topic['id']);
      if (mounted) showAppSnackBar(context, 'Topic deleted');
      await _loadTopics();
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('LESSON TOPICS'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadStructure,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load lesson structure.\n$_error',
                    onRetry: _loadStructure,
                  )
                : RefreshIndicator(
                    onRefresh: _loadStructure,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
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
                        AppDropdown(
                          value: _selectedClassId,
                          hint: 'Choose a programme',
                          items: _classes
                              .map(
                                (e) => MapEntry(
                                  e['id'].toString(),
                                  e['name'].toString(),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _selectedClassId = v;
                            _selectedSubjectId = null;
                            _selectedChapterId = null;
                            _topics = [];
                          }),
                        ),
                        const SizedBox(height: 16),
                        const SectionLabel('SUBJECT'),
                        AppDropdown(
                          value: _selectedSubjectId,
                          hint: _selectedClassId == null
                              ? 'Select a programme first'
                              : 'Choose a subject',
                          items: _filteredSubjects
                              .map(
                                (e) => MapEntry(
                                  e['id'].toString(),
                                  e['name'].toString(),
                                ),
                              )
                              .toList(),
                          onChanged: _selectedClassId == null
                              ? null
                              : (v) => setState(() {
                                    _selectedSubjectId = v;
                                    _selectedChapterId = null;
                                    _topics = [];
                                  }),
                        ),
                        const SizedBox(height: 16),
                        const SectionLabel('CHAPTER'),
                        AppDropdown(
                          value: _selectedChapterId,
                          hint: _selectedSubjectId == null
                              ? 'Select a subject first'
                              : 'Choose a chapter',
                          items: _filteredChapters
                              .map(
                                (e) => MapEntry(
                                  e['id'].toString(),
                                  e['title'].toString(),
                                ),
                              )
                              .toList(),
                          onChanged: _selectedSubjectId == null
                              ? null
                              : (v) {
                                  setState(() {
                                    _selectedChapterId = v;
                                    _topics = [];
                                  });
                                  _loadTopics();
                                },
                        ),
                        const SizedBox(height: 26),
                        if (_selectedChapterId == null)
                          const EmptyStateCard(
                            icon: Icons.topic_outlined,
                            title: 'Select a chapter',
                            subtitle:
                                'Choose a chapter above to write, reorder, or publish lesson topics.',
                          )
                        else ...[
                          Row(
                            children: [
                              Expanded(
                                child: SectionLabel(
                                  'TOPICS (${_topics.length})',
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed:
                                    _saving ? null : () => _showTopicDialog(),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add topic'),
                              ),
                            ],
                          ),
                          if (_topics.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => _setAllPublished(true),
                                      child: const Text('Publish all'),
                                    ),
                                  ),
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => _setAllPublished(false),
                                      child: const Text('Unpublish all'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          if (_topics.isEmpty)
                            const EmptyStateCard(
                              icon: Icons.edit_note_rounded,
                              title: 'No topics yet',
                              subtitle:
                                  'Add the first topic manually or draft topics using SHIKHAR AI.',
                            )
                          else
                            for (var i = 0; i < _topics.length; i++)
                              _topicCard(i, _topics[i]),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _topicCard(int index, Map<String, dynamic> topic) {
    final published = topic['is_published'] == true;
    final preview = (topic['content'] ?? '').toString().replaceAll('\n', ' ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: AppFonts.heading(
                        size: 13.5,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic['title']?.toString() ?? 'Untitled',
                        style: AppFonts.heading(size: 15.5),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        preview.trim().isEmpty
                            ? 'No content written yet.'
                            : preview,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                StatusBadge(
                  label: published ? 'Published' : 'Draft',
                  color: published ? AppColors.success : AppColors.warning,
                  icon: published ? Icons.public : Icons.lock_outline,
                ),
                const Spacer(),
                if (_topics.length > 1) ...[
                  IconButton(
                    tooltip: 'Move up',
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        index == 0 || _saving ? null : () => _moveTopic(index, -1),
                    icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 22),
                  ),
                  IconButton(
                    tooltip: 'Move down',
                    visualDensity: VisualDensity.compact,
                    onPressed: index == _topics.length - 1 || _saving
                        ? null
                        : () => _moveTopic(index, 1),
                    icon:
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
                  ),
                ],
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showTopicDialog(topic: topic),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: published ? 'Unpublish' : 'Publish',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _togglePublish(topic),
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
                  onPressed: () => _deleteTopic(topic),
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
