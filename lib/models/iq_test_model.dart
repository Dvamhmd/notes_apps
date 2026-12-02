import 'package:flutter/material.dart';

enum AgeGroup {
  under16,
  age16to21,
  age22to35,
  age36to50,
  above50,
}

extension AgeGroupExtension on AgeGroup {
  String get label {
    switch (this) {
      case AgeGroup.under16:
        return 'Di Bawah 16 Tahun (Remaja Awal)';
      case AgeGroup.age16to21:
        return '16 – 21 Tahun (Pelajar / Mahasiswa)';
      case AgeGroup.age22to35:
        return '22 – 35 Tahun (Dewasa Muda / Produktif)';
      case AgeGroup.age36to50:
        return '36 – 50 Tahun (Dewasa Matang)';
      case AgeGroup.above50:
        return 'Di Atas 50 Tahun (Senior)';
    }
  }

  String get shortLabel {
    switch (this) {
      case AgeGroup.under16:
        return '< 16 thn';
      case AgeGroup.age16to21:
        return '16-21 thn';
      case AgeGroup.age22to35:
        return '22-35 thn';
      case AgeGroup.age36to50:
        return '36-50 thn';
      case AgeGroup.above50:
        return '> 50 thn';
    }
  }

  // Offset kalibrasi norma psikometri per kelompok usia dalam satuan Standar Deviasi (theta).
  // Berdasarkan kurva perkembangan fluid intelligence (WAIS/Raven/CFIT): untuk skor mentah
  // yang sama, kelompok usia remaja awal dan senior mendapat kompensasi positif terhadap norma
  // dewasa muda karena IQ selalu membandingkan individu dengan kelompok sebayanya.
  double get ageThetaOffset {
    switch (this) {
      case AgeGroup.under16:
        return 0.25; // Remaja awal: +3.75 poin IQ normatif dibanding dewasa muda
      case AgeGroup.age16to21:
        return 0.00; // Kelompok referensi puncak kecepatan belajar
      case AgeGroup.age22to35:
        return 0.00; // Kelompok referensi puncak stabilitas analitis
      case AgeGroup.age36to50:
        return 0.10; // Kompensasi ringan kecepatan pemrosesan fluida
      case AgeGroup.above50:
        return 0.30; // Senior: kompensasi kecepatan reaksi & pemrosesan visual alami
    }
  }

  // Dipertahankan untuk kompatibilitas API lama; gunakan ageThetaOffset untuk kalkulasi IRT.
  double get normFactor {
    switch (this) {
      case AgeGroup.under16:
        return 1.05;
      case AgeGroup.age16to21:
        return 1.00;
      case AgeGroup.age22to35:
        return 1.00;
      case AgeGroup.age36to50:
        return 1.02;
      case AgeGroup.above50:
        return 1.06;
    }
  }
}

enum IqCategory {
  fluidLogic,        // Matriks Pola Abstrak (Raven's Progressive Matrices)
  spatialVisual,     // Persepsi & Transformasi Spasial 2D/3D
  patternSeries,     // Deret Transformasi Visual (CFIT Series)
  relationalAnalogy, // Klasifikasi & Topologi Figur (CFIT Classification & Conditions)
  problemDeduction,  // Ekuivalensi Simbolik & Deduksi Logika (Figure Weights & Syllogism)
}

extension IqCategoryExtension on IqCategory {
  String get title {
    switch (this) {
      case IqCategory.fluidLogic:
        return 'Matriks Pola Abstrak (Raven)';
      case IqCategory.spatialVisual:
        return 'Persepsi & Rotasi Spasial';
      case IqCategory.patternSeries:
        return 'Deret Transformasi Visual';
      case IqCategory.relationalAnalogy:
        return 'Klasifikasi & Topologi Figur';
      case IqCategory.problemDeduction:
        return 'Deduksi & Ekuivalensi Logis';
    }
  }

  String get shortTitle {
    switch (this) {
      case IqCategory.fluidLogic:
        return 'Matriks';
      case IqCategory.spatialVisual:
        return 'Spasial';
      case IqCategory.patternSeries:
        return 'Deret Visual';
      case IqCategory.relationalAnalogy:
        return 'Klasifikasi';
      case IqCategory.problemDeduction:
        return 'Deduksi';
    }
  }

