/// Pure utility functions shared across student and admin modules.
class AppFormatters {
  AppFormatters._();

  static final RegExp _emailRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$',
  );

  static bool isValidEmail(String value) {
    return _emailRegex.hasMatch(value.trim());
  }

  /// Normalizes an MCQ option key (e.g. `'A'` -> `'a'`), returning `null`
  /// if it is not one of `a`, `b`, `c`, or `d`.
  static String? normalizeMcqOption(Object? value) {
    if (value == null) return null;
    final normalized = value.toString().trim().toLowerCase();
    if (normalized == 'a' ||
        normalized == 'b' ||
        normalized == 'c' ||
        normalized == 'd') {
      return normalized;
    }
    return null;
  }

  /// Parses positive integer marks safely from dynamic API/AI data.
  static int parseMarks(Object? value, {int fallback = 1}) {
    if (value is num) {
      final rounded = value.toInt();
      return rounded > 0 ? rounded : fallback;
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return fallback;
  }

  /// Returns [current] only if it exists inside [validValues], preventing
  /// `DropdownButton` assertion crashes after a refresh removes an item.
  static String? safeDropdownValue(
    String? current,
    Iterable<String> validValues,
  ) {
    if (current == null) return null;
    for (final candidate in validValues) {
      if (candidate == current) return current;
    }
    return null;
  }

  /// Computes the next sequential order number (`max + 1`, starting at `1`).
  static int nextOrderNumber(
    Iterable<Map<String, dynamic>> rows,
    String field,
  ) {
    var next = 1;
    for (final row in rows) {
      final raw = row[field];
      final value = raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
      if (value >= next) next = value + 1;
    }
    return next;
  }

  /// Formats a score percentage rounded to the nearest integer (`0` when total is `0`).
  static int scorePercent(int score, int total) {
    if (total <= 0) return 0;
    return ((score / total) * 100).round().clamp(0, 100);
  }

  /// Formats byte counts into readable labels such as `420 KB` or `2.4 MB`.
  static String formatFileSize(int bytes) {
    if (bytes < 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Formats an ISO-8601 timestamp in local time (e.g. `7 Dec 2026, 2:30 PM`).
  static String formatTimestamp(Object? isoValue) {
    if (isoValue == null) return 'Unknown date';
    final parsed = DateTime.tryParse(isoValue.toString());
    if (parsed == null) return 'Unknown date';

    final local = parsed.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.day} $month ${local.year}, $hour12:$minute $period';
  }

  /// Returns a capitalized label for test types (e.g. `'practice'` -> `'Practice'`).
  static String formatTestType(Object? raw) {
    final value = (raw ?? 'practice').toString().trim();
    if (value.isEmpty) return 'Practice';
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  /// Extracts a clean initial letter for user avatars.
  static String avatarInitial(String primary, [String fallback = '']) {
    final text = primary.trim().isNotEmpty ? primary.trim() : fallback.trim();
    if (text.isEmpty) return '?';
    return text.substring(0, 1).toUpperCase();
  }

  /// Cleans verbose `Exception: ` prefixes for friendlier UI error text.
  static String friendlyError(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    return raw.isEmpty ? 'Something went wrong. Please try again.' : raw;
  }
}
