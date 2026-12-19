import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExamEvent {
  const ExamEvent({
    required this.id,
    required this.title,
    required this.date,
    this.subtitle = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'date': date.toIso8601String(),
      };

  static ExamEvent? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final title = json['title']?.toString();
    final date = DateTime.tryParse(json['date']?.toString() ?? '');

    if (id == null || title == null || date == null) return null;

    return ExamEvent(
      id: id,
      title: title,
      subtitle: json['subtitle']?.toString() ?? '',
      date: date,
    );
  }

  String get whenLabel {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final hour24 = date.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final suffix = hour24 < 12 ? 'am' : 'pm';
    final minutes = date.minute.toString().padLeft(2, '0');

    return '${weekdays[date.weekday - 1]} ${date.day} '
        '${months[date.month - 1]} ${date.year}, $hour12:$minutes $suffix';
  }

  Duration remaining([DateTime? now]) =>
      date.difference(now ?? DateTime.now());
}

/// Board exams and any school exams the student adds from the profile screen.
class ExamStore extends ChangeNotifier {
  ExamStore._();

  static final ExamStore instance = ExamStore._();

  static SharedPreferences? _prefs;

  static final ExamEvent defaultExam = ExamEvent(
    id: 'cbse-board',
    title: 'CBSE Class 10 & 12 Board exams',
    subtitle: 'Theory papers begin',
    date: DateTime(2027, 2, 15, 9),
  );

  List<ExamEvent> _events = <ExamEvent>[defaultExam];

  List<ExamEvent> get events => List.unmodifiable(_events);

  ExamEvent? get nextEvent {
    final now = DateTime.now();
    final upcoming = _events.where((event) => event.date.isAfter(now)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (upcoming.isEmpty) return _events.isEmpty ? null : _events.first;
    return upcoming.first;
  }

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
    if (prefs == null) return;

    final raw = prefs.getStringList('exams');
    if (raw == null) return;

    final parsed = <ExamEvent>[];
    for (final item in raw) {
      try {
        final json = jsonDecode(item);
        if (json is Map<String, dynamic>) {
          final event = ExamEvent.fromJson(json);
          if (event != null) parsed.add(event);
        }
      } catch (_) {
        // skip a broken row
      }
    }

    if (parsed.isNotEmpty) _events = parsed;
  }

  Future<void> add(ExamEvent event) async {
    _events = [..._events, event];
    notifyListeners();
    await _save();
  }

  Future<void> remove(String id) async {
    _events = _events.where((event) => event.id != id).toList();
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = _prefs;
    if (prefs == null) return;

    try {
      await prefs.setStringList(
        'exams',
        _events.map((event) => jsonEncode(event.toJson())).toList(),
      );
    } catch (_) {
      // ignore
    }
  }
}
