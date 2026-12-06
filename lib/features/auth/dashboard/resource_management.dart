
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() =>
      _ResourceManagementScreenState();
}

class _ResourceManagementScreenState
    extends State<ResourceManagementScreen> {
  final supabase = Supabase.instance.client;

  static const Color background = Color(0xFF090D0B);
  static const Color surface = Color(0xFF151C18);
  static const Color green = Color(0xFF35E879);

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
      final safeName = file.name.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );

      final filePath =
          '$selectedChapterId/${DateTime.now().microsecondsSinceEpoch}_$safeName';

      await supabase.storage
          .from('learning-resources')
          .uploadBinary(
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

      showMessage(
        newStatus ? 'Resource published!' : 'Resource unpublished!',
      );
    } catch (e) {
      showMessage('Update failed: $e');
    }
  }

  Future<void> deleteResource(Map<String, dynamic> resource) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surface,
        title: const Text(
          'Delete Resource?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Ye PDF permanently delete ho jayegi.',
          style: TextStyle(color: Colors.white70),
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
              style: TextStyle(color: Colors.redAccent),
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
      SnackBar(
        content: Text(message),
        backgroundColor: surface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text(
          'Resource Management',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: green),
            )
          : RefreshIndicator(
              color: green,
              onRefresh: loadChapters,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'UPLOAD STUDY MATERIAL',
                    style: TextStyle(
                      color: green,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (chapters.isEmpty)
                    const Text(
                      'Pehle Chapter Management mein chapter banao.',
                      style: TextStyle(color: Colors.white70),
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      value: selectedChapterId,
                      dropdownColor: surface,
                      style: const TextStyle(color: Colors.white),
                      decoration: inputDecoration('Select Chapter'),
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
                      decoration: inputDecoration('Resource Title'),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: descriptionController,
                      style: const TextStyle(color: Colors.white),
                      maxLines: 3,
                      decoration: inputDecoration('Description'),
                    ),

                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      value: resourceType,
                      dropdownColor: surface,
                      style: const TextStyle(color: Colors.white),
                      decoration: inputDecoration('Resource Type'),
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

                    OutlinedButton.icon(
                      onPressed: pickPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(
                        selectedFile == null
                            ? 'Choose PDF from Tablet'
                            : selectedFile!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: green,
                        side: const BorderSide(color: green),
                        padding: const EdgeInsets.all(16),
                      ),
                    ),

                    const SizedBox(height: 18),

                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: uploading ? null : uploadResource,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.black,
                        ),
                        child: uploading
                            ? const CircularProgressIndicator(
                                color: Colors.black,
                              )
                            : const Text(
                                'UPLOAD RESOURCE',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 35),

                  const Text(
                    'UPLOADED RESOURCES',
                    style: TextStyle(
                      color: green,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (resources.isEmpty)
                    const Text(
                      'Abhi koi resource upload nahi hua.',
                      style: TextStyle(color: Colors.white54),
                    ),

                  ...resources.map((resource) {
                    final published =
                        resource['is_published'] == true;

                    return Card(
                      color: surface,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.picture_as_pdf,
                                  color: green,
                                  size: 28,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    resource['title'] ?? 'Untitled',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            Text(
                              resource['description'] ?? '',
                              style: const TextStyle(
                                color: Colors.white60,
                              ),
                            ),

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Text(
                                  published ? 'Published' : 'Draft',
                                  style: TextStyle(
                                    color: published
                                        ? green
                                        : Colors.orangeAccent,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: published
                                      ? 'Unpublish'
                                      : 'Publish',
                                  onPressed: () =>
                                      togglePublish(resource),
                                  icon: Icon(
                                    published
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                    color: green,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () =>
                                      deleteResource(resource),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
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
    );
  }

  InputDecoration inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60),
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}
