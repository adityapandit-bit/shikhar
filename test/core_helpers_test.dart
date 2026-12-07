import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/auth/role_service.dart';
import 'package:shikhar/core/config/supabase_config.dart';
import 'package:shikhar/core/utils/formatters.dart';

void main() {
  group('AppFormatters', () {
    test('isValidEmail validates basic email formats', () {
      expect(AppFormatters.isValidEmail('student@school.edu'), isTrue);
      expect(AppFormatters.isValidEmail(' admin+1@shikhar.in '), isTrue);
      expect(AppFormatters.isValidEmail(''), isFalse);
      expect(AppFormatters.isValidEmail('not-an-email'), isFalse);
      expect(AppFormatters.isValidEmail('a@b'), isFalse);
      expect(AppFormatters.isValidEmail('a b@school.edu'), isFalse);
    });

    test('normalizeMcqOption handles casing, spaces and invalid values', () {
      expect(AppFormatters.normalizeMcqOption('a'), 'a');
      expect(AppFormatters.normalizeMcqOption(' B '), 'b');
      expect(AppFormatters.normalizeMcqOption('C'), 'c');
      expect(AppFormatters.normalizeMcqOption('d'), 'd');
      expect(AppFormatters.normalizeMcqOption('e'), isNull);
      expect(AppFormatters.normalizeMcqOption(''), isNull);
      expect(AppFormatters.normalizeMcqOption(null), isNull);
    });

    test('parseMarks extracts positive integer marks with fallback', () {
      expect(AppFormatters.parseMarks(5), 5);
      expect(AppFormatters.parseMarks(2.0), 2);
      expect(AppFormatters.parseMarks(' 4 '), 4);
      expect(AppFormatters.parseMarks(0), 1);
      expect(AppFormatters.parseMarks(-3), 1);
      expect(AppFormatters.parseMarks('bad', fallback: 2), 2);
      expect(AppFormatters.parseMarks(null), 1);
    });

    test('safeDropdownValue returns null when current value is missing', () {
      const valid = ['id-1', 'id-2'];
      expect(AppFormatters.safeDropdownValue('id-1', valid), 'id-1');
      expect(AppFormatters.safeDropdownValue('deleted-id', valid), isNull);
      expect(AppFormatters.safeDropdownValue(null, valid), isNull);
    });

    test('nextOrderNumber returns max + 1 even with gaps', () {
      expect(AppFormatters.nextOrderNumber(const [], 'topic_order'), 1);
      expect(
        AppFormatters.nextOrderNumber(
          const [
            {'topic_order': 1},
            {'topic_order': 4},
            {'topic_order': 2},
          ],
          'topic_order',
        ),
        5,
      );
      expect(
        AppFormatters.nextOrderNumber(
          const [
            {'chapter_number': '3'},
            {'chapter_number': null},
          ],
          'chapter_number',
        ),
        4,
      );
    });

    test('scorePercent computes clamped rounded percentages safely', () {
      expect(AppFormatters.scorePercent(0, 0), 0);
      expect(AppFormatters.scorePercent(3, 4), 75);
      expect(AppFormatters.scorePercent(2, 3), 67);
      expect(AppFormatters.scorePercent(12, 10), 100);
    });

    test('formatFileSize formats bytes, KB and MB cleanly', () {
      expect(AppFormatters.formatFileSize(512), '512 B');
      expect(AppFormatters.formatFileSize(2048), '2 KB');
      expect(AppFormatters.formatFileSize(2621440), '2.5 MB');
      expect(AppFormatters.formatFileSize(-1), '0 B');
    });

    test('formatTestType capitalizes raw type strings', () {
      expect(AppFormatters.formatTestType('practice'), 'Practice');
      expect(AppFormatters.formatTestType('MOCK'), 'Mock');
      expect(AppFormatters.formatTestType(''), 'Practice');
      expect(AppFormatters.formatTestType(null), 'Practice');
    });

    test('avatarInitial prefers primary text then fallback then question mark',
        () {
      expect(AppFormatters.avatarInitial('aditya', 'a@b.com'), 'A');
      expect(AppFormatters.avatarInitial('  ', 'student@b.com'), 'S');
      expect(AppFormatters.avatarInitial('', ''), '?');
    });

    test('friendlyError strips Exception prefix', () {
      expect(
        AppFormatters.friendlyError(Exception('Network timeout')),
        'Network timeout',
      );
      expect(AppFormatters.friendlyError('Plain error'), 'Plain error');
    });
  });

  group('RoleResult & SupabaseConfig', () {
    test('RoleResult flags reflect role and retryability', () {
      const admin = RoleResult(role: 'admin');
      expect(admin.isAdmin, isTrue);
      expect(admin.isStudent, isFalse);
      expect(admin.hasValidRole, isTrue);
      expect(admin.isRetryable, isFalse);

      const student = RoleResult(role: 'student');
      expect(student.isStudent, isTrue);
      expect(student.hasValidRole, isTrue);

      const networkErr = RoleResult(
        error: 'offline',
        errorType: RoleErrorType.network,
      );
      expect(networkErr.hasValidRole, isFalse);
      expect(networkErr.isRetryable, isTrue);

      const inactive = RoleResult(
        error: 'blocked',
        errorType: RoleErrorType.inactive,
      );
      expect(inactive.isRetryable, isFalse);
    });

    test('SupabaseConfig defaults to unconfigured when dart-defines are empty',
        () {
      expect(SupabaseConfig.isConfigured, isFalse);
    });
  });
}
