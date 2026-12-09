import 'dart:convert';

/// Cloud update manifest published alongside the APK on GitHub Releases.
///
/// The CI workflow (`.github/workflows/build-apk.yml`) generates a
/// `version.json` asset on every published release, and the app compares its
/// own build number (`version: x.y.z+N` in pubspec.yaml) against it.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.notes,
    required this.force,
  });

  final String versionName;

  /// Build number from pubspec (`+N`). Compared against the installed app.
  final int versionCode;

  final String apkUrl;

  /// Human-readable release notes shown inside the update dialog.
  final String notes;

  /// When true the dialog cannot be dismissed — students must update.
  final bool force;

  bool isNewerThan(int currentBuildNumber) => versionCode > currentBuildNumber;

  /// Parses and validates a version.json payload. Returns null when the
  /// payload is missing/invalid — the app then simply skips the update check.
  static AppUpdateInfo? fromJsonString(String body) {
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return null;
    }
    if (decoded is! Map) return null;

    final map = Map<String, dynamic>.from(decoded);
    final name = (map['version_name'] ?? '').toString().trim();
    final code = _asInt(map['version_code']);
    final apkUrl = (map['apk_url'] ?? '').toString().trim();

    if (name.isEmpty || code == null || apkUrl.isEmpty) return null;
    if (!_isWebUrl(apkUrl)) return null;

    return AppUpdateInfo(
      versionName: name,
      versionCode: code,
      apkUrl: apkUrl,
      notes: (map['notes'] ?? '').toString().trim(),
      force: map['force'] == true,
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse((value ?? '').toString().trim());
  }

  static bool _isWebUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority) return false;
    return uri.scheme == 'https' || uri.scheme == 'http';
  }
}
