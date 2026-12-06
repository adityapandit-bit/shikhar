
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TopicManagementScreen extends StatefulWidget {
  const TopicManagementScreen({super.key});

  @override
  State<TopicManagementScreen> createState() =>
      _TopicManagementScreenState();
}

class _TopicManagementScreenState
    extends State<TopicManagementScreen> {
  final supabase = Supabase.instance.client;

  static const bg = Color(0xFF090D0B);
  static const surface = Color(0xFF151C18);
  static const green = Color(0xFF35E879);

  bool loading = true;
  bool saving = false;

  List<Map<String, dynamic>> chapters = [];
  List<Map<String, dynamic>> topics = [];

  String? selectedChapterId;

  @override
  void initState() {
    super.initState();
    loadChapters();
  }

  Future<void> loadChapters() async {
    setState(() => loading = true);

    try {
      final data = await supabase
          .from('learning_chapters')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        chapters = List<Map<String, dynamic>>.from(data);
        if (!chapters.any((e) => e['id'].toString() == selectedChapterId)) {
          selectedChapterId = null;
          topics = [];
        }
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Could not load chapters: $e');
    }
  }

  Future<void> loadTopics() async {
    if (selectedChapterId == null) return;

    setState(() => loading = true);

    try {
      final data = await supabase
          .from('learning_topics')
          .select()
          .eq('chapter_id', selectedChapterId!)
          .order('topic_order');

      if (!mounted) return;

      setState(() {
        topics = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Could not load topics: $e');
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> showTopicDialog({Map<String, dynamic>? topic}) async {
    final titleController = TextEditingController(
      text: topic?['title']?.toString() ?? '',
    );

    final contentController = TextEditingController(
      text: topic?['content']?.toString() ?? '',
    );

    final isEditing = topic != null;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text(
          isEditing ? 'Edit Topic' : 'Create Topic',
          style: const TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Topic Title',
                  labelStyle: TextStyle(color: green),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: contentController,
                maxLines: 7,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Topic Content',
                  alignLabelWithHint: true,
                  labelStyle: TextStyle(color: green),
                  hintText: 'Write topic notes or explanation...',
                  hintStyle: TextStyle(color: Colors.white38),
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
            onPressed: () {
              Navigator.pop(
                dialogContext,
                titleController.text.trim().isNotEmpty,
              );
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

    if (result != true || title.isEmpty) return;

    await saveTopic(
      title: title,
      content: content,
      topic: topic,
    );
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
        await supabase.from('learning_topics').insert({
          'chapter_id': selectedChapterId,
          'title': title,
          'content': content,
          'topic_order': topics.length + 1,
          'is_published': false,
        });

        message('Topic created successfully');
      } else {
        await supabase
            .from('learning_topics')
            .update({
              'title': title,
              'content': content,
            })
            .eq('id', topic['id']);

        message('Topic updated successfully');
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
          .update({
            'is_published': !(topic['is_published'] == true),
          })
          .eq('id', topic['id']);

      message('Topic status updated');
      await loadTopics();
    } catch (e) {
      message('Update failed: $e');
    }
  }

  Future<void> deleteTopic(Map<String, dynamic> topic) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: const Text(
          'Delete Topic?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this topic?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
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
      await supabase
          .from('learning_topics')
          .delete()
          .eq('id', topic['id']);

      message('Topic deleted');
      await loadTopics();
    } catch (e) {
      message('Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        title: const Text(
          'TOPIC MANAGEMENT',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadChapters,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: green),
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Build your lessons',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Add detailed topics inside each chapter.',
                  style: TextStyle(color: Colors.white60),
                ),
                const SizedBox(height: 25),

                const Text(
                  'SELECT CHAPTER',
                  style: TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: const Color(0xFF29372F),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedChapterId,
                      isExpanded: true,
                      hint: const Text(
                        'Choose a chapter',
                        style: TextStyle(color: Colors.white54),
                      ),
                      dropdownColor: surface,
                      style: const TextStyle(color: Colors.white),
                      items: chapters.map((chapter) {
                        return DropdownMenuItem<String>(
                          value: chapter['id'].toString(),
                          child: Text(
                            chapter['title'].toString(),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedChapterId = value;
                          topics = [];
                        });
                        loadTopics();
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                if (selectedChapterId != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'TOPICS (${topics.length})',
                          style: const TextStyle(
                            color: green,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: saving ? null : () => showTopicDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Topic'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  if (topics.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(25),
                      child: Text(
                        'No topics yet. Add your first topic.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),

                  ...topics.map((topic) {
                    final published = topic['is_published'] == true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF29372F),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic['title']?.toString() ?? 'Untitled',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            topic['content']?.toString() ?? '',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                published ? 'Published' : 'Draft',
                                style: TextStyle(
                                  color: published ? green : Colors.orange,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () => showTopicDialog(
                                  topic: topic,
                                ),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: green,
                                ),
                              ),
                              IconButton(
                                onPressed: () => deleteTopic(topic),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                              TextButton(
                                onPressed: () => togglePublish(topic),
                                child: Text(
                                  published ? 'Unpublish' : 'Publish',
                                  style: const TextStyle(color: green),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ] else
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Select a chapter to manage its topics.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  ),
              ],
            ),
    );
  }
}
