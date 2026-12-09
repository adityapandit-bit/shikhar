/// Immutable data models for the bundled SHIKHAR curriculum packs
/// (CBSE / NCERT Classes 6-10 and UPSC NDA).

/// A programme (class level or exam) that groups bundled subject packs.
class ProgrammeManifestEntry {
  final String key;
  final String name;
  final String shortName;
  final String board;
  final String description;
  final List<String> aliases;
  final int order;

  const ProgrammeManifestEntry({
    required this.key,
    required this.name,
    required this.shortName,
    required this.board,
    required this.description,
    required this.aliases,
    required this.order,
  });

  factory ProgrammeManifestEntry.fromJson(Map<String, dynamic> json) {
    return ProgrammeManifestEntry(
      key: json['key']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      shortName: json['shortName']?.toString() ?? '',
      board: json['board']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      aliases: (json['aliases'] as List? ?? const [])
          .map((e) => e.toString().toLowerCase().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
      order: (json['order'] as num?)?.toInt() ?? 0,
    );
  }

  /// True when [className] (case-insensitive) looks like this programme.
  /// Aliases match on word boundaries so short aliases such as `vi` or `x`
  /// do not fire inside longer words like `vibe` or `expert`.
  bool matches(String? className) {
    final norm = className?.trim().toLowerCase();
    if (norm == null || norm.isEmpty) return false;
    for (final alias in aliases) {
      if (alias.isEmpty) continue;
      final pattern = RegExp(r'\b' + RegExp.escape(alias) + r'\b');
      if (pattern.hasMatch(norm)) return true;
    }
    return false;
  }
}

class SubjectManifestEntry {
  final String key;
  final String programme;
  final String canonicalSubject;
  final String name;
  final String shortName;
  final String board;
  final String description;
  final String asset;
  final List<String> units;
  final int chapterCount;
  final int topicCount;
  final int testCount;
  final int questionCount;

  const SubjectManifestEntry({
    required this.key,
    required this.programme,
    required this.canonicalSubject,
    required this.name,
    required this.shortName,
    required this.board,
    required this.description,
    required this.asset,
    required this.units,
    required this.chapterCount,
    required this.topicCount,
    required this.testCount,
    required this.questionCount,
  });

