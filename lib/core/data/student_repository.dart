import 'package:supabase_flutter/supabase_flutter.dart';

class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.className,
    required this.classId,
    required this.active,
  });

  final String id;
  final String name;
  final String email;
  final String className;
  final String classId;
  final bool active;

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Student';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'S';
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  bool get hasClass => classId.isNotEmpty && className.isNotEmpty;
}

class SubjectSummary {
  const SubjectSummary({
    required this.id,
    required this.name,
    required this.description,
    required this.chapterCount,
  });

  final String id;
  final String name;
  final String description;
  final int chapterCount;
}

class ChapterSummary {
  const ChapterSummary({
    required this.id,
    required this.title,
    required this.description,
    required this.number,
    required this.topicCount,
    required this.resourceCount,
  });

  final String id;
  final String title;
  final String description;
  final String number;
  final int topicCount;
  final int resourceCount;
}

class TopicItem {
  const TopicItem({
    required this.id,
    required this.title,
    required this.content,
  });

  final String id;
  final String title;
  final String content;
}

class ResourceItem {
  const ResourceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.filePath,
  });

  final String id;
  final String title;
  final String description;
  final String type;
  final String filePath;
}

class ChapterDetail {
  const ChapterDetail({required this.topics, required this.resources});

  final List<TopicItem> topics;
  final List<ResourceItem> resources;

  List<ResourceItem> get pdfs => resources
      .where((item) => item.type.toLowerCase().contains('pdf'))
      .toList();
}

class StudentRepository {
  StudentRepository._();

  static SupabaseClient get _db => Supabase.instance.client;

  static Future<StudentProfile?> loadProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final data = await _db
        .from('profiles')
        .select(
          'id, email, full_name, is_active, assigned_class_id, '
          'learning_classes(name)',
        )
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) return null;

    final classData = data['learning_classes'];

    return StudentProfile(
      id: user.id,
      name: (data['full_name'] ?? '').toString().trim(),
      email: (data['email'] ?? user.email ?? '').toString(),
      classId: (data['assigned_class_id'] ?? '').toString(),
      className: classData is Map && classData['name'] != null
          ? classData['name'].toString()
          : 'Not assigned',
      active: data['is_active'] == true,
    );
  }

  static Future<void> saveName(String name) async {
    final user = _db.auth.currentUser;
    if (user == null) return;

    await _db.from('profiles').update({'full_name': name}).eq('id', user.id);
  }

  static Future<List<SubjectSummary>> loadSubjects(String classId) async {
    if (classId.isEmpty) return const [];

    final subjects = await _db
        .from('learning_subjects')
        .select('id, name, description')
        .eq('class_id', classId)
        .eq('is_active', true)
        .order('name');

    final rows = List<Map<String, dynamic>>.from(subjects);
    if (rows.isEmpty) return const [];

    final ids = rows.map((row) => row['id'].toString()).toList();

    final chapters = await _db
        .from('learning_chapters')
        .select('id, subject_id')
        .inFilter('subject_id', ids)
        .eq('is_published', true);

    final counts = <String, int>{};
    for (final chapter in List<Map<String, dynamic>>.from(chapters)) {
      final id = chapter['subject_id'].toString();
      counts[id] = (counts[id] ?? 0) + 1;
    }

    return rows
        .map(
          (row) => SubjectSummary(
            id: row['id'].toString(),
            name: (row['name'] ?? 'Subject').toString(),
            description: (row['description'] ?? '').toString().trim(),
            chapterCount: counts[row['id'].toString()] ?? 0,
          ),
        )
        .toList();
  }

  static Future<List<ChapterSummary>> loadChapters(String subjectId) async {
    final data = await _db
        .from('learning_chapters')
        .select('id, title, description, chapter_number')
        .eq('subject_id', subjectId)
        .eq('is_published', true)
        .order('chapter_number');

    final rows = List<Map<String, dynamic>>.from(data);
    if (rows.isEmpty) return const [];

    final ids = rows.map((row) => row['id'].toString()).toList();

    final topics = await _db
        .from('learning_topics')
        .select('id, chapter_id')
        .inFilter('chapter_id', ids)
        .eq('is_published', true);

    final resources = await _db
        .from('learning_resources')
        .select('id, chapter_id')
        .inFilter('chapter_id', ids)
        .eq('is_published', true);

    final topicCount = <String, int>{};
    for (final topic in List<Map<String, dynamic>>.from(topics)) {
      final id = topic['chapter_id'].toString();
      topicCount[id] = (topicCount[id] ?? 0) + 1;
    }

    final resourceCount = <String, int>{};
    for (final resource in List<Map<String, dynamic>>.from(resources)) {
      final id = resource['chapter_id'].toString();
      resourceCount[id] = (resourceCount[id] ?? 0) + 1;
    }

    return rows
        .map(
          (row) => ChapterSummary(
            id: row['id'].toString(),
            title: (row['title'] ?? 'Chapter').toString(),
            description: (row['description'] ?? '').toString().trim(),
            number: (row['chapter_number'] ?? '').toString(),
            topicCount: topicCount[row['id'].toString()] ?? 0,
            resourceCount: resourceCount[row['id'].toString()] ?? 0,
          ),
        )
        .toList();
  }

  static Future<ChapterDetail> loadChapter(String chapterId) async {
    final topicData = await _db
        .from('learning_topics')
        .select('id, title, content, topic_order')
        .eq('chapter_id', chapterId)
        .eq('is_published', true)
        .order('topic_order');

    final resourceData = await _db
        .from('learning_resources')
        .select(
          'id, title, description, resource_type, file_path, created_at',
        )
        .eq('chapter_id', chapterId)
        .eq('is_published', true)
        .order('created_at', ascending: false);

    final topics = List<Map<String, dynamic>>.from(topicData)
        .map(
          (row) => TopicItem(
            id: row['id'].toString(),
            title: (row['title'] ?? 'Lesson').toString(),
            content: (row['content'] ?? '').toString(),
          ),
        )
        .toList();

    final resources = List<Map<String, dynamic>>.from(resourceData)
        .map(
          (row) => ResourceItem(
            id: row['id'].toString(),
            title: (row['title'] ?? 'Resource').toString(),
            description: (row['description'] ?? '').toString().trim(),
            type: (row['resource_type'] ?? 'PDF').toString().toUpperCase(),
            filePath: (row['file_path'] ?? '').toString(),
          ),
        )
        .toList();

    return ChapterDetail(topics: topics, resources: resources);
  }

  static Future<String> signedUrl(String path) {
    return _db.storage.from('learning-resources').createSignedUrl(path, 3600);
  }

  static Future<int> testAttemptCount() async {
    final user = _db.auth.currentUser;
    if (user == null) return 0;

    final rows = await _db
        .from('test_attempts')
        .select('id')
        .eq('student_id', user.id);

    return List<Map<String, dynamic>>.from(rows).length;
  }

  static Future<List<Map<String, dynamic>>> latestTests(int limit) async {
    final data = await _db
        .from('learning_tests')
        .select('id, title, subject_id, test_type, created_at')
        .eq('is_published', true)
        .order('created_at', ascending: false)
        .limit(limit);

    return List<Map<String, dynamic>>.from(data);
  }
}