  IconData get icon {
    switch (this) {
      case IqCategory.fluidLogic:
        return Icons.grid_view_rounded;
      case IqCategory.spatialVisual:
        return Icons.view_in_ar_rounded;
      case IqCategory.patternSeries:
        return Icons.auto_graph_rounded;
      case IqCategory.relationalAnalogy:
        return Icons.join_inner_rounded;
      case IqCategory.problemDeduction:
        return Icons.balance_rounded;
    }
  }

  Color get color {
    switch (this) {
      case IqCategory.fluidLogic:
        return const Color(0xFF6366F1); // Indigo
      case IqCategory.spatialVisual:
        return const Color(0xFFF59E0B); // Amber
      case IqCategory.patternSeries:
        return const Color(0xFF10B981); // Emerald
      case IqCategory.relationalAnalogy:
        return const Color(0xFF3B82F6); // Blue
      case IqCategory.problemDeduction:
        return const Color(0xFFEC4899); // Pink
    }
  }

  String get description {
    switch (this) {
      case IqCategory.fluidLogic:
        return 'Penalaran induktif murni (Fluid Intelligence / Gf) lewat matriks visual 2×2 dan 3×3 tanpa kata atau hafalan rumus.';
      case IqCategory.spatialVisual:
        return 'Kemampuan memanipulasi objek 2D/3D secara mental: rotasi, refleksi, lipatan simetris, jaring kubus, dan susunan balok.';
      case IqCategory.patternSeries:
        return 'Ketajaman membaca progresi perubahan bentuk, rotasi, arsiran, dan posisi elemen secara berurutan (CFIT Series).';
      case IqCategory.relationalAnalogy:
        return 'Mengidentifikasi anomali struktur visual (Odd-One-Out) dan kondisi topologi irisan kurva tanpa bahasa (CFIT Classification & Conditions).';
      case IqCategory.problemDeduction:
        return 'Penalaran ekuivalensi simbolik (Figure Weights), eliminasi kondisi, dan silogisme logis murni bebas pengetahuan umum.';
    }
  }
}

enum DiagramType {
  none,
  ravenMatrix3x3,
  ravenMatrix2x2,
  shapeSequenceVisual,
  visualClassification,
  topologyCondition,
  figureWeights,
  gridRotationVisual,
  scaleBalanceVisual,
  diceNetVisual,
  geometricCountVisual,
  paperFoldVisual,
  gearRotationVisual,
  vennLogicVisual,
}

class IqQuestion {
  final String id;
  final IqCategory category;
  final String questionText;
  final DiagramType diagramType;
  final Map<String, dynamic>? diagramData;
  final List<String> options;
  final List<Map<String, dynamic>>? optionVisuals;
  final int correctOptionIndex;
  final String explanation;
  final int difficulty; // 1: Easy, 2: Medium, 3: Hard
  final double? irtDifficulty; // Parameter b dalam IRT (logit)
  final double? irtDiscrimination; // Parameter a dalam IRT

  const IqQuestion({
    required this.id,
    required this.category,
    required this.questionText,
    this.diagramType = DiagramType.none,
    this.diagramData,
    required this.options,
    this.optionVisuals,
    required this.correctOptionIndex,
    required this.explanation,
    this.difficulty = 2,
    this.irtDifficulty,
    this.irtDiscrimination,
  });

  double get effectiveIrtB {
    if (irtDifficulty != null) return irtDifficulty!;
    switch (difficulty) {
      case 1:
        return -0.65;
      case 3:
        return 1.45;
      default:
        return 0.45;
    }
  }

  double get effectiveIrtA {
    if (irtDiscrimination != null) return irtDiscrimination!;
    switch (difficulty) {
      case 1:
        return 1.15;
      case 3:
        return 1.50;
      default:
        return 1.30;
    }
  }

