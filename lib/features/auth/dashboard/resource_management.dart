import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() =>
      _ResourceManagementScreenState();
}

class _ResourceManagementScreenState extends State<ResourceManagementScreen> {
  final supabase = Supabase.instance.client;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  bool loading = true;
  bool uploading = false;
  String? error;

  List<Map<String, dynamic>> classes = [];
  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> chapters = [];
  List<Map<String, dynamic>> resources = [];

  String? selectedClassId;
  String? selectedSubjectId;
  String? selectedChapterId;
  String resourceType = 'pdf';

  PlatformFile? selectedFile;

  @override
  void initState() {
    super.initState();
    _loadStructure();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadStructure() async {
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

      if (selectedChapterId != null) await _loadResources();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> _loadResources() async {
    if (selectedChapterId == null) return;

    try {
      final data = await supabase
          .from('learning_resources')
          .select()
          .eq('chapter_id', selectedChapterId!)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() => resources = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _message('Could not load resources: $e');
    }
  }

  List<Map<String, dynamic>> get filteredSubjects => selectedClassId == null
      ? []
      : subjects
          .where((e) => e['class_id'].toString() == selectedClassId)
          .toList();

  List<Map<String, dynamic>> get filteredChapters =>
      selectedSubjectId == null
          ? []
          : chapters
              .where((e) => e['subject_id'].toString() == selectedSubjectId)
              .toList();

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      setState(() => selectedFile = result.files.first);
    } catch (e) {
      _message('Could not pick file: $e');
    }
  }

  Future<void> _upload() async {
    if (selectedChapterId == null) {
      _message('Select a chapter first');
      return;
    }

    final title = titleController.text.trim();
    if (title.isEmpty) {
      _message('Enter a resource title');
      return;
    }

    if (selectedFile == null || selectedFile!.bytes == null) {
      _message('Pick a PDF file');
      return;
    }

    setState(() => uploading = true);

    try {
      final file = selectedFile!;
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final filePath =
          '$selectedChapterId/${DateTime.now().microsecondsSinceEpoch}_$safeName';

      await supabase.storage.from('learning-resources').uploadBinary(
            filePath,
            file.bytes!,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: false,
            ),
          );

      await supabase.from('learning_resources').insert({
        'chapter_id': selectedChapterId,
        'title': title,
        'description': descriptionController.text.trim(),
        'resource_type': resourceType,
        'file_path': filePath,
        'is_published': false,
      });

      if (!mounted) return;

      titleController.clear();
      descriptionController.clear();
      setState(() {
        selectedFile = null;
      });

      await _loadResources();
      _message('PDF uploaded as draft');
    } catch (e) {
      _message('Upload failed: $e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> _togglePublish(Map<String, dynamic> resource) async {
    try {
      final next = !(resource['is_published'] == true);
      await supabase
          .from('learning_resources')
          .update({'is_published': next}).eq('id', resource['id']);
      await _loadResources();
    } catch (e) {
      _message('Update failed: $e');
    }
  }

  Future<void> _delete(Map<String, dynamic> resource) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete resource?'),
        content: const Text('The PDF file will be permanently deleted.'),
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
      final path = resource['file_path']?.toString();

      if (path != null && path.isNotEmpty) {
        await supabase.storage.from('learning-resources').remove([path]);
      }

      await supabase
          .from('learning_resources')
          .delete()
          .eq('id', resource['id']);

      await _loadResources();
      _message('Resource deleted');
    } catch (e) {
      _message('Delete failed: $e');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF RESOURCES'),
        actions: [
          IconButton(
            onPressed: _loadStructure,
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
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadStructure,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        Text(
                          'Upload learning PDFs',
                          style: AppFonts.heading(
                            size: 26,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pick a chapter and upload notes, worksheets or books.',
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
                            resources = [];
                          }),
                        ),
                        const SizedBox(height: 14),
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
                                    resources = [];
                                  }),
                        ),
                        const SizedBox(height: 14),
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
                                    resources = [];
                                  });
                                  _loadResources();
                                },
                        ),
                        const SizedBox(height: 26),
                        if (selectedChapterId == null)
                          const GlassCard(
                            padding: EdgeInsets.all(22),
                            child: Text(
                              'Select a chapter to upload or manage PDFs.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        else ...[
                          const SectionLabel('NEW UPLOAD'),
                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: titleController,
                                  decoration: const InputDecoration(
                                    labelText: 'Resource title',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: descriptionController,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Description (optional)',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _typeDropdown(),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: _pickPdf,
                                  icon: const Icon(
                                    Icons.picture_as_pdf,
                                    color: AppColors.danger,
                                  ),
                                  label: Text(
                                    selectedFile == null
                                        ? 'Choose PDF from device'
                                        : selectedFile!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                GradientButton(
                                  label: 'UPLOAD PDF',
                                  icon: Icons.cloud_upload_outlined,
                                  isLoading: uploading,
                                  onPressed: uploading ? null : _upload,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),
                          SectionLabel(
                              'UPLOADED RESOURCES (${resources.length})'),
                          if (resources.isEmpty)
                            const GlassCard(
                              padding: EdgeInsets.all(22),
                              child: Text(
                                'No PDFs uploaded for this chapter yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          else
                            ...resources.map(_resourceCard),
                        ],
                      ],
                    ),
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
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
          ),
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

  Widget _typeDropdown() {
    const types = <String, String>{
      'pdf': 'PDF',
      'notes': 'Notes',
      'worksheet': 'Worksheet',
      'book': 'Book',
      'other': 'Other',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: resourceType,
          isExpanded: true,
          dropdownColor: Colors.white,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
          ),
          items: types.entries
              .map((e) => DropdownMenuItem<String>(
                    value: e.key,
                    child: Text(e.value),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => resourceType = v);
          },
        ),
      ),
    );
  }

  Widget _resourceCard(Map<String, dynamic> resource) {
    final published = resource['is_published'] == true;
    final color = published ? AppColors.success : AppColors.warning;
    final type = (resource['resource_type'] ?? 'pdf')
        .toString()
        .toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resource['title']?.toString() ?? 'Untitled',
                        style: AppFonts.heading(size: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        type,
                        style: const TextStyle(
                          color: AppColors.violet,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if ((resource['description'] ?? '')
                .toString()
                .trim()
                .isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                resource['description'].toString(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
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
                  tooltip: published ? 'Unpublish' : 'Publish',
                  onPressed: () => _togglePublish(resource),
                  icon: Icon(
                    published ? Icons.visibility : Icons.visibility_off,
                    color: AppColors.violet,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => _delete(resource),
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
