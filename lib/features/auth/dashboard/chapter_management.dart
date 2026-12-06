import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';

class ChapterManagementScreen extends StatefulWidget {
  const ChapterManagementScreen({super.key});

  @override
  State<ChapterManagementScreen> createState() =>
      _ChapterManagementScreenState();
}

class _ChapterManagementScreenState
    extends State<ChapterManagementScreen> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  List<Map<String, dynamic>> classes = [];
  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> chapters = [];

  String? selectedClassId;
  String? selectedSubjectId;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => loading = true);

    try {
      final classData =
          await supabase.from('learning_classes').select().order('name');

      final subjectData = await supabase
          .from('learning_subjects')
          .select()
          .order('name');

      final chapterData = await supabase
          .from('learning_chapters')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        classes = List<Map<String, dynamic>>.from(classData);
        subjects = List<Map<String, dynamic>>.from(subjectData);
        chapters = List<Map<String, dynamic>>.from(chapterData);

        if (!classes.any((e) => e['id'].toString() == selectedClassId)) {
          selectedClassId = null;
          selectedSubjectId = null;
        }
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Could not load data: $e');
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<String?> askText(String title, String hint) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (result == null || result.trim().isEmpty) return null;
    return result.trim();
  }

  Future<void> addClass() async {
    final name = await askText('Add Class', 'Example: Class 10');
    if (name == null) return;

    try {
      await supabase.from('learning_classes').insert({
        'name': name,
        'is_active': true,
      });
      message('Class added successfully');
      await loadData();
    } catch (e) {
      message('Could not add class: $e');
    }
  }

  Future<void> addSubject() async {
    if (selectedClassId == null) {
      message('Please select a class first');
      return;
    }

    final name = await askText('Add Subject', 'Example: Mathematics');
    if (name == null) return;

    try {
      await supabase.from('learning_subjects').insert({
        'class_id': selectedClassId,
        'name': name,
        'is_active': true,
      });
      message('Subject added successfully');
      await loadData();
    } catch (e) {
      message('Could not add subject: $e');
    }
  }

  Future<void> addChapter() async {
    if (selectedSubjectId == null) {
      message('Please select a subject first');
      return;
    }

    final title = await askText('Add Chapter', 'Enter chapter title');
    if (title == null) return;

    final description = await askText(
      'Chapter Description',
      'Optional description',
    );

    try {
      final existing = chapters
          .where((e) => e['subject_id'].toString() == selectedSubjectId)
          .length;

      await supabase.from('learning_chapters').insert({
        'subject_id': selectedSubjectId,
        'title': title,
        'description': description ?? '',
        'chapter_number': existing + 1,
        'is_published': false,
      });

      message('Chapter created successfully');
      await loadData();
    } catch (e) {
      message('Could not create chapter: $e');
    }
  }

  Future<void> togglePublish(Map<String, dynamic> chapter) async {
    try {
      await supabase.from('learning_chapters').update({
        'is_published': !(chapter['is_published'] as bool? ?? false),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', chapter['id']);

      message('Chapter status updated');
      await loadData();
    } catch (e) {
      message('Update failed: $e');
    }
  }

  Future<void> deleteChapter(Map<String, dynamic> chapter) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Delete chapter?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This will also delete its topics and resource records.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase
          .from('learning_chapters')
          .delete()
          .eq('id', chapter['id']);

      message('Chapter deleted');
      await loadData();
    } catch (e) {
      message('Delete failed: $e');
    }
  }

  List<Map<String, dynamic>> get filteredSubjects {
    if (selectedClassId == null) return [];
    return subjects
        .where((e) => e['class_id'].toString() == selectedClassId)
        .toList();
  }

  List<Map<String, dynamic>> get filteredChapters {
    if (selectedSubjectId == null) return [];
    return chapters
        .where((e) => e['subject_id'].toString() == selectedSubjectId)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'LEARNING STUDIO',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : RefreshIndicator(
                color: AppColors.cyan,
                onRefresh: loadData,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    const Text(
                      'Build your syllabus',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Manage classes, subjects and chapters.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: statCard(
                            'Classes',
                            classes.length.toString(),
                            Icons.school_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: statCard(
                            'Subjects',
                            subjects.length.toString(),
                            Icons.menu_book_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: statCard(
                            'Chapters',
                            chapters.length.toString(),
                            Icons.library_books_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    sectionTitle('1. SELECT CLASS'),
                    dropdownBox(
                      value: selectedClassId,
                      hint: 'Choose a class',
                      items: classes.map((e) {
                        return DropdownMenuItem<String>(
                          value: e['id'].toString(),
                          child: Text(e['name'].toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedClassId = value;
                          selectedSubjectId = null;
                        });
                      },
                    ),
                    actionButton('Add New Class', Icons.add, addClass),
                    const SizedBox(height: 25),
                    sectionTitle('2. SELECT SUBJECT'),
                    dropdownBox(
                      value: selectedSubjectId,
                      hint: selectedClassId == null
                          ? 'Select a class first'
                          : 'Choose a subject',
                      items: filteredSubjects.map((e) {
                        return DropdownMenuItem<String>(
                          value: e['id'].toString(),
                          child: Text(e['name'].toString()),
                        );
                      }).toList(),
                      onChanged: selectedClassId == null
                          ? null
                          : (value) {
                              setState(() => selectedSubjectId = value);
                            },
                    ),
                    actionButton('Add New Subject', Icons.add, addSubject),
                    const SizedBox(height: 25),
                    sectionTitle('3. CHAPTER MANAGEMENT'),
                    actionButton(
                      'Create New Chapter',
                      Icons.post_add,
                      addChapter,
                    ),
                    const SizedBox(height: 12),
                    if (selectedSubjectId == null)
                      emptyMessage('Select a subject to view its chapters.')
                    else if (filteredChapters.isEmpty)
                      emptyMessage('No chapters added yet.')
                    else
                      ...filteredChapters.map(chapterCard),
                    const SizedBox(height: 30),
                    const Center(
                      child: Text(
                        'SHIKHAR • LEARN • GROW • ACHIEVE',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget statCard(String title, String value, IconData icon) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.cyan, size: 22),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.cyan,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget dropdownBox({
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          dropdownColor: AppColors.surfaceLight,
          style: const TextStyle(color: Colors.white),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget actionButton(String title, IconData icon, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, color: AppColors.cyan),
          label: Text(title, style: const TextStyle(color: Colors.white)),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
              color: AppColors.cyan.withValues(alpha: 0.6),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget emptyMessage(String text) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }

  Widget chapterCard(Map<String, dynamic> chapter) {
    final published = chapter['is_published'] == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    chapter['title']?.toString() ?? 'Untitled',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => deleteChapter(chapter),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            if ((chapter['description'] ?? '').toString().isNotEmpty)
              Text(
                chapter['description'].toString(),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  published ? Icons.public : Icons.lock_outline,
                  color: published ? AppColors.success : Colors.orangeAccent,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Text(
                  published ? 'Published' : 'Draft',
                  style: TextStyle(
                    color:
                        published ? AppColors.success : Colors.orangeAccent,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => togglePublish(chapter),
                  child: Text(
                    published ? 'Unpublish' : 'Publish',
                    style: const TextStyle(color: AppColors.cyan),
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