  IqQuestion copyWith({
    List<String>? options,
    List<Map<String, dynamic>>? optionVisuals,
    int? correctOptionIndex,
  }) {
    return IqQuestion(
      id: id,
      category: category,
      questionText: questionText,
      diagramType: diagramType,
      diagramData: diagramData,
      options: options ?? this.options,
      optionVisuals: optionVisuals ?? this.optionVisuals,
      correctOptionIndex: correctOptionIndex ?? this.correctOptionIndex,
      explanation: explanation,
      difficulty: difficulty,
      irtDifficulty: irtDifficulty,
      irtDiscrimination: irtDiscrimination,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'questionText': questionText,
        'diagramType': diagramType.name,
        'diagramData': diagramData,
        'options': options,
        'optionVisuals': optionVisuals,
        'correctOptionIndex': correctOptionIndex,
        'explanation': explanation,
        'difficulty': difficulty,
        'irtDifficulty': irtDifficulty,
        'irtDiscrimination': irtDiscrimination,
      };

  factory IqQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptVisuals = json['optionVisuals'] as List?;
    return IqQuestion(
      id: json['id'] as String,
      category: IqCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => IqCategory.fluidLogic,
      ),
      questionText: json['questionText'] as String,
      diagramType: DiagramType.values.firstWhere(
        (d) => d.name == json['diagramType'],
        orElse: () => DiagramType.none,
      ),
      diagramData: json['diagramData'] as Map<String, dynamic>?,
      options: List<String>.from(json['options'] as List),
      optionVisuals: rawOptVisuals
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      correctOptionIndex: json['correctOptionIndex'] as int,
      explanation: json['explanation'] as String,
      difficulty: json['difficulty'] as int? ?? 2,
      irtDifficulty: (json['irtDifficulty'] as num?)?.toDouble(),
      irtDiscrimination: (json['irtDiscrimination'] as num?)?.toDouble(),
    );
  }
}

class IqClassification {
  final String label;
  final String description;
  final Color color;
  final String percentileText;
  final String rankBadge;

  const IqClassification({
    required this.label,
    required this.description,
    required this.color,
    required this.percentileText,
    required this.rankBadge,
  });

  static IqClassification fromScore(int iq) {
    if (iq >= 130) {
      return const IqClassification(
        label: 'Sangat Superior (Mensa Level)',
        description: 'Tingkat kecerdasan istimewa dengan kemampuan logika analitis, pemecahan masalah kompleks, dan abstraksi di tingkat teratas (Top 2.2% populasi).',
        color: Color(0xFF7C3AED), // Deep Violet
        percentileText: 'Top 2.2% Populasi Dunia',
        rankBadge: '🌟 Sangat Superior',
      );
    } else if (iq >= 120) {
      return const IqClassification(
        label: 'Superior',
        description: 'Kecerdasan sangat tinggi. Sangat cakap dalam memproses pola abstrak baru, deduksi logis, dan menemukan solusi efisien dengan cepat.',
        color: Color(0xFF2563EB), // Indigo Blue
        percentileText: 'Top 9% Populasi Dunia',
        rankBadge: '💎 Superior',
      );
    } else if (iq >= 110) {
      return const IqClassification(
        label: 'Di Atas Rata-rata (High Average)',
        description: 'Kemampuan kognitif di atas rata-rata populasi. Cepat memahami pola relasional baru dan andal menyelesaikan tantangan logis.',
        color: Color(0xFF059669), // Emerald Green
        percentileText: 'Top 25% Populasi Dunia',
        rankBadge: '✨ Di Atas Rata-rata',
      );
    } else if (iq >= 90) {
      return const IqClassification(
        label: 'Rata-rata Normal (Average)',
        description: 'Tingkat kecerdasan umum standar mayoritas populasi dunia (IQ 90-109). Berfungsi sangat baik dalam pemecahan masalah logis sehari-hari.',
        color: Color(0xFF0284C7), // Sky Blue
        percentileText: 'Rentang Normal 50% Populasi',
        rankBadge: '🎯 Rata-rata Normal',
      );
    } else if (iq >= 80) {
      return const IqClassification(
        label: 'Di Bawah Rata-rata (Low Average)',
        description: 'Kemampuan kognitif cukup baik, namun membutuhkan waktu dan latihan tambahan dalam mengurai pola yang berlapis atau kompleks.',
        color: Color(0xFFD97706), // Amber
        percentileText: 'Rentang Bawah Normal',
        rankBadge: '⚡ Cukup / Low Average',
      );
    } else {
      return const IqClassification(
        label: 'Perlu Latihan & Stimulasi',
        description: 'Disarankan untuk lebih sering melatih otak dengan teka-teki logika visual, deret angka bertahap, dan membaca terarah.',
        color: Color(0xFFDC2626), // Red
        percentileText: 'Perlu Stimulasi Kognitif',
        rankBadge: '🌱 Perlu Peningkatan',
      );
    }
  }
}

