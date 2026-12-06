import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/theme/app_theme.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() =>
      _ResourceManagementScreenState();
}

class _ResourceManagementScreenState
    extends State<ResourceManagementScreen> {
  final supabase = Supabase.instance.client;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  List<Map<String, dynamic>> chapters = [];
  List<Map<String, dynamic>> resources = [];

  String? selectedChapterId;
  String resourceType = 'pdf';

  PlatformFile? selectedFile;

  bool loading = true;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    loadChapters();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> loadChapters() async {
    try {
      final data = await supabase
          .from('learning_chapters')
          .select('id, title')
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        chapters = List<Map<String, dynamic>>.from(data);
        loading = false;
      });

      if (chapters.isNotEmpty) {
        selectedChapterId = chapters.first['id'].toString();
        await loadResources();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('Chapters load nahi hue: $e');
    }
  }

  Future<void> loadResources() async {
    if (selectedChapterId == null) return;

    try {
      final data = await supabase
          .from('learning_resources')
          .select()
          .eq('chapter_id', selectedChapterId!)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        resources = List<Map<String, dynamic>>.from(data);
      });
    } catch (e) {
      showMessage('Resources load nahi hue: $e');
    }
  }

  Future<void> pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      setState(() {
        selectedFile = result.files.first;
      });
    } catch (e) {
      showMessage('File select nahi hui: $e');
    }
  }

  Future<void> uploadResource() async {
    if (selectedChapterId == null) {
      showMessage('Pehle chapter select karo');
      return;
    }

    if (titleController.text.trim().isEmpty) {
      showMessage('Resource ka title likho');
      return;
    }

    if (selectedFile == null || selectedFile!.bytes == null) {
      showMessage('Pehle PDF select karo');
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
        'title': titleController.text.trim(),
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

      await loadResources();

      showMessage('PDF successfully upload ho gayi!');
    } catch (e) {
      showMessage('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() => uploading = false);
      }
    }
  }

  Future<void> togglePublish(Map<String, dynamic> resource) async {
    try {
      final newStatus = !(resource['is_published'] == true);

      await supabase
          .from('learning_resources')
          .update({'is_published': newStatus})
          .eq('id', resource['id']);

      await loadResources();

      showMessage(newStatus ? 'Resource published!' : 'Resource unpublished!');
    } catch (e) {
      showMessage('Update failed: $e');
    }
  }

  Future<void> deleteResource(Map<String, dynamic> resource) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Delete Resource?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Ye PDF permanently delete ho jayegi.',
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
      await supabase.storage
          .from('learning-resources')
          .remove([resource['file_path']]);

      await supabase
          .from('learning_resources')
          .delete()
          .eq('id', resource['id']);

      await loadResources();

      showMessage('Resource deleted!');
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resource Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : RefreshIndicator(
                color: AppColors.cyan,
                onRefresh: loadChapters,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    const Text(
                      'UPLOAD STUDY MATERIAL',
                      style: TextStyle(
                        color: AppColors.cyan,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (chapters.isEmpty)
                      const Text(
                        'Pehle Chapter Management mein chapter banao.',
                        style: TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      GlassCard(
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              value: selectedChapterId,
                              dropdownColor: AppColors.surfaceLight,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Select Chapter',
                              ),
                              items: chapters.map((chapter) {
                                return DropdownMenuItem<String>(
                                  value: chapter['id'].toString(),
                                  child: Text(chapter['title'].toString()),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedChapterId = value;
                                });
                                loadResources();
                              },
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: titleController,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Resource Title',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: descriptionController,
                              style: const TextStyle(color: Colors.white),
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Description',
                              ),
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              value: resourceType,
                              dropdownColor: AppColors.surfaceLight,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Resource Type',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'pdf',
                                  child: Text('PDF'),
                                ),
                                DropdownMenuItem(
                                  value: 'notes',
                                  child: Text('Notes'),
                                ),
                                DropdownMenuItem(
                                  value: 'worksheet',
                                  child: Text('Worksheet'),
                                ),
                                DropdownMenuItem(
                                  value: 'book',
                                  child: Text('Book'),
                                ),
                                DropdownMenuItem(
                                  value: 'other',
                                  child: Text('Other'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => resourceType = value);
                                }
                              },
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: pickPdf,
                                icon: const Icon(Icons.picture_as_pdf),
                                label: Text(
                                  selectedFile == null
                                      ? 'Choose PDF from Device'
                                      : selectedFile!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.cyan,
                                  side: BorderSide(
                                    color: AppColors.cyan
                                        .withValues(alpha: 0.6),
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            GradientButton(
                              label: 'UPLOAD RESOURCE',
                              isLoading: uploading,
                              onPressed: uploading ? null : uploadResource,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 32),
                    const Text(
                      'UPLOADED RESOURCES',
                      style: TextStyle(
                        color: AppColors.cyan,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (resources.isEmpty)
                      const Text(
                        'Abhi koi resource upload nahi hua.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ...resources.map((resource) {
                      final published = resource['is_published'] == true;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    height: 44,
                                    width: 44,
                                    decoration: BoxDecoration(
                                      gradient: AppGradients.primary,
                                      borderRadius:
                                          BorderRadius.circular(13),
                                    ),
                                    child: const Icon(
                                      Icons.picture_as_pdf,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      resource['title'] ?? 'Untitled',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                resource['description'] ?? '',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    published ? 'Published' : 'Draft',
                                    style: TextStyle(
                                      color: published
                                          ? AppColors.success
                                          : Colors.orangeAccent,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: published
                                        ? 'Unpublish'
                                        : 'Publish',
                                    onPressed: () => togglePublish(resource),
                                    icon: Icon(
                                      published
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: AppColors.cyan,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    onPressed: () => deleteResource(resource),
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
                    }),
                  ],
                ),
              ),
      ),
    );
  }
}
