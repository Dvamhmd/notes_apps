import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../data/iq_questions_data.dart';
import '../models/iq_test_model.dart';

class IqService {
  static const String _historyKey = 'user_iq_test_history_v2';
  static const double _priorSigma = 1.15;
  static const int adaptiveTestLength = 40; // 8 soal adaptif per kategori
  final _uuid = const Uuid();

  /// Memilih soal berikutnya secara adaptif (Computerized Adaptive Testing / CAT)
  /// menggunakan kriteria Maximum Fisher Information (MFI) pada kemampuan theta terkini
  /// sambil menjaga keseimbangan 5 kategori kognitif dan kontrol eksposur acak (top-2).
  IqQuestion? selectNextAdaptiveQuestion({
    required List<IqQuestion> pool,
    required List<IqQuestion> askedQuestions,
    required Map<String, int> userAnswers,
    Random? random,
  }) {
    final rng = random ?? Random();
    final askedIds = askedQuestions.map((q) => q.id).toSet();
    final remaining = pool.where((q) => !askedIds.contains(q.id)).toList();
    if (remaining.isEmpty) return null;

    // Item pembuka (warm-up): pilih item mudah-sedang dekat b = -0.5 secara acak
    if (askedQuestions.isEmpty) {
      final starters = remaining
          .where((q) => q.effectiveIrtB >= -0.95 && q.effectiveIrtB <= 0.0)
          .toList();
      final candidatePool = starters.isNotEmpty ? starters : remaining;
      final chosen = candidatePool[rng.nextInt(candidatePool.length)];
      return IqQuestionsData.shuffleQuestionOptions(chosen, rng);
    }

    // 1. Estimasi kemampuan laten terkini (theta_hat) dari item yang sudah dijawab
    final answeredItems = <IqQuestion>[];
    final responses = <bool>[];
    for (final q in askedQuestions) {
      final ans = userAnswers[q.id];
      if (ans != null && ans != -1) {
        answeredItems.add(q);
        responses.add(ans == q.correctOptionIndex);
      }
    }

    final double currentTheta = answeredItems.isEmpty
        ? 0.0
        : _estimateThetaMap(answeredItems, responses);

    // 2. Keseimbangan konten (Content Balancing): prioritaskan kategori yang paling sedikit muncul
    final catCounts = <IqCategory, int>{
      for (final c in IqCategory.values) c: 0,
    };
    for (final q in askedQuestions) {
      catCounts[q.category] = (catCounts[q.category] ?? 0) + 1;
    }

    final availableCats = remaining.map((q) => q.category).toSet();
    int minCount = 1 << 30;
    for (final c in availableCats) {
      if ((catCounts[c] ?? 0) < minCount) {
        minCount = catCounts[c] ?? 0;
      }
    }

    final balancedCandidates = remaining
        .where((q) => (catCounts[q.category] ?? 0) == minCount)
        .toList();
    final candidates =
        balancedCandidates.isNotEmpty ? balancedCandidates : remaining;

    // 3. Hitung Fisher Information I_i(theta) untuk setiap kandidat
    candidates.sort((a, b) {
      final infoA = _itemFisherInfo(currentTheta, a);
      final infoB = _itemFisherInfo(currentTheta, b);
      return infoB.compareTo(infoA);
    });

    // Kontrol eksposur ringan (Randomesque top-2 jika random diberikan; top-1 jika deterministik)
    final topK = random == null ? 1 : min(2, candidates.length);
    final chosen = candidates[rng.nextInt(topK)];
    return IqQuestionsData.shuffleQuestionOptions(chosen, rng);
  }