class IqTestResult {
  final String id;
  final DateTime completedAt;
  final AgeGroup ageGroup;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final int iqScore;
  final int durationSeconds;
  final Map<String, int> userAnswers; // questionId -> optionIndex (-1 for unanswered)
  final Map<String, bool> flaggedQuestions;
  final Map<String, double> categoryPercentages; // category.name -> 0.0 to 100.0
  final double speedAccuracyIndex; // 0.0 - 100.0
  final int standardError; // Standard Error of Measurement (SEM) dalam poin IQ
  final double personFitIndex; // Konsistensi pola jawaban (0.0 - 1.0)
  final double thetaEstimate; // Estimasi kemampuan laten IRT (logit)
  final double reliabilityIndex; // Reliabilitas internal model IRT (0.0 - 99.0 %)
  final bool isAdaptiveCat; // Menandakan sesi menggunakan CAT adaptif
  final List<String>? questionIds; // Urutan ID soal aktual untuk review riwayat akurat

  const IqTestResult({
    required this.id,
    required this.completedAt,
    this.ageGroup = AgeGroup.age22to35,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.iqScore,
    required this.durationSeconds,
    required this.userAnswers,
    required this.flaggedQuestions,
    required this.categoryPercentages,
    this.speedAccuracyIndex = 75.0,
    this.standardError = 5,
    this.personFitIndex = 1.0,
    this.thetaEstimate = 0.0,
    this.reliabilityIndex = 88.0,
    this.isAdaptiveCat = false,
    this.questionIds,
  });

  IqClassification get classification => IqClassification.fromScore(iqScore);

  double get accuracyPercent =>
      totalQuestions > 0 ? (correctCount / totalQuestions) * 100 : 0.0;

  int get confidenceLow => (iqScore - standardError).clamp(70, 150);
  int get confidenceHigh => (iqScore + standardError).clamp(70, 150);

  Map<String, dynamic> toJson() => {
        'id': id,
        'completedAt': completedAt.toIso8601String(),
        'ageGroup': ageGroup.name,
        'totalQuestions': totalQuestions,
        'correctCount': correctCount,
        'wrongCount': wrongCount,
        'unansweredCount': unansweredCount,
        'iqScore': iqScore,
        'durationSeconds': durationSeconds,
        'userAnswers': userAnswers,
        'flaggedQuestions': flaggedQuestions,
        'categoryPercentages': categoryPercentages,
        'speedAccuracyIndex': speedAccuracyIndex,
        'standardError': standardError,
        'personFitIndex': personFitIndex,
        'thetaEstimate': thetaEstimate,
        'reliabilityIndex': reliabilityIndex,
        'isAdaptiveCat': isAdaptiveCat,
        'questionIds': questionIds,
      };

  factory IqTestResult.fromJson(Map<String, dynamic> json) {
    final sem = json['standardError'] as int? ?? 5;
    final defaultReliability =
        ((1.0 - (sem * sem) / 225.0) * 100.0).clamp(50.0, 99.0);
    return IqTestResult(
      id: json['id'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      ageGroup: AgeGroup.values.firstWhere(
        (a) => a.name == json['ageGroup'],
        orElse: () => AgeGroup.age22to35,
      ),
      totalQuestions: json['totalQuestions'] as int,
      correctCount: json['correctCount'] as int,
      wrongCount: json['wrongCount'] as int,
      unansweredCount: json['unansweredCount'] as int,
      iqScore: json['iqScore'] as int,
      durationSeconds: json['durationSeconds'] as int,
      userAnswers: Map<String, int>.from(json['userAnswers'] as Map),
      flaggedQuestions: Map<String, bool>.from(json['flaggedQuestions'] as Map),
      categoryPercentages: Map<String, double>.from(
        (json['categoryPercentages'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
      ),
      speedAccuracyIndex: (json['speedAccuracyIndex'] as num?)?.toDouble() ?? 75.0,
      standardError: sem,
      personFitIndex: (json['personFitIndex'] as num?)?.toDouble() ?? 1.0,
      thetaEstimate: (json['thetaEstimate'] as num?)?.toDouble() ?? 0.0,
      reliabilityIndex:
          (json['reliabilityIndex'] as num?)?.toDouble() ?? defaultReliability,
      isAdaptiveCat: json['isAdaptiveCat'] as bool? ?? false,
      questionIds: (json['questionIds'] as List?)?.cast<String>(),
    );
  }
}
