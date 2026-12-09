import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'curriculum_models.dart';

/// Lazy loader & in-memory cache for the bundled SHIKHAR curriculum packs
/// (CBSE / NCERT Classes 6-10 and UPSC NDA).
/// Loads each subject JSON on demand so app launch remains fast and light.
class CurriculumRepository {
  CurriculumRepository._();

  static final CurriculumRepository instance = CurriculumRepository._();

  static const String manifestAsset = 'assets/curriculum/manifest.json';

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

  List<ProgrammeManifestEntry>? _programmesCache;
  List<SubjectManifestEntry>? _manifestCache;
  Map<String, String>? _assetByKeyCache;
  final Map<String, CurriculumSubject> _subjectCache = {};

  /// Reads the programme list (Class 6-10 + NDA) from the manifest.
  Future<List<ProgrammeManifestEntry>> loadProgrammes() async {
    if (_programmesCache != null) return _programmesCache!;
    final raw = await rootBundle.loadString(manifestAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['programmes'] as List? ?? const [])
        .map(
          (e) => ProgrammeManifestEntry.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .where((p) => p.key.isNotEmpty)
        .toList(growable: false)
      ..sort((a, b) => a.order.compareTo(b.order));
    _programmesCache = list;
    return list;
  }

  /// Reads the lightweight manifest describing every bundled subject pack.
  /// Optionally filtered to a single programme key (e.g. `class8`, `nda`).
  Future<List<SubjectManifestEntry>> loadManifest({String? programme}) async {
    final all = await _loadManifestAll();
    if (programme == null) return all;
    final key = programme.trim().toLowerCase();
    return all.where((e) => e.programme == key).toList(growable: false);
  }

  Future<List<SubjectManifestEntry>> _loadManifestAll() async {
    if (_manifestCache != null) return _manifestCache!;
    final raw = await rootBundle.loadString(manifestAsset);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = (decoded['subjects'] as List? ?? const [])
        .map(
          (e) => SubjectManifestEntry.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .where((e) => e.key.isNotEmpty)
        .toList(growable: false);
    _manifestCache = list;
    return list;
  }

  /// Resolves the bundle asset path for a manifest entry key.
  Future<String?> assetPathForKey(String key) async {
    _assetByKeyCache ??= {
      for (final e in await _loadManifestAll()) e.key: e.asset,
    };
    return _assetByKeyCache![key.trim().toLowerCase()];
  }

  /// Lazily loads and parses one subject pack by its manifest key
  /// (e.g. `class8_maths`, `nda_english`).
  Future<CurriculumSubject?> loadSubject(String canonicalKey) async {
    final key = canonicalKey.trim().toLowerCase();
    if (_subjectCache.containsKey(key)) return _subjectCache[key];

    final path = await assetPathForKey(key);
    if (path == null) return null;

    final raw = await rootBundle.loadString(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final subject = CurriculumSubject.fromJson(decoded);
    _subjectCache[key] = subject;
    return subject;
  }

  /// Maps a school programme name (e.g. from `learning_classes.name`) onto a
  /// bundled programme key such as `class8` or `nda`.
  /// Returns null when the name cannot be recognised.
  static Future<String?> programmeKeyForClassName(String? className) async {
    if (className == null || className.trim().isEmpty) return null;
    final norm = className.trim().toLowerCase();
    // Fast path: roman numerals and plain digits.
    final digitMatch = RegExp(r'(10|[6-9])').firstMatch(norm);
    final roman = RegExp(r'\b(ix|viii|vii|vi|v|iv|x)\b').firstMatch(norm);
    for (final p in await CurriculumRepository.instance.loadProgrammes()) {
      if (p.matches(norm)) return p.key;
    }
    if (digitMatch != null) return 'class${digitMatch.group(1)}';
    if (roman != null) {
      const map = {
        'vi': 'class6',
        'vii': 'class7',
        'viii': 'class8',
        'ix': 'class9',
        'x': 'class10',
      };
      return map[roman.group(1)];
    }
    return null;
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