  /// Menghitung skor IQ menggunakan model psikometri 3-Parameter Logistic (3PL)
  /// Item Response Theory (IRT) dengan estimasi Maximum A Posteriori (MAP):
  /// - Mendukung mode CAT adaptif (40 soal) maupun mode statis
  /// - Memperhitungkan daya beda item (a), tingkat kesulitan (b), dan peluang tebakan (c)
  /// - Evaluasi konsistensi pola jawaban (Person-Fit lz + Guttman Pair-Inversion)
  /// - Deteksi tebakan sangat cepat per butir (rapid guessing < 2.5 detik)
  /// - Kalibrasi usia normatif dalam ruang theta -> skala Wechsler (Mean = 100, SD = 15)
  IqTestResult calculateResult({
    required List<IqQuestion> questions,
    required Map<String, int> userAnswers,
    required Map<String, bool> flaggedQuestions,
    required int durationSeconds,
    AgeGroup ageGroup = AgeGroup.age22to35,
    bool isAdaptiveCat = false,
    Map<String, int>? itemResponseTimesSec,
  }) {
    int correctCount = 0;
    int wrongCount = 0;
    int unansweredCount = 0;

    double earnedWeightedScore = 0.0;
    double maxWeightedScore = 0.0;

    final Map<IqCategory, double> categoryEarned = {};
    final Map<IqCategory, double> categoryMax = {};

    for (final cat in IqCategory.values) {
      categoryEarned[cat] = 0.0;
      categoryMax[cat] = 0.0;
    }

    final List<bool> itemResponses = [];
    int rapidGuesses = 0;

    for (final q in questions) {
      final weight = q.difficulty == 1
          ? 1.0
          : q.difficulty == 2
              ? 1.6
              : 2.3;

      maxWeightedScore += weight;
      categoryMax[q.category] = (categoryMax[q.category] ?? 0.0) + weight;

      final chosen = userAnswers[q.id];
      if (chosen == null || chosen == -1) {
        unansweredCount++;
        itemResponses.add(false);
      } else if (chosen == q.correctOptionIndex) {
        correctCount++;
        earnedWeightedScore += weight;
        categoryEarned[q.category] =
            (categoryEarned[q.category] ?? 0.0) + weight;
        itemResponses.add(true);
      } else {
        wrongCount++;
        itemResponses.add(false);
      }

      if (itemResponseTimesSec != null) {
        final t = itemResponseTimesSec[q.id];
        if (t != null && t <= 2 && chosen != null && chosen != -1) {
          rapidGuesses++;
        }
      }
    }

    // Persentase per kategori kognitif (0.0 - 100.0)
    final Map<String, double> categoryPercentages = {};
    for (final cat in IqCategory.values) {
      final maxVal = categoryMax[cat] ?? 0.0;
      final earnedVal = categoryEarned[cat] ?? 0.0;
      categoryPercentages[cat.name] =
          maxVal > 0 ? (earnedVal / maxVal) * 100.0 : 0.0;
    }

    final double rawRatio =
        maxWeightedScore > 0 ? earnedWeightedScore / maxWeightedScore : 0.0;
    final questionIds = questions.map((q) => q.id).toList();

    // Jika tidak ada jawaban benar sama sekali, tetapkan batas bawah (IQ 70)
    if (questions.isEmpty || correctCount == 0) {
      return IqTestResult(
        id: _uuid.v4(),
        completedAt: DateTime.now(),
        ageGroup: ageGroup,
        totalQuestions: questions.length,
        correctCount: correctCount,
        wrongCount: wrongCount,
        unansweredCount: unansweredCount,
        iqScore: 70,
        durationSeconds: durationSeconds,
        userAnswers: userAnswers,
        flaggedQuestions: flaggedQuestions,
        categoryPercentages: categoryPercentages,
        speedAccuracyIndex: 0.0,
        standardError: 7,
        personFitIndex: 1.0,
        thetaEstimate: -2.0,
        reliabilityIndex: 78.0,
        isAdaptiveCat: isAdaptiveCat,
        questionIds: questionIds,
      );
    }

    // 1. Estimasi Theta (MAP) melalui grid search halus pada rentang [-2.6, +2.8]
    final double bestTheta = _estimateThetaMap(questions, itemResponses);

    // 2. Hitung Person-Fit (lz + Guttman) & Fisher Test Information (SEM)
    const double priorVar = _priorSigma * _priorSigma;
    double obsLogLik = 0.0;
    double expLogLik = 0.0;
    double varLogLik = 0.0;
    double testInfo = 1.0 / priorVar;

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final p = _irt3plProb(bestTheta, q);
      final qProb = 1.0 - p;
      final u = itemResponses[i];

      obsLogLik += u ? log(p) : log(qProb);
      expLogLik += p * log(p) + qProb * log(qProb);
      final logitRatio = log(p / qProb);
      varLogLik += p * qProb * logitRatio * logitRatio;

      testInfo += _itemFisherInfo(bestTheta, q);
    }

