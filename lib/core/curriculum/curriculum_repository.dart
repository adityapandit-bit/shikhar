import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'curriculum_models.dart';

/// Lazy loader & in-memory cache for the bundled CBSE / NCERT Class 10 pack.
/// Loads each subject JSON on demand so app launch remains fast and light.
class CurriculumRepository {
  CurriculumRepository._();

  static final CurriculumRepository instance = CurriculumRepository._();

  static const String manifestAsset = 'assets/curriculum/manifest.json';

  static const Map<String, String> subjectAssetPaths = {
    'maths': 'assets/curriculum/class10_maths.json',
    'science': 'assets/curriculum/class10_science.json',
    'sst': 'assets/curriculum/class10_sst.json',
    'hindi': 'assets/curriculum/class10_hindi.json',
    'english': 'assets/curriculum/class10_english.json',
  };

  static const List<({String text, String author})> calmStudyQuotes = [
    (
      text: 'Small, quiet steps every day carry you to the highest summit.',
      author: 'SHIKHAR Daily Focus',
    ),
    (
      text: 'Understanding one concept deeply beats rushing through ten.',
      author: 'Calm Study Habit',
    ),
    (
      text: 'Breathe slowly, read carefully, and trust your preparation.',
      author: 'Exam Readiness',
    ),
    (
      text: 'Consistency turns tricky chapters into familiar friends.',
      author: 'SHIKHAR Daily Focus',
    ),
    (
      text: 'Every question you practise today makes tomorrow calmer.',
      author: 'Board Prep Wisdom',
    ),
    (
      text: 'Curiosity makes studying peaceful; patience makes it permanent.',
      author: 'SHIKHAR Daily Focus',
    ),
    (
      text: 'Take one topic at a time — steady rivers shape mountains.',
      author: 'Mindful Learning',
    ),
  ];

  static ({String text, String author}) quoteForToday([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final dayIndex = dt.difference(DateTime(dt.year, 1, 1)).inDays;
    return calmStudyQuotes[dayIndex.abs() % calmStudyQuotes.length];
  }

  List<SubjectManifestEntry>? _manifestCache;
  final Map<String, CurriculumSubject> _subjectCache = {};

  /// Reads the lightweight manifest describing all 5 subjects and their counts.
  Future<List<SubjectManifestEntry>> loadManifest() async {
    if (_manifestCache != null) return _manifestCache!;
    final raw = await rootBundle.loadString(manifestAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['subjects'] as List? ?? const [])
        .map(
          (e) => SubjectManifestEntry.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList(growable: false);
    _manifestCache = list;
    return list;
  }

  /// Lazily loads and parses one subject (`maths`, `science`, `sst`, `hindi`, `english`).
  Future<CurriculumSubject?> loadSubject(String canonicalKey) async {
    final key = canonicalKey.trim().toLowerCase();
    if (_subjectCache.containsKey(key)) return _subjectCache[key];

    final path = subjectAssetPaths[key];
    if (path == null) return null;

    final raw = await rootBundle.loadString(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final subject = CurriculumSubject.fromJson(decoded);
    _subjectCache[key] = subject;
    return subject;
  }

  /// Pure local storage key helper for chapter-level match comparison.
  static String normalizeTitle(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f]+'), ' ')
        .trim();
  }

  /// Estimates calm reading duration in minutes from plain/markdown text.
  static int estimateReadMinutes(String text) {
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
    if (words == 0) return 1;
    return (words / 160).ceil().clamp(1, 45);
  }
}
