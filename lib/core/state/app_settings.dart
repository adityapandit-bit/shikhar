import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/study_theme.dart';

/// Small, app-wide preferences: appearance skin, study buddy, profile toggles
/// and the onboarding answers. Persisted with SharedPreferences and safe to
/// use without a context, so any screen can read it.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static SharedPreferences? _prefs;

  // Appearance
  String skinId = StudySkin.classic.id;

  // Study identity
  String buddyId = 'arjun';
  String board = 'CBSE';
  String medium = 'English';
  String goal = 'Summit: Mount Everest';
  bool onboarded = false;

  // Profile switches
  bool leaderboard = true;
  bool clubSounds = false;
  bool examReminders = true;
  bool studyReminder = true;
  bool leagueResults = true;

  /// Entrance exams the student has asked their teacher to open.
  final Set<String> examRequests = <String>{};

  /// Exams that were opened for this student (teacher side in future).
  final Set<String> examOpen = <String>{};

  StudySkin get skin => StudySkin.byId(skinId);

  Palette get palette => Palette(skin);

  static Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Storage unavailable (tests / unsupported platform) — run in memory.
      _prefs = null;
    }
    instance._read();
  }

  void _read() {
    final prefs = _prefs;
    if (prefs == null) return;

    skinId = prefs.getString('skinId') ?? skinId;
    buddyId = prefs.getString('buddyId') ?? buddyId;
    board = prefs.getString('board') ?? board;
    medium = prefs.getString('medium') ?? medium;
    goal = prefs.getString('goal') ?? goal;
    onboarded = prefs.getBool('onboarded') ?? onboarded;

    leaderboard = prefs.getBool('leaderboard') ?? leaderboard;
    clubSounds = prefs.getBool('clubSounds') ?? clubSounds;
    examReminders = prefs.getBool('examReminders') ?? examReminders;
    studyReminder = prefs.getBool('studyReminder') ?? studyReminder;
    leagueResults = prefs.getBool('leagueResults') ?? leagueResults;

    examRequests
      ..clear()
      ..addAll(prefs.getStringList('examRequests') ?? const <String>[]);
    examOpen
      ..clear()
      ..addAll(prefs.getStringList('examOpen') ?? const <String>[]);
  }

  // --- setters -------------------------------------------------------------

  void setSkin(String id) {
    skinId = StudySkin.byId(id).id;
    _commit('skinId', skinId);
  }

  void setBuddy(String id) {
    buddyId = id;
    _commit('buddyId', buddyId);
  }

  void setBoard(String value) {
    board = value;
    _commit('board', board);
  }

  void setMedium(String value) {
    medium = value;
    _commit('medium', medium);
  }

  void setOnboarded(bool value) {
    onboarded = value;
    _commit('onboarded', value);
  }

  void setLeaderboard(bool value) {
    leaderboard = value;
    _commit('leaderboard', value);
  }

  void setClubSounds(bool value) {
    clubSounds = value;
    _commit('clubSounds', value);
  }

  void setExamReminders(bool value) {
    examReminders = value;
    _commit('examReminders', value);
  }

  void setStudyReminder(bool value) {
    studyReminder = value;
    _commit('studyReminder', value);
  }

  void setLeagueResults(bool value) {
    leagueResults = value;
    _commit('leagueResults', value);
  }

  void requestExam(String name) {
    examRequests.add(name);
    notifyListeners();
    _write((prefs) => prefs.setStringList('examRequests', examRequests.toList()));
  }

  void rememberOnboarding({
    required String buddyId,
    required String board,
    required String medium,
  }) {
    this.buddyId = buddyId;
    this.board = board;
    this.medium = medium;
    onboarded = true;
    notifyListeners();
    _write((prefs) async {
      await prefs.setString('buddyId', this.buddyId);
      await prefs.setString('board', this.board);
      await prefs.setString('medium', this.medium);
      await prefs.setBool('onboarded', true);
    });
  }

  void _commit(String key, Object value) {
    notifyListeners();
    _write((prefs) {
      if (value is bool) return prefs.setBool(key, value);
      return prefs.setString(key, value.toString());
    });
  }

  Future<void> _write(
    Future<void> Function(SharedPreferences prefs) action,
  ) async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await action(prefs);
    } catch (_) {
      // Preferences are a nicety; never break the UI for them.
    }
  }
}
