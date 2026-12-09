import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/updates/update_info.dart';

void main() {
  group('AppUpdateInfo.fromJsonString', () {
    test('parses a valid manifest', () {
      final info = AppUpdateInfo.fromJsonString(
        '{"version_name":"1.2.0","version_code":7,'
        '"apk_url":"https://github.com/adityapandit-bit/shikhar/releases/latest/download/shikhar.apk",'
        '"notes":"Bug fixes","force":true}',
      );

      expect(info, isNotNull);
      expect(info!.versionName, '1.2.0');
      expect(info.versionCode, 7);
      expect(info.force, isTrue);
      expect(info.notes, 'Bug fixes');
    });

    test('defaults notes and force when missing', () {
      final info = AppUpdateInfo.fromJsonString(
        '{"version_name":"1.0.1","version_code":2,'
        '"apk_url":"https://example.com/shikhar.apk"}',
      );

      expect(info, isNotNull);
      expect(info!.notes, '');
      expect(info.force, isFalse);
    });

    test('accepts a numeric string version_code', () {
      final info = AppUpdateInfo.fromJsonString(
        '{"version_name":"1.0.1","version_code":"3",'
        '"apk_url":"https://example.com/shikhar.apk"}',
      );

      expect(info!.versionCode, 3);
    });

    test('rejects malformed payloads', () {
      expect(AppUpdateInfo.fromJsonString('not-json'), isNull);
      expect(AppUpdateInfo.fromJsonString('[1,2,3]'), isNull);
      expect(AppUpdateInfo.fromJsonString('{}'), isNull);
      expect(
        AppUpdateInfo.fromJsonString(
          '{"version_name":"","version_code":2,'
          '"apk_url":"https://example.com/a.apk"}',
        ),
        isNull,
      );
      expect(
        AppUpdateInfo.fromJsonString(
          '{"version_name":"1.0.0","version_code":2,"apk_url":"ftp://x"}',
        ),
        isNull,
      );
    });
  });

  group('AppUpdateInfo.isNewerThan', () {
    const info = AppUpdateInfo(
      versionName: '1.1.0',
      versionCode: 2,
      apkUrl: 'https://example.com/shikhar.apk',
      notes: '',
      force: false,
    );

    test('only a bigger build number counts as newer', () {
      expect(info.isNewerThan(1), isTrue);
      expect(info.isNewerThan(2), isFalse);
      expect(info.isNewerThan(3), isFalse);
    });
  });
}
