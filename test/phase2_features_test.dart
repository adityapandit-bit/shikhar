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
    });

    test('assigns distinct accent colours to all 5 core subjects', () {
      final colours = SubjectStyle.coreSubjects.map((s) => s.accent).toSet();
      expect(colours.length, 5);
    });

    test('resolves deterministic fallback style for custom subjects', () {
      final a = SubjectStyle.resolve('Sanskrit');
      final b = SubjectStyle.resolve('Sanskrit');
      expect(a.accent, b.accent);
      expect(a.displayName, 'Sanskrit');
    });
  });

  group('Bundled CBSE Class 10 Curriculum Pack', () {
    test('manifest and all 5 subject JSON assets parse with full counts', () {
      final manifestFile = File('assets/curriculum/manifest.json');
      expect(manifestFile.existsSync(), isTrue);

      final manifestJson =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      final entries = (manifestJson['subjects'] as List)
          .map(
            (e) => SubjectManifestEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();

      expect(entries.map((e) => e.key).toList(), [
        'maths',
        'science',
        'sst',
        'hindi',
        'english',
      ]);

      var totalChapters = 0;
      var totalTopics = 0;
      var totalTests = 0;
      var totalMcqs = 0;
      var totalWrittens = 0;

      for (final entry in entries) {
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
          for (final t in ch.tests) {
            expect(t.questions.length, 20);
            expect(t.mcqCount, 10);
            expect(t.writtenCount, 10);
            for (final q in t.questions) {
              expect(q.text.trim().isNotEmpty, isTrue);
              if (q.isMcq) {
                final opts = [q.a, q.b, q.c, q.d]
                    .map((o) => (o ?? '').trim().toLowerCase())
                    .toSet();
                expect(opts.length, 4);
                expect(opts.contains(''), isFalse);
                expect(['a', 'b', 'c', 'd'].contains(q.ans), isTrue);
                totalMcqs++;
              } else {
                expect((q.model ?? '').trim().length >= 15, isTrue);
                expect(q.marks, inInclusiveRange(1, 5));
                totalWrittens++;
              }
            }
          }
        }

        totalChapters += subject.chapters.length;
        totalTopics += subject.totalTopics;
        totalTests += subject.totalTests;
      }

      expect(totalChapters, 81);
      expect(totalTopics, 405);
      expect(totalTests, 405);
      expect(totalMcqs, 4050);
      expect(totalWrittens, 4050);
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