    double lzFit = 1.0;
    if (varLogLik > 1e-6) {
      final double lz = (obsLogLik - expLogLik) / sqrt(varLogLik);
      lzFit = ((lz + 3.0) / 2.2).clamp(0.25, 1.0);
    }

    int totalOrderedPairs = 0;
    int guttmanInversions = 0;
    for (int i = 0; i < questions.length; i++) {
      for (int j = 0; j < questions.length; j++) {
        if (questions[i].effectiveIrtB + 0.5 <= questions[j].effectiveIrtB) {
          totalOrderedPairs++;
          if (!itemResponses[i] && itemResponses[j]) {
            guttmanInversions++;
          }
        }
      }
    }
    final double guttmanFit = totalOrderedPairs > 0
        ? (1.0 - (guttmanInversions / totalOrderedPairs)).clamp(0.0, 1.0)
        : 1.0;

    final double rapidPenalty =
        questions.isNotEmpty ? (rapidGuesses / questions.length) * 0.45 : 0.0;

    final double personFitIndex =
        (((0.65 * guttmanFit) + (0.35 * lzFit)) - rapidPenalty)
            .clamp(0.25, 1.0);

    // Penyusutan Bayesian ringan jika pola jawaban sangat inkonsisten
    double adjustedTheta = bestTheta;
    if (personFitIndex < 0.65 && adjustedTheta > 0) {
      adjustedTheta *= (0.75 + 0.25 * (personFitIndex / 0.65));
    }

    // 3. Indeks Efisiensi Kecepatan & Ketelitian (Speed-Accuracy Index)
    // Batas waktu: 1800 detik (30 menit) untuk 40 soal, 1500 detik untuk 25 soal.
    final int maxDuration = questions.length >= 35 ? 1800 : 1500;
    final int minReasonableDuration = questions.length >= 35 ? 360 : 240;
    double speedAccuracyIndex = rawRatio * 70.0;
    double speedThetaDelta = 0.0;

    if (durationSeconds > 0) {
      final double span = (maxDuration * 0.80);
      final double speedRatio =
          (maxDuration - durationSeconds).clamp(0, span) / span;
      speedAccuracyIndex = (rawRatio * 70.0) + (speedRatio * 30.0);

      if (rawRatio >= 0.70 &&
          personFitIndex >= 0.70 &&
          durationSeconds >= minReasonableDuration &&
          rapidGuesses <= 2) {
        speedThetaDelta = speedRatio * 0.24; // Maksimal ~+3.6 poin IQ
      }
    }

    // 4. Kalibrasi Usia Normatif & Konversi ke Skala Deviasi Baku (Mean = 100, SD = 15)
    final double finalTheta =
        adjustedTheta + ageGroup.ageThetaOffset + speedThetaDelta;
    final int calculatedIq =
        (100.0 + 15.0 * finalTheta).round().clamp(70, 150);

    // 5. Standard Error of Measurement (SEM) & Reliabilitas Internal Model IRT
    final double seTheta = 1.0 / sqrt(max(testInfo, 1.0));
    final double rawSemIq = 15.0 * seTheta;
    final int extraUncertainty = personFitIndex < 0.70 ? 2 : 0;
    final int standardError =
        (rawSemIq.round() + extraUncertainty).clamp(3, 12);
    final double reliabilityIndex =
        ((1.0 - (rawSemIq * rawSemIq) / 225.0) * 100.0).clamp(50.0, 99.0);

