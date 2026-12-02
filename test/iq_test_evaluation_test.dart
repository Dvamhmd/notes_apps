import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/data/iq_questions_data.dart';
import 'package:notes_app/models/iq_test_model.dart';
import 'package:notes_app/services/iq_service.dart';

void main() {
  group('IqService & Psychometric Standard Tests (CAT 40-Item + IRT 3PL)', () {
    late IqService service;
    late List<IqQuestion> questions;
    late List<IqQuestion> fullPool;

    setUp(() {
      service = IqService();
      questions = IqQuestionsData.getQuestions();
      fullPool = IqQuestionsData.getAllQuestionsPool();
    });

    test('Bank 100 soal valid secara struktural, visual, dan kategori seimbang (20 per kategori)', () {
      expect(fullPool.length, equals(100));

      final catCounts = <IqCategory, int>{};
      for (final q in fullPool) {
        catCounts[q.category] = (catCounts[q.category] ?? 0) + 1;
        expect(q.options.length, equals(5), reason: 'Soal ${q.id} harus memiliki 5 opsi');
        expect(q.correctOptionIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation.isNotEmpty, isTrue);
        if (q.optionVisuals != null) {
          expect(
            q.optionVisuals!.length,
            equals(q.options.length),
            reason: 'optionVisuals pada ${q.id} harus sama panjang dengan options',
          );
        }
      }

      for (final cat in IqCategory.values) {
        expect(catCounts[cat], equals(20));
      }
    });

    test('Set tes teracak tersusun progresif (Mudah -> Sulit) dan opsi teracak seimbang', () {
      final testSet = IqQuestionsData.getRandomizedTestSet();
      expect(testSet.length, equals(25));

      final catCounts = <IqCategory, int>{};
      for (int i = 0; i < testSet.length; i++) {
        final q = testSet[i];
        catCounts[q.category] = (catCounts[q.category] ?? 0) + 1;
        expect(q.correctOptionIndex, inInclusiveRange(0, q.options.length - 1));
        if (i > 0) {
          expect(
            q.difficulty,
            greaterThanOrEqualTo(testSet[i - 1].difficulty),
          );
        }
      }

      for (final cat in IqCategory.values) {
        expect(catCounts[cat], equals(5));
      }
    });

    test('Simulasi CAT 40-soal adaptif mencapai SEM <= 4 poin IQ dan Reliabilitas >= 90% pada kemampuan rata-rata', () {
      final asked = <IqQuestion>[];
      final userAnswers = <String, int>{};
      final rng = Random(42);

      for (int step = 0; step < IqService.adaptiveTestLength; step++) {
        final next = service.selectNextAdaptiveQuestion(
          pool: fullPool,
          askedQuestions: asked,
          userAnswers: userAnswers,
          random: rng,
        );
        expect(next, isNotNull);
        asked.add(next!);

        // Simulasikan responden berkemampuan rata-rata (theta = 0.0)
        // Menjawab benar bila b <= 0.15 atau bergantian untuk b sekitar 0
        final isCorrect = next.effectiveIrtB <= 0.10 ||
            (next.effectiveIrtB <= 0.70 && step.isEven);
        userAnswers[next.id] = isCorrect
            ? next.correctOptionIndex
            : (next.correctOptionIndex + 1) % next.options.length;
      }

      expect(asked.length, equals(40));
      // Pastikan keseimbangan konten CAT: tepat 8 soal per kategori
      final catCounts = <IqCategory, int>{};
      for (final q in asked) {
        catCounts[q.category] = (catCounts[q.category] ?? 0) + 1;
      }
      for (final cat in IqCategory.values) {
        expect(catCounts[cat], equals(8));
      }

      final result = service.calculateResult(
        questions: asked,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 1100,
        isAdaptiveCat: true,
      );

      expect(result.iqScore, inInclusiveRange(93, 112));
      expect(result.standardError, lessThanOrEqualTo(4));
      expect(result.reliabilityIndex, greaterThanOrEqualTo(90.0));
    });

    test('Simulasi CAT 40-soal untuk kemampuan sangat tinggi (IQ >= 140) mempertahankan SEM <= 4 dan Reliabilitas >= 90%', () {
      final asked = <IqQuestion>[];
      final userAnswers = <String, int>{};
      final rng = Random(7);

      for (int step = 0; step < IqService.adaptiveTestLength; step++) {
        final next = service.selectNextAdaptiveQuestion(
          pool: fullPool,
          askedQuestions: asked,
          userAnswers: userAnswers,
          random: rng,
        );
        expect(next, isNotNull);
        asked.add(next!);
        userAnswers[next.id] = next.correctOptionIndex;
      }

      final result = service.calculateResult(
        questions: asked,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 900,
        isAdaptiveCat: true,
      );

      expect(result.correctCount, equals(40));
      expect(result.iqScore, greaterThanOrEqualTo(140));
      expect(result.standardError, lessThanOrEqualTo(4));
      expect(result.reliabilityIndex, greaterThanOrEqualTo(90.0));
      expect(result.classification.rankBadge, contains('Sangat Superior'));
    });

    test('Jawaban sempurna 25 soal menghasilkan skor Sangat Superior (IQ >= 140)', () {
      final userAnswers = <String, int>{};
      for (final q in questions) {
        userAnswers[q.id] = q.correctOptionIndex;
      }

      final result = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 600,
      );

      expect(result.correctCount, equals(25));
      expect(result.iqScore, greaterThanOrEqualTo(140));
      expect(result.classification.rankBadge, contains('Sangat Superior'));
      expect(result.standardError, inInclusiveRange(3, 12));
      expect(result.personFitIndex, greaterThanOrEqualTo(0.85));
    });

    test('Jawaban rata-rata (52% benar proporsional) menghasilkan skor IQ normal (~100)', () {
      final userAnswers = <String, int>{};
      for (var i = 0; i < questions.length; i++) {
        final q = questions[i];
        if (i % 2 == 0) {
          userAnswers[q.id] = q.correctOptionIndex;
        } else {
          userAnswers[q.id] = (q.correctOptionIndex + 1) % q.options.length;
        }
      }

      final result = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 900,
      );

      expect(result.iqScore, inInclusiveRange(95, 110));
      expect(result.classification.label, contains('Rata-rata'));
    });

    test('Tebakan acak (20% benar) dan rapid guessing terdeteksi dan terkoreksi (IQ < 90)', () {
      final userAnswers = <String, int>{};
      final rapidTimes = <String, int>{};
      for (var i = 0; i < questions.length; i++) {
        final q = questions[i];
        rapidTimes[q.id] = 1; // 1 detik per soal (rapid guessing)
        if (i % 5 == 0) {
          userAnswers[q.id] = q.correctOptionIndex;
        } else {
          userAnswers[q.id] = (q.correctOptionIndex + 1) % q.options.length;
        }
      }

      final result = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 25,
        itemResponseTimesSec: rapidTimes,
      );

      expect(result.correctCount, equals(5));
      expect(result.iqScore, lessThan(90));
      expect(result.personFitIndex, lessThan(0.80));
    });

    test('Jawaban kosong / salah semua menghasilkan skor batas bawah (IQ 70)', () {
      final result = service.calculateResult(
        questions: questions,
        userAnswers: const {},
        flaggedQuestions: const {},
        durationSeconds: 1500,
      );

      expect(result.correctCount, equals(0));
      expect(result.unansweredCount, equals(25));
      expect(result.iqScore, equals(70));
    });

    test('Kalibrasi usia normatif memberi kompensasi positif bagi remaja awal & senior', () {
      final userAnswers = <String, int>{};
      for (var i = 0; i < questions.length; i++) {
        final q = questions[i];
        userAnswers[q.id] = i < 15
            ? q.correctOptionIndex
            : (q.correctOptionIndex + 1) % q.options.length;
      }

      final adultResult = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 900,
        ageGroup: AgeGroup.age22to35,
      );
      final juniorResult = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 900,
        ageGroup: AgeGroup.under16,
      );
      final seniorResult = service.calculateResult(
        questions: questions,
        userAnswers: userAnswers,
        flaggedQuestions: const {},
        durationSeconds: 900,
        ageGroup: AgeGroup.above50,
      );

      expect(juniorResult.iqScore, greaterThanOrEqualTo(adultResult.iqScore));
      expect(seniorResult.iqScore, greaterThanOrEqualTo(adultResult.iqScore));
    });

    test('Person-Fit mendeteksi pola jawaban terbalik (gagal soal mudah, benar soal sulit)', () {
      final consistentAns = <String, int>{};
      final erraticAns = <String, int>{};

      for (final q in questions) {
        final wrong = (q.correctOptionIndex + 1) % q.options.length;
        consistentAns[q.id] = q.difficulty == 1 ? q.correctOptionIndex : wrong;
        erraticAns[q.id] = q.difficulty == 3 ? q.correctOptionIndex : wrong;
      }

      final consistentRes = service.calculateResult(
        questions: questions,
        userAnswers: consistentAns,
        flaggedQuestions: const {},
        durationSeconds: 900,
      );
      final erraticRes = service.calculateResult(
        questions: questions,
        userAnswers: erraticAns,
        flaggedQuestions: const {},
        durationSeconds: 900,
      );

      expect(erraticRes.personFitIndex, lessThan(consistentRes.personFitIndex));
    });
  });
}
