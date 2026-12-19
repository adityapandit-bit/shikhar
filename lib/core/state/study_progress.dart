import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local, honest progress: every XP point comes from something the student
/// actually did in the app (opening a chapter, reading a topic, submitting a
/// test). Nothing here is invented, and it survives restarts.
class StudyProgress extends ChangeNotifier {
  StudyProgress._();

  static final StudyProgress instance = StudyProgress._();

  static const int xpPerLevel = 390;

  static const List<int> clubMilestones = [100, 200, 300, 400, 500];

  static SharedPreferences? _prefs;

  int xp = 0;
  int todayXp = 0;
  String _todayKey = '';
  String _lastStudyDay = '';
  int streak = 0;
  int testsTaken = 0;

  final Set<String> _visitedChapters = <String>{};
  final Set<String> _readTopics = <String>{};
  final Set<String> _studiedToday = <String>{};

  // --- derived -------------------------------------------------------------

  int get level => (xp ~/ xpPerLevel) + 1;

  int get xpInLevel => xp % xpPerLevel;

  int get xpToNextLevel => xpPerLevel - xpInLevel;

  double get levelProgress => xpInLevel / xpPerLevel;

  int get chaptersOpened => _visitedChapters.length;

  int get topicsRead => _readTopics.length;

  int get streakDays => streak;

  bool get studiedToday => _studiedToday.isNotEmpty;

  bool get streakSafe =>
      _lastStudyDay == _today() || _lastStudyDay == _yesterday();

  /// The streak to show in the UI — a broken streak reads as zero until the
  /// student studies again.
  int get activeStreak => streakSafe ? streak : 0;

  Set<String> get studiedSubjectsToday => Set.unmodifiable(_studiedToday);

  int get nextClubMilestone {
    for (final milestone in clubMilestones) {
      if (todayXp < milestone) return milestone;
    }
    return clubMilestones.last;
  }

  double get clubProgress {
    if (todayXp <= 0) return 0;
    return (todayXp / clubMilestones.last).clamp(0.0, 1.0).toDouble();
  }

  String get clubName {
    if (todayXp >= 500) return 'Diamond Club';
    if (todayXp >= 400) return 'Gold Club';
    if (todayXp >= 300) return 'Emerald Club';
    if (todayXp >= 200) return 'Flame Club';
    if (todayXp >= 100) return 'Spark Club';
    return 'Spark Club';
  }

  bool studiedSubjectToday(String subject) =>
      _studiedToday.contains(subject.toLowerCase());

  // --- lifecycle -----------------------------------------------------------

  static Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }
    instance._read();
  }

  void _read() {
    final prefs = _prefs;
    if (prefs == null) {
      _syncDay();
      return;
    }

    xp = prefs.getInt('xp') ?? 0;
    todayXp = prefs.getInt('todayXp') ?? 0;
    _todayKey = prefs.getString('todayKey') ?? '';
    _lastStudyDay = prefs.getString('lastStudyDay') ?? '';
    streak = prefs.getInt('streak') ?? 0;
    testsTaken = prefs.getInt('testsTaken') ?? 0;

    _visitedChapters
      ..clear()
      ..addAll(prefs.getStringList('visitedChapters') ?? const <String>[]);
    _readTopics
      ..clear()
      ..addAll(prefs.getStringList('readTopics') ?? const <String>[]);
    _studiedToday
      ..clear()
      ..addAll(prefs.getStringList('studiedToday') ?? const <String>[]);

    if (_todayKey != _today()) {
      todayXp = 0;
      _studiedToday.clear();
    }

    _syncDay();
  }

  // --- recording -----------------------------------------------------------

  void recordChapterOpen(String chapterId, {String? subject}) {
    final key = '${(subject ?? '').toLowerCase()}|$chapterId';
    var earned = 0;
    if (_visitedChapters.add(key)) earned += 25;
    _markStudied(subject, earned);
  }

  /// How many chapters of [subject] the student has opened on this device.
  int chaptersOpenedIn(String subject) {
    final prefix = '${subject.toLowerCase()}|';
    return _visitedChapters.where((key) => key.startsWith(prefix)).length;
  }

  void recordTopicRead(String topicId, {String? subject}) {
    var earned = 0;
    if (_readTopics.add(topicId)) earned += 10;
    _markStudied(subject, earned);
  }

  void recordTestSubmit({String? subject}) {
    testsTaken += 1;
    _markStudied(subject, 60);
  }

  /// Studying a subject today keeps the streak alive. Tapping the same subject
  /// twice only refreshes the day, it does not farm XP.
  void markSubjectStudied(String subject) {
    final firstToday = !_studiedToday.contains(subject.toLowerCase());
    _markStudied(subject, firstToday ? 15 : 0);
  }

  void _markStudied(String? subject, int earned) {
    _syncDay();

    if (subject != null && subject.trim().isNotEmpty) {
      _studiedToday.add(subject.toLowerCase());
    }

    if (earned > 0) {
      xp += earned;
      todayXp += earned;
    }

    if (_lastStudyDay != _today()) {
      if (_lastStudyDay == _yesterday()) {
        streak = streak + 1;
      } else {
        streak = 1;
      }
      _lastStudyDay = _today();
    }

    notifyListeners();
    _save();
  }

  void _syncDay() {
    if (_todayKey != _today()) {
      _todayKey = _today();
      todayXp = 0;
      _studiedToday.clear();
    }
  }

  Future<void> _save() async {
    final prefs = _prefs;
    if (prefs == null) return;

    try {
      await prefs.setInt('xp', xp);
      await prefs.setInt('todayXp', todayXp);
      await prefs.setString('todayKey', _todayKey);
      await prefs.setString('lastStudyDay', _lastStudyDay);
      await prefs.setInt('streak', streak);
      await prefs.setInt('testsTaken', testsTaken);
      await prefs.setStringList('visitedChapters', _visitedChapters.toList());
      await prefs.setStringList('readTopics', _readTopics.toList());
      await prefs.setStringList('studiedToday', _studiedToday.toList());
    } catch (_) {
      // ignore — progress still lives for this session
    }
  }

  Future<void> reset() async {
    xp = 0;
    todayXp = 0;
    streak = 0;
    testsTaken = 0;
    _visitedChapters.clear();
    _readTopics.clear();
    _studiedToday.clear();
    _lastStudyDay = '';
    _todayKey = _today();
    notifyListeners();
    await _save();
  }

  // --- dates ---------------------------------------------------------------

  static String _today() => _key(DateTime.now());

  static String _yesterday() =>
      _key(DateTime.now().subtract(const Duration(days: 1)));

  static String _key(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
