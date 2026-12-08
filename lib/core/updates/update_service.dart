import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'update_info.dart';

/// Talks to the public GitHub Releases page that CI publishes from.
///
/// Uses the stable `releases/latest/download/<asset>` URLs so the app never
/// needs the GitHub API (no tokens, no rate limits) — it simply downloads
/// `version.json`, compares build numbers, and opens the APK in the
/// system browser when the student taps "Update".
class UpdateService {
  UpdateService._();

  static const String manifestUrl =
      'https://github.com/adityapandit-bit/shikhar/releases/latest/download/version.json';
  static const String releasesUrl =
      'https://github.com/adityapandit-bit/shikhar/releases/latest';

  /// Returns update info when a newer build exists, otherwise null.
  /// Never throws — any failure (offline, bad payload, plugin error) means
  /// "no update available" so the app keeps working normally.
  static Future<AppUpdateInfo?> checkForUpdate() async {
    try {
      final response = await http
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final info = AppUpdateInfo.fromJsonString(response.body);
      if (info == null) return null;

      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuildNumber = int.tryParse(packageInfo.buildNumber) ?? 0;
      return info.isNewerThan(currentBuildNumber) ? info : null;
    } catch (_) {
      return null;
    }
  }

  /// Opens the APK download in the system browser. Falls back to the release
  /// page when the direct asset URL cannot be launched.
  /// Returns false only when both attempts fail.
  static Future<bool> openDownload(AppUpdateInfo info) async {
    final apkUri = Uri.tryParse(info.apkUrl);
    if (apkUri != null) {
      try {
        if (await launchUrl(apkUri, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {
        // Fall through to the release page.
      }
    }
    try {
      return await launchUrl(
        Uri.parse(releasesUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
