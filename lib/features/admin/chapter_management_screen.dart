import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class ChapterManagementScreen extends StatefulWidget {
  const ChapterManagementScreen({super.key});

  @override
  State<ChapterManagementScreen> createState() =>
      _ChapterManagementScreenState();
}

class _ChapterManagementScreenState extends State<ChapterManagementScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _chapters = [];

  String? _selectedClassId;
  String? _selectedSubjectId;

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
        _supabase.from('learning_classes').select().order('name'),
        _supabase.from('learning_subjects').select().order('name'),
        _supabase
            .from('learning_chapters')
            .select()
            .order('chapter_number')
            .order('created_at'),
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

      setState(() {
        _classes = nextClasses;
        _subjects = nextSubjects;
        _chapters = nextChapters;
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

  List<Map<String, dynamic>> get _filteredSubjects {
    if (_selectedClassId == null) return [];
    return _subjects
        .where((e) => e['class_id'].toString() == _selectedClassId)
        .toList();
  }

  List<Map<String, dynamic>> get _filteredChapters {
    if (_selectedSubjectId == null) return [];
    return _chapters
        .where((e) => e['subject_id'].toString() == _selectedSubjectId)
        .toList();
  }

  Map<String, dynamic>? get _selectedClass {
    if (_selectedClassId == null) return null;
    for (final c in _classes) {
      if (c['id'].toString() == _selectedClassId) return c;
    }
    return null;
  }

  Map<String, dynamic>? get _selectedSubject {
    if (_selectedSubjectId == null) return null;
    for (final s in _subjects) {
      if (s['id'].toString() == _selectedSubjectId) return s;
    }
    return null;
  }

  // ---------------------------------------------------------
  // PROGRAMMES (CLASSES)
  // ---------------------------------------------------------

  Future<void> _showClassDialog({Map<String, dynamic>? item}) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: item?['name']?.toString() ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Add programme' : 'Rename programme'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Programme / class name',
              hintText: 'e.g. Class 8 or NDA',
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Name is required' : null,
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

    final name = nameController.text.trim();
    nameController.dispose();
    if (ok != true || name.isEmpty) return;

    try {
      if (item == null) {
        final created = await _supabase
            .from('learning_classes')
            .insert({'name': name, 'is_active': true})
            .select('id')
            .single();
        _selectedClassId = created['id'].toString();
        _selectedSubjectId = null;
        if (mounted) {
          showAppSnackBar(context, 'Programme added', isSuccess: true);
        }
      } else {
        await _supabase
            .from('learning_classes')
            .update({'name': name})
            .eq('id', item['id']);
        if (mounted) {
          showAppSnackBar(context, 'Programme updated', isSuccess: true);
        }
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save programme: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteSelectedClass() async {
    final item = _selectedClass;
    if (item == null) return;

    final ok = await showConfirmDialog(
      context,
      title: 'Delete programme?',
      message:
          'Delete "${item['name']}"? Subjects and chapters under it may also be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _supabase.from('learning_classes').delete().eq('id', item['id']);
      if (mounted) {
        showAppSnackBar(context, 'Programme deleted');
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not delete programme: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  // ---------------------------------------------------------
  // SUBJECTS
  // ---------------------------------------------------------

  Future<void> _showSubjectDialog({Map<String, dynamic>? item}) async {
    if (item == null && _selectedClassId == null) {
      showAppSnackBar(context, 'Please select a programme first.');
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: item?['name']?.toString() ?? '',
    );
    final descController = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Add subject' : 'Edit subject'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Subject name',
                    hintText: 'e.g. Mathematics',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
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

    final name = nameController.text.trim();
    final description = descController.text.trim();
    nameController.dispose();
    descController.dispose();
    if (ok != true || name.isEmpty) return;

    try {
      if (item == null) {
        final created = await _supabase
            .from('learning_subjects')
            .insert({
              'class_id': _selectedClassId,
              'name': name,
              if (description.isNotEmpty) 'description': description,
              'is_active': true,
            })
            .select('id')
            .single();
        _selectedSubjectId = created['id'].toString();
        if (mounted) {
          showAppSnackBar(context, 'Subject added', isSuccess: true);
        }
      } else {
        await _supabase.from('learning_subjects').update({
          'name': name,
          'description': description,
        }).eq('id', item['id']);
        if (mounted) {
          showAppSnackBar(context, 'Subject updated', isSuccess: true);
        }
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save subject: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _deleteSelectedSubject() async {
    final item = _selectedSubject;
    if (item == null) return;

    final ok = await showConfirmDialog(
      context,
      title: 'Delete subject?',
      message:
          'Delete "${item['name']}"? Its chapters, topics, and tests may also be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _supabase.from('learning_subjects').delete().eq('id', item['id']);
      if (mounted) showAppSnackBar(context, 'Subject deleted');
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not delete subject: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  // ---------------------------------------------------------
  // CHAPTERS
  // ---------------------------------------------------------

  Future<void> _showChapterDialog({Map<String, dynamic>? chapter}) async {
    if (chapter == null && _selectedSubjectId == null) {
      showAppSnackBar(context, 'Please select a subject first.');
      return;
    }

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(
      text: chapter?['title']?.toString() ?? '',
    );
    final descController = TextEditingController(
      text: chapter?['description']?.toString() ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(chapter == null ? 'Create chapter' : 'Edit chapter'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Chapter title',
                    hintText: 'e.g. Polynomials',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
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
    final description = descController.text.trim();
    titleController.dispose();
    descController.dispose();
    if (ok != true || title.isEmpty) return;

    try {
      if (chapter == null) {
        final nextNumber = AppFormatters.nextOrderNumber(
          _filteredChapters,
          'chapter_number',
        );
        await _supabase.from('learning_chapters').insert({
          'subject_id': _selectedSubjectId,
          'title': title,
          'description': description,
          'chapter_number': nextNumber,
          'is_published': false,
        });
        if (mounted) {
          showAppSnackBar(
            context,
            'Chapter created as draft',
            isSuccess: true,
          );
        }
      } else {
        await _supabase.from('learning_chapters').update({
          'title': title,
          'description': description,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', chapter['id']);
        if (mounted) {
          showAppSnackBar(context, 'Chapter updated', isSuccess: true);
        }
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save chapter: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _togglePublish(Map<String, dynamic> chapter) async {
    final nextPublished = chapter['is_published'] != true;
    try {
      await _supabase.from('learning_chapters').update({
        'is_published': nextPublished,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', chapter['id']);

      if (mounted) {
        showAppSnackBar(
          context,
          nextPublished ? 'Chapter published' : 'Chapter moved to draft',
          isSuccess: nextPublished,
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

  Future<void> _deleteChapter(Map<String, dynamic> chapter) async {
    final confirm = await showConfirmDialog(
      context,
      title: 'Delete chapter?',
      message:
          'Delete "${chapter['title'] ?? 'this chapter'}"? Its topics and resource records will also be deleted.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirm || !mounted) return;

    try {
      await _supabase
          .from('learning_chapters')
          .delete()
          .eq('id', chapter['id']);
      if (mounted) showAppSnackBar(context, 'Chapter deleted');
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

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PROGRAMME STRUCTURE'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load syllabus.\n$_error',
                    onRetry: _loadData,
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        Text(
                          'Build your syllabus',
                          style: AppFonts.heading(
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Manage programmes, subjects and chapters.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 118,
                          child: Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Programmes',
                                  value: _classes.length.toString(),
                                  icon: Icons.school_outlined,
                                  accent: AppColors.violet,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Subjects',
                                  value: _subjects.length.toString(),
                                  icon: Icons.menu_book_outlined,
                                  accent: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Chapters',
                                  value: _chapters.length.toString(),
                                  icon: Icons.library_books_outlined,
                                  accent: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        _sectionHeader(
                          label: '1. PROGRAMME',
                          onAdd: () => _showClassDialog(),
                          addLabel: 'Add',
                          onEdit: _selectedClass == null
                              ? null
                              : () => _showClassDialog(item: _selectedClass),
                          onDelete: _selectedClass == null
                              ? null
                              : _deleteSelectedClass,
                        ),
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
                          onChanged: (value) => setState(() {
                            _selectedClassId = value;
                            _selectedSubjectId = null;
                          }),
                        ),
                        const SizedBox(height: 20),
                        _sectionHeader(
                          label: '2. SUBJECT',
                          onAdd: () => _showSubjectDialog(),
                          addLabel: 'Add',
                          onEdit: _selectedSubject == null
                              ? null
                              : () =>
                                  _showSubjectDialog(item: _selectedSubject),
                          onDelete: _selectedSubject == null
                              ? null
                              : _deleteSelectedSubject,
                        ),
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
                              : (value) =>
                                  setState(() => _selectedSubjectId = value),
                        ),
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            Expanded(
                              child: SectionLabel(
                                '3. CHAPTERS (${_filteredChapters.length})',
                                padding: EdgeInsets.zero,
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _selectedSubjectId == null
                                  ? null
                                  : () => _showChapterDialog(),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add chapter'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_selectedSubjectId == null)
                          const EmptyStateCard(
                            icon: Icons.account_tree_outlined,
                            title: 'Select a subject',
                            subtitle:
                                'Choose a programme and subject above to view or create chapters.',
                          )
                        else if (_filteredChapters.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.library_books_outlined,
                            title: 'No chapters yet',
                            subtitle:
                                'Add the first chapter for this subject to start building lessons.',
                          )
                        else
                          ..._filteredChapters.map(_chapterCard),
                        const SizedBox(height: 26),
                        const AppFooter(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _sectionHeader({
    required String label,
    required VoidCallback onAdd,
    required String addLabel,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: SectionLabel(label, padding: EdgeInsets.zero),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: 'Edit',
              visualDensity: VisualDensity.compact,
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.violet,
              ),
            ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline,
                size: 18,
                color: AppColors.danger,
              ),
            ),
          TextButton.icon(
            onPressed: onAdd,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.add, size: 17),
            label: Text(addLabel),
          ),
        ],
      ),
    );
  }

  Widget _chapterCard(Map<String, dynamic> chapter) {
    final published = chapter['is_published'] == true;
    final number = chapter['chapter_number']?.toString() ?? '•';
    final description = (chapter['description'] ?? '').toString().trim();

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
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                    color: AppColors.violet.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      number,
                      style: AppFonts.heading(
                        size: 15,
                        color: AppColors.violet,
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
                        chapter['title']?.toString() ?? 'Untitled chapter',
                        style: AppFonts.heading(size: 15.5),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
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
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _showChapterDialog(chapter: chapter),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: published ? 'Unpublish' : 'Publish',
                  onPressed: () => _togglePublish(chapter),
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
                  onPressed: () => _deleteChapter(chapter),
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
