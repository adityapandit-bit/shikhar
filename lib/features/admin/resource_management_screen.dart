import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() =>
      _ResourceManagementScreenState();
}

class _ResourceManagementScreenState extends State<ResourceManagementScreen> {
  static const Map<String, String> _resourceTypes = {
    'pdf': 'PDF',
    'notes': 'Notes',
    'worksheet': 'Worksheet',
    'book': 'Book',
    'other': 'Other',
  };

  SupabaseClient get _supabase => Supabase.instance.client;

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _loading = true;
  bool _uploading = false;
  String? _openingId;
  String? _error;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _chapters = [];
  List<Map<String, dynamic>> _resources = [];

  String? _selectedClassId;
  String? _selectedSubjectId;
  String? _selectedChapterId;
  String _resourceType = 'pdf';

  PlatformFile? _selectedFile;

  @override
  void initState() {
    super.initState();
    _loadStructure();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
        if (validChapterId == null) _resources = [];
        _loading = false;
      });

      if (validChapterId != null) await _loadResources();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadResources() async {
    final chapterId = _selectedChapterId;
    if (chapterId == null) return;

    try {
      final data = await _supabase
          .from('learning_resources')
          .select()
          .eq('chapter_id', chapterId)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() => _resources = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not load resources: ${AppFormatters.friendlyError(e)}',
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

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null) {
        if (mounted) {
          showAppSnackBar(
            context,
            'Could not read the selected PDF. Try a smaller file stored locally.',
            isError: true,
          );
        }
        return;
      }

      setState(() => _selectedFile = file);
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not pick file: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  Future<void> _upload() async {
    if (_selectedChapterId == null) {
      showAppSnackBar(context, 'Select a chapter first.');
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      showAppSnackBar(context, 'Enter a resource title.');
      return;
    }

    final file = _selectedFile;
    if (file == null || file.bytes == null) {
      showAppSnackBar(context, 'Pick a PDF file first.');
      return;
    }

    setState(() => _uploading = true);

    final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final filePath =
        '$_selectedChapterId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    var uploadedToStorage = false;

    try {
      await _supabase.storage.from('learning-resources').uploadBinary(
            filePath,
            file.bytes!,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: false,
            ),
          );
      uploadedToStorage = true;

      await _supabase.from('learning_resources').insert({
        'chapter_id': _selectedChapterId,
        'title': title,
        'description': _descriptionController.text.trim(),
        'resource_type': _resourceType,
        'file_path': filePath,
        'is_published': false,
      });

      if (!mounted) return;

      _titleController.clear();
      _descriptionController.clear();
      setState(() => _selectedFile = null);

      await _loadResources();
      if (mounted) {
        showAppSnackBar(context, 'PDF uploaded as draft', isSuccess: true);
      }
    } catch (e) {
      if (uploadedToStorage) {
        // Avoid leaving an orphaned file in storage if DB insert fails.
        try {
          await _supabase.storage.from('learning-resources').remove([filePath]);
        } catch (_) {}
      }
      if (mounted) {
        showAppSnackBar(
          context,
          'Upload failed: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _openPdf(Map<String, dynamic> resource) async {
    final id = resource['id'].toString();
    if (_openingId != null) return;

    final path = resource['file_path']?.toString();
    if (path == null || path.isEmpty) {
      showAppSnackBar(context, 'Resource file path is missing.', isError: true);
      return;
    }

    setState(() => _openingId = id);
    try {
      final url = await _supabase.storage
          .from('learning-resources')
          .createSignedUrl(path, 3600);
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        showAppSnackBar(context, 'Could not open this PDF.', isError: true);
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not open PDF: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  Future<void> _editMetadata(Map<String, dynamic> resource) async {
    final formKey = GlobalKey<FormState>();
    final titleC =
        TextEditingController(text: resource['title']?.toString() ?? '');
    final descC =
        TextEditingController(text: resource['description']?.toString() ?? '');
    final rawType = (resource['resource_type'] ?? 'pdf').toString();
    var selectedType = _resourceTypes.containsKey(rawType) ? rawType : 'pdf';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Edit resource'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleC,
                    decoration:
                        const InputDecoration(labelText: 'Resource title'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Title is required'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: descC,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppDropdown(
                    value: selectedType,
                    hint: 'Type',
                    items: _resourceTypes.entries.toList(),
                    onChanged: (v) {
                      if (v != null) setDialog(() => selectedType = v);
                    },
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
      ),
    );

    final title = titleC.text.trim();
    final desc = descC.text.trim();
    titleC.dispose();
    descC.dispose();
    if (ok != true || title.isEmpty) return;

    try {
      await _supabase.from('learning_resources').update({
        'title': title,
        'description': desc,
        'resource_type': selectedType,
      }).eq('id', resource['id']);
      await _loadResources();
      if (mounted) {
        showAppSnackBar(context, 'Resource updated', isSuccess: true);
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

  Future<void> _togglePublish(Map<String, dynamic> resource) async {
    final next = resource['is_published'] != true;
    try {
      await _supabase
          .from('learning_resources')
          .update({'is_published': next})
          .eq('id', resource['id']);
      await _loadResources();
      if (mounted) {
        showAppSnackBar(
          context,
          next ? 'Resource published' : 'Resource moved to draft',
          isSuccess: next,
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

  Future<void> _delete(Map<String, dynamic> resource) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete resource?',
      message:
          'Permanently delete "${resource['title'] ?? 'this PDF'}" and its stored file?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      final path = resource['file_path']?.toString();
      if (path != null && path.isNotEmpty) {
        try {
          await _supabase.storage.from('learning-resources').remove([path]);
        } catch (_) {
          // Proceed with deleting the DB row if the storage object was already removed.
        }
      }

      await _supabase
          .from('learning_resources')
          .delete()
          .eq('id', resource['id']);

      await _loadResources();
      if (mounted) showAppSnackBar(context, 'Resource deleted');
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
        title: const Text('PDF RESOURCES'),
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
                    message: 'Could not load resources.\n$_error',
                    onRetry: _loadStructure,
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
                            _resources = [];
                          }),
                        ),
                        const SizedBox(height: 14),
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
                                    _resources = [];
                                  }),
                        ),
                        const SizedBox(height: 14),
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
                                    _resources = [];
                                  });
                                  _loadResources();
                                },
                        ),
                        const SizedBox(height: 26),
                        if (_selectedChapterId == null)
                          const EmptyStateCard(
                            icon: Icons.picture_as_pdf_outlined,
                            title: 'Select a chapter',
                            subtitle:
                                'Choose a chapter above to upload or manage PDFs.',
                          )
                        else ...[
                          const SectionLabel('NEW UPLOAD'),
                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _titleController,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Resource title',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _descriptionController,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Description (optional)',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                AppDropdown(
                                  value: _resourceType,
                                  hint: 'Resource type',
                                  items: _resourceTypes.entries.toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _resourceType = v);
                                    }
                                  },
                                ),
                                const SizedBox(height: 14),
                                if (_selectedFile == null)
                                  OutlinedButton.icon(
                                    onPressed: _uploading ? null : _pickPdf,
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      color: AppColors.danger,
                                    ),
                                    label: const Text('Choose PDF from device'),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.picture_as_pdf,
                                          color: AppColors.danger,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _selectedFile!.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              Text(
                                                AppFormatters.formatFileSize(
                                                  _selectedFile!.size,
                                                ),
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Remove file',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: _uploading
                                              ? null
                                              : () => setState(
                                                    () => _selectedFile = null,
                                                  ),
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                GradientButton(
                                  label: 'UPLOAD PDF',
                                  icon: Icons.cloud_upload_outlined,
                                  isLoading: _uploading,
                                  onPressed: _uploading ? null : _upload,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),
                          SectionLabel(
                            'UPLOADED RESOURCES (${_resources.length})',
                          ),
                          if (_resources.isEmpty)
                            const EmptyStateCard(
                              icon: Icons.folder_open_outlined,
                              title: 'No PDFs yet',
                              subtitle:
                                  'Upload notes, worksheets, or reference books for this chapter.',
                            )
                          else
                            ..._resources.map(_resourceCard),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _resourceCard(Map<String, dynamic> resource) {
    final id = resource['id'].toString();
    final published = resource['is_published'] == true;
    final filePath = (resource['file_path'] ?? '').toString().toLowerCase();
    final isImage = filePath.endsWith('.png') ||
        filePath.endsWith('.jpg') ||
        filePath.endsWith('.jpeg') ||
        filePath.endsWith('.webp');
    final type = isImage
        ? 'BOARD IMAGE'
        : (resource['resource_type'] ?? 'pdf').toString().toUpperCase();
    final desc = (resource['description'] ?? '').toString().trim();
    final isOpening = _openingId == id;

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
                    color: (isImage ? AppColors.violet : AppColors.danger)
                        .withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isImage
                        ? Icons.draw_outlined
                        : Icons.picture_as_pdf_outlined,
                    color: isImage ? AppColors.violet : AppColors.danger,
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
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Preview PDF',
                  onPressed: isOpening ? null : () => _openPdf(resource),
                  icon: isOpening
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.open_in_new_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                ),
              ],
            ),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                desc,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                StatusBadge(
                  label: published ? 'Published' : 'Draft',
                  color: published ? AppColors.success : AppColors.warning,
                  icon: published ? Icons.public : Icons.lock_outline,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit details',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _editMetadata(resource),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.violet,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: published ? 'Unpublish' : 'Publish',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _togglePublish(resource),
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
                  onPressed: () => _delete(resource),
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