    return IqTestResult(
      id: _uuid.v4(),
      completedAt: DateTime.now(),
      ageGroup: ageGroup,
      totalQuestions: questions.length,
      correctCount: correctCount,
      wrongCount: wrongCount,
      unansweredCount: unansweredCount,
      iqScore: calculatedIq,
      durationSeconds: durationSeconds,
      userAnswers: userAnswers,
      flaggedQuestions: flaggedQuestions,
      categoryPercentages: categoryPercentages,
      speedAccuracyIndex: speedAccuracyIndex.clamp(0.0, 100.0),
      standardError: standardError,
      personFitIndex: double.parse(personFitIndex.toStringAsFixed(2)),
      thetaEstimate: double.parse(finalTheta.toStringAsFixed(2)),
      reliabilityIndex: double.parse(reliabilityIndex.toStringAsFixed(1)),
      isAdaptiveCat: isAdaptiveCat,
      questionIds: questionIds,
    );
  }

  double _estimateThetaMap(List<IqQuestion> questions, List<bool> responses) {
    double bestTheta = 0.0;
    double bestLogPost = double.negativeInfinity;
    const double priorVar = _priorSigma * _priorSigma;

    for (int step = -260; step <= 280; step++) {
      final double theta = step * 0.01;
      double logLikelihood = -(theta * theta) / (2.0 * priorVar);

      for (int i = 0; i < questions.length; i++) {
        final p = _irt3plProb(theta, questions[i]);
        logLikelihood += responses[i] ? log(p) : log(1.0 - p);
      }

      if (logLikelihood > bestLogPost) {
        bestLogPost = logLikelihood;
        bestTheta = theta;
      }
    }
    return bestTheta;
  }

  double _guessingParam(IqQuestion q) {
    final len = q.options.length;
    return len >= 2 ? (1.0 / len).clamp(0.10, 0.35) : 0.20;
  }

  /// Daya beda efektif untuk butir Raven/CFIT terkalibrasi (faktor konversi 1.702 logit->normal ogive)
  double _effectiveSlope(IqQuestion q) => q.effectiveIrtA * 1.18;

  double _irt3plProb(double theta, IqQuestion q) {
    final a = _effectiveSlope(q);
    final b = q.effectiveIrtB + 0.25;
    final c = _guessingParam(q);
    final expTerm = exp((-a * (theta - b)).clamp(-20.0, 20.0));
    final p = c + (1.0 - c) / (1.0 + expTerm);
    return p.clamp(1e-6, 1.0 - 1e-6);
  }

  double _itemFisherInfo(double theta, IqQuestion q) {
    final a = _effectiveSlope(q);
    final c = _guessingParam(q);
    final p = _irt3plProb(theta, q);
    final qProb = 1.0 - p;
    final pStarDiff = p - c;
    if (pStarDiff <= 0 || p <= 0) return 0.0;
    return (a * a) *
        (pStarDiff * pStarDiff) /
        ((1.0 - c) * (1.0 - c)) *
        (qProb / p);
  }

  /// Mengambil riwayat tes yang tersimpan
  Future<List<IqTestResult>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_historyKey) ?? [];
    final List<IqTestResult> results = [];

    for (final item in rawList) {
      try {
        final json = jsonDecode(item) as Map<String, dynamic>;
        results.add(IqTestResult.fromJson(json));
      } catch (e) {
        // Abaikan item yang tidak valid
      }
    }

    // Urutkan dari yang terbaru
    results.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return results;
  }

  /// Menyimpan hasil tes ke penyimpanan lokal
  Future<void> saveResult(IqTestResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final currentHistory = await getHistory();
    currentHistory.insert(0, result);

    // Batasi riwayat maksimum 20 tes terakhir
    final limited = currentHistory.take(20).toList();
    final stringList = limited.map((r) => jsonEncode(r.toJson())).toList();
    await prefs.setStringList(_historyKey, stringList);
  }

  /// Menghapus satu riwayat tes berdasarkan ID
  Future<void> deleteResult(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final currentHistory = await getHistory();
    currentHistory.removeWhere((r) => r.id == id);
    final stringList = currentHistory.map((r) => jsonEncode(r.toJson())).toList();
    await prefs.setStringList(_historyKey, stringList);
  }

  /// Menghapus seluruh riwayat tes IQ
  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  /// Mendapatkan skor tertinggi dari riwayat
  Future<int?> getBestScore() async {
    final history = await getHistory();
    if (history.isEmpty) return null;
    int best = 0;
    for (final r in history) {
      if (r.iqScore > best) best = r.iqScore;
    }
    return best;
  }
}
