import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/curriculum/curriculum_repository.dart';
import 'package:shikhar/core/theme/subject_style.dart';
import 'package:shikhar/core/utils/simple_pdf_writer.dart';

void main() {
  group('SimplePdfWriter', () {
    test('builds valid single and multi-page FlateDecode PDF 1.4 documents',
        () {
      // 4x3 semi-transparent blue + solid coral RGBA page
      final p1 = Uint8List(4 * 3 * 4);
      for (var i = 0; i < 4 * 3; i++) {
        p1[i * 4 + 0] = 70;
        p1[i * 4 + 1] = 88;
        p1[i * 4 + 2] = 199;
        p1[i * 4 + 3] = i.isEven ? 255 : 128;
      }
      // 2x4 portrait page
      final p2 = Uint8List.fromList(List<int>.filled(2 * 4 * 4, 240));

      final pdf = SimplePdfWriter.buildFromRgbaPages(
        [
          PdfRasterPage(width: 4, height: 3, rgbaBytes: p1),
          PdfRasterPage(width: 2, height: 4, rgbaBytes: p2),
        ],
        title: 'Trigonometry (Ch 8) \\ Notes',
      );

      final text = latin1.decode(pdf);
      expect(text.startsWith('%PDF-1.4\n'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect(text, contains('/Count 2'));
      expect(text, contains('/Filter /FlateDecode'));
      expect(text, contains('/Title (Trigonometry \\(Ch 8\\) \\\\ Notes)'));
      expect(text, contains('xref\n0 10\n'));
      expect(text, contains('/Size 10'));
    });

    test('rejects empty page lists and mismatched RGBA lengths', () {
      expect(
        () => SimplePdfWriter.buildFromRgbaPages(const []),
        throwsArgumentError,
      );
      expect(
        () => SimplePdfWriter.buildFromRgbaPages([
          PdfRasterPage(
            width: 4,
            height: 4,
            rgbaBytes: Uint8List(10),
          ),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('SubjectStyle', () {
    test('normalises canonical names and aliases accurately', () {
      expect(SubjectStyle.canonicalKey('Mathematics'), 'maths');
      expect(SubjectStyle.canonicalKey('Maths'), 'maths');
      expect(SubjectStyle.canonicalKey('Ganit'), 'maths');
      expect(SubjectStyle.canonicalKey('Science'), 'science');
      expect(SubjectStyle.canonicalKey('Physics'), 'science');
      expect(SubjectStyle.canonicalKey('Social Science (SST)'), 'sst');
      expect(SubjectStyle.canonicalKey('SST'), 'sst');
      expect(SubjectStyle.canonicalKey('History'), 'sst');
      expect(SubjectStyle.canonicalKey('Hindi'), 'hindi');
      expect(SubjectStyle.canonicalKey('हिंदी'), 'hindi');
      expect(SubjectStyle.canonicalKey('English Literature'), 'english');
      expect(SubjectStyle.canonicalKey('Computer Applications'), isNull);
      // NDA context keeps polity/economy/defence out of the school buckets.
      expect(SubjectStyle.canonicalKey('General Knowledge', programme: 'nda'), 'gk');
      expect(SubjectStyle.canonicalKey('Political Science', programme: 'nda'), 'gk');
      expect(SubjectStyle.canonicalKey('Indian Economy', programme: 'nda'), 'gk');
      expect(SubjectStyle.canonicalKey('General Science', programme: 'nda'), 'science');
      expect(SubjectStyle.canonicalKey('Political Science'), 'sst');
    });

    test('assigns distinct accent colours to all 5 core subjects', () {
      final colours = SubjectStyle.coreSubjects.map((s) => s.accent).toSet();
      expect(colours.length, 5);
    });

    test('resolves NDA General Knowledge to its own bundled style', () {
      final gk = SubjectStyle.resolve('gk');
      expect(gk.displayName, 'General Knowledge');
      expect(gk.key, 'gk');
      expect(SubjectStyle.ndaSubjects.map((s) => s.key), contains('gk'));
    });

    test('resolves deterministic fallback style for custom subjects', () {
      final a = SubjectStyle.resolve('Sanskrit');
      final b = SubjectStyle.resolve('Sanskrit');
      expect(a.accent, b.accent);
      expect(a.displayName, 'Sanskrit');
    });
  });

  group('Bundled SHIKHAR Curriculum Packs', () {
    test('pubspec bundles the complete curriculum assets directory', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/curriculum/'));
      // Packs must remain plain, uncompressed JSON (not gzip assets).
      final gz = Directory('assets/curriculum')
          .listSync()
          .where((e) => e.path.toLowerCase().endsWith('.gz'));
      expect(gz, isEmpty);
    });

    test('manifest v2 lists 6 programmes and 29 subject packs', () {
      final manifestFile = File('assets/curriculum/manifest.json');
      expect(manifestFile.existsSync(), isTrue);

      final manifestJson =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      expect(manifestJson['version'], 2);

      final programmes = (manifestJson['programmes'] as List)
          .map(
            (e) => ProgrammeManifestEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      expect(programmes.map((p) => p.key).toList(), [
        'class6',
        'class7',
        'class8',
        'class9',
        'class10',
        'nda',
      ]);
      expect(programmes.map((p) => p.order).toList(), [1, 2, 3, 4, 5, 6]);
      // Programme alias matching powers the student-side programme lock.
      expect(programmes[0].matches('Class 6 (CBSE)'), isTrue);
      expect(programmes[0].matches('class vi'), isTrue);
      expect(programmes[5].matches('NDA (UPSC)'), isTrue);
      expect(programmes[5].matches('upsc nda & na'), isTrue);
      expect(programmes[5].matches('Class 6 (CBSE)'), isFalse);
      expect(programmes[0].matches('Class 10 (CBSE)'), isFalse);

      final entries = (manifestJson['subjects'] as List)
          .map(
            (e) => SubjectManifestEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      expect(entries.length, 29);
      // Keys are unique across ALL programmes (old static asset map broke on this).
      expect(entries.map((e) => e.key).toSet().length, 29);
      // Every entry maps to a known programme and a canonical subject.
      final programmeKeys = programmes.map((p) => p.key).toSet();
      final schoolCanon = {'maths', 'science', 'sst', 'hindi', 'english'};
      for (final e in entries) {
        expect(programmeKeys, contains(e.programme));
        expect(e.canonicalSubject.trim().isNotEmpty, isTrue);
        if (e.programme == 'nda') {
          expect(const ['maths', 'english', 'science', 'gk'],
              contains(e.canonicalSubject));
        } else {
          expect(schoolCanon, contains(e.canonicalSubject));
          // School packs reuse the textbook subject key.
          expect(e.key, '${e.programme}_${e.canonicalSubject}');
        }
      }
      // Programme → subject distribution: 5 school subjects each, 4 NDA.
      for (final p in programmes) {
        final count = entries.where((e) => e.programme == p.key).length;
        expect(count, p.key == 'nda' ? 4 : 5,
            reason: 'Programme ${p.key} entry count mismatch');
      }
    });

    test('all 29 bundled packs parse with exact counts and formats', () {
      final manifestFile = File('assets/curriculum/manifest.json');
      final manifestJson =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      final entries = (manifestJson['subjects'] as List)
          .map(
            (e) => SubjectManifestEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();

      var totalChapters = 0;
      var totalTopics = 0;
      var totalTests = 0;
      var schoolMcqs = 0;
      var schoolWrittens = 0;
      var ndaMcqs = 0;

      for (final entry in entries) {
        final isNda = entry.programme == 'nda';
        final file = File(entry.asset);
        expect(file.existsSync(), isTrue, reason: 'Missing ${entry.asset}');
        final subject = CurriculumSubject.fromJson(
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
        );

        expect(subject.chapters.length, entry.chapterCount);
        expect(subject.totalTopics, entry.topicCount);
        expect(subject.totalTests, entry.testCount);
        expect(subject.totalQuestions, entry.questionCount);

        for (final ch in subject.chapters) {
          expect(ch.topics.length, 5);
          expect(ch.tests.length, 5);
          expect(entry.units, contains(ch.unit));
          for (final t in ch.tests) {
            expect(t.questions.length, 20);
            if (isNda) {
              expect(t.mcqCount, 20,
                  reason: 'NDA tests are 20 UPSC-pattern MCQs');
              expect(t.writtenCount, 0);
            } else {
              expect(t.mcqCount, 10);
              expect(t.writtenCount, 10);
            }
            for (final q in t.questions) {
              expect(q.text.trim().isNotEmpty, isTrue);
              if (q.isMcq) {
                final opts = [q.a, q.b, q.c, q.d]
                    .map((o) => (o ?? '').trim().toLowerCase())
                    .toSet();
                expect(opts.length, 4);
                expect(opts.contains(''), isFalse);
                expect(['a', 'b', 'c', 'd'].contains(q.ans), isTrue);
                if (isNda) {
                  // NDA packs are required to carry explanations.
                  expect((q.model ?? '').trim().length, greaterThanOrEqualTo(10),
                      reason: 'NDA MCQ missing explanation');
                  ndaMcqs++;
                } else {
                  schoolMcqs++;
                }
              } else {
                expect((q.model ?? '').trim().length >= 15, isTrue);
                expect(q.marks, inInclusiveRange(1, 5));
                schoolWrittens++;
              }
            }
          }
        }

        totalChapters += subject.chapters.length;
        totalTopics += subject.totalTopics;
        totalTests += subject.totalTests;
      }

      expect(totalChapters, 404);
      expect(totalTopics, 2020);
      expect(totalTests, 2020);
      expect(schoolMcqs, 17750);
      expect(schoolWrittens, 17750);
      expect(ndaMcqs, 4900);
    });

    test('repository helpers return stable quotes, titles & read times', () {
      final q1 = CurriculumRepository.quoteForToday(DateTime(2026, 12, 7));
      final q2 = CurriculumRepository.quoteForToday(DateTime(2026, 12, 7));
      expect(q1.text, q2.text);
      expect(q1.text.isNotEmpty, isTrue);

      expect(
        CurriculumRepository.normalizeTitle('  Ch 1: Real Numbers! '),
        'ch 1 real numbers',
      );
      expect(CurriculumRepository.estimateReadMinutes(''), 1);
      expect(
        CurriculumRepository.estimateReadMinutes(
          List.filled(320, 'word').join(' '),
        ),
        2,
      );
    });
  });
}