  factory SubjectManifestEntry.fromJson(Map<String, dynamic> json) {
    final key = json['key']?.toString() ?? '';
    final asset = json['asset']?.toString() ?? '';
    // Backwards compatibility: entries without an explicit programme key are
    // treated as the original Class 10 pack, with the subject key reused as
    // the canonical subject key (school packs only).
    final programme = json['programme']?.toString() ?? 'class10';
    final canonical = json['canonicalSubject']?.toString();
    return SubjectManifestEntry(
      key: key,
      programme: programme,
      canonicalSubject: (canonical == null || canonical.trim().isEmpty)
          ? key
          : canonical,
      name: json['name']?.toString() ?? '',
      shortName: json['shortName']?.toString() ?? '',
      board: json['board']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      asset: asset,
      units: (json['units'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      chapterCount: (json['chapterCount'] as num?)?.toInt() ?? 0,
      topicCount: (json['topicCount'] as num?)?.toInt() ?? 0,
      testCount: (json['testCount'] as num?)?.toInt() ?? 0,
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class CurriculumSubject {
  final String key;
  final String name;
  final String shortName;
  final String board;
  final String description;
  final List<String> units;
  final List<CurriculumChapter> chapters;

  const CurriculumSubject({
    required this.key,
    required this.name,
    required this.shortName,
    required this.board,
    required this.description,
    required this.units,
    required this.chapters,
  });

  int get totalTopics =>
      chapters.fold(0, (sum, ch) => sum + ch.topics.length);

  int get totalTests =>
      chapters.fold(0, (sum, ch) => sum + ch.tests.length);

  int get totalQuestions => chapters.fold(
        0,
        (sum, ch) =>
            sum + ch.tests.fold(0, (tSum, t) => tSum + t.questions.length),
      );

  factory CurriculumSubject.fromJson(Map<String, dynamic> json) {
    return CurriculumSubject(
      key: json['key']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      shortName: json['shortName']?.toString() ?? '',
      board: json['board']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      units: (json['units'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      chapters: (json['chapters'] as List? ?? const [])
          .map((e) => CurriculumChapter.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}

class CurriculumChapter {
  final int number;
  final String unit;
  final String title;
  final String summary;
  final int readMinutes;
  final List<CurriculumTopic> topics;
  final List<CurriculumTest> tests;

  const CurriculumChapter({
    required this.number,
    required this.unit,
    required this.title,
    required this.summary,
    required this.readMinutes,
    required this.topics,
    required this.tests,
  });

  factory CurriculumChapter.fromJson(Map<String, dynamic> json) {
    return CurriculumChapter(
      number: (json['number'] as num?)?.toInt() ?? 1,
      unit: json['unit']?.toString() ?? 'General',
      title: json['title']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      readMinutes: (json['readMinutes'] as num?)?.toInt() ?? 10,
      topics: (json['topics'] as List? ?? const [])
          .map((e) => CurriculumTopic.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      tests: (json['tests'] as List? ?? const [])
          .map((e) => CurriculumTest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}

class CurriculumTopic {
  final int order;
  final String title;
  final String content;

  const CurriculumTopic({
    required this.order,
    required this.title,
    required this.content,
  });

  factory CurriculumTopic.fromJson(Map<String, dynamic> json) {
    return CurriculumTopic(
      order: (json['order'] as num?)?.toInt() ?? 1,
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
    );
  }
}

class CurriculumTest {
  final int order;
  final String title;
  final String tier;
  final String testType;
  final String description;
  final List<CurriculumQuestion> questions;

  const CurriculumTest({
    required this.order,
    required this.title,
    required this.tier,
    required this.testType,
    required this.description,
    required this.questions,
  });

  int get mcqCount => questions.where((q) => q.isMcq).length;
  int get writtenCount => questions.where((q) => !q.isMcq).length;
  int get totalMarks => questions.fold(0, (s, q) => s + q.marks);

  factory CurriculumTest.fromJson(Map<String, dynamic> json) {
    return CurriculumTest(
      order: (json['order'] as num?)?.toInt() ?? 1,
      title: json['title']?.toString() ?? '',
      tier: json['tier']?.toString() ?? 'Practice',
      testType: json['testType']?.toString() ?? 'practice',
      description: json['description']?.toString() ?? '',
      questions: (json['questions'] as List? ?? const [])
          .map((e) => CurriculumQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}

class CurriculumQuestion {
  final int order;
  final String type; // 'mcq' | 'written'
  final String text;
  final String? a;
  final String? b;
  final String? c;
  final String? d;
  final String? ans; // 'a'..'d'
  final String? model;
  final int marks;

  const CurriculumQuestion({
    required this.order,
    required this.type,
    required this.text,
    this.a,
    this.b,
    this.c,
    this.d,
    this.ans,
    this.model,
    required this.marks,
  });

  bool get isMcq => type == 'mcq';

  /// Converts into the same Map shape returned by Supabase `test_questions`
  /// so the unified test runner works identically for live and practice tests.
  Map<String, dynamic> toQuestionRow(String syntheticIdPrefix) {
    return {
      'id': '${syntheticIdPrefix}_q$order',
      'question_type': type,
      'question_text': text,
      'question_order': order,
      'option_a': a,
      'option_b': b,
      'option_c': c,
      'option_d': d,
      'correct_option': ans,
      'model_answer': model,
      'marks': marks,
    };
  }

  factory CurriculumQuestion.fromJson(Map<String, dynamic> json) {
    return CurriculumQuestion(
      order: (json['order'] as num?)?.toInt() ?? 1,
      type: json['type']?.toString() ?? 'mcq',
      text: json['text']?.toString() ?? '',
      a: json['a']?.toString(),
      b: json['b']?.toString(),
      c: json['c']?.toString(),
      d: json['d']?.toString(),
      ans: json['ans']?.toString(),
      model: json['model']?.toString(),
      marks: (json['marks'] as num?)?.toInt() ?? 1,
    );
  }
}
