import 'dart:math';
import '../models/iq_test_model.dart';

class IqQuestionsData {
  /// Mengambil set 25 soal seimbang (5 soal per kategori: 2 Mudah, 2 Sedang, 1 Sulit),
  /// mengacak posisi pilihan jawaban (menghilangkan bias indeks opsi), dan
  /// mengurutkan soal secara progresif (Mudah -> Sedang -> Sulit) sesuai standar Raven/CFIT.
  static List<IqQuestion> getRandomizedTestSet({
    AgeGroup ageGroup = AgeGroup.age22to35,
  }) {
    final allQuestions = getAllQuestionsPool();
    final random = Random();

    final List<IqQuestion> easyList = [];
    final List<IqQuestion> mediumList = [];
    final List<IqQuestion> hardList = [];

    for (final cat in IqCategory.values) {
      final pool = allQuestions.where((q) => q.category == cat).toList();
      final easy = pool.where((q) => q.difficulty == 1).toList()..shuffle(random);
      final medium = pool.where((q) => q.difficulty == 2).toList()..shuffle(random);
      final hard = pool.where((q) => q.difficulty == 3).toList()..shuffle(random);

      easyList.addAll(easy.take(2));
      mediumList.addAll(medium.take(2));
      hardList.addAll(hard.take(1));
    }

    easyList.shuffle(random);
    mediumList.shuffle(random);
    hardList.shuffle(random);

    final ordered = [...easyList, ...mediumList, ...hardList];
    return ordered.map((q) => shuffleQuestionOptions(q, random)).toList();
  }

  /// Mengacak urutan opsi A-E suatu soal sambil menjaga ketepatan correctOptionIndex.
  static IqQuestion shuffleQuestionOptions(IqQuestion q, Random random) {
    final indices = List<int>.generate(q.options.length, (i) => i);
    indices.shuffle(random);

    final newOptions = indices.map((i) => q.options[i]).toList();
    final newVisuals = q.optionVisuals != null
        ? indices.map((i) => q.optionVisuals![i]).toList()
        : null;
    final newCorrectIndex = indices.indexOf(q.correctOptionIndex);

    return q.copyWith(
      options: newOptions,
      optionVisuals: newVisuals,
      correctOptionIndex: newCorrectIndex,
    );
  }

  /// Set 25 soal deterministik (2 Mudah, 2 Sedang, 1 Sulit per kategori) untuk pengujian / fallback.
  static List<IqQuestion> getQuestions() {
    final all = getAllQuestionsPool();
    final List<IqQuestion> selected = [];
    for (final cat in IqCategory.values) {
      final pool = all.where((q) => q.category == cat).toList();
      selected.addAll(pool.where((q) => q.difficulty == 1).take(2));
      selected.addAll(pool.where((q) => q.difficulty == 2).take(2));
      selected.addAll(pool.where((q) => q.difficulty == 3).take(1));
    }
    selected.sort((a, b) => a.difficulty.compareTo(b.difficulty));
    return selected;
  }

  /// Bank 100 Soal Universal (Culture-Fair Fluid Intelligence):
  /// 20 soal per kategori (5 tingkat kesulitan: b = -1.50 s/d +2.30) untuk CAT presisi tinggi.
  static List<IqQuestion> getAllQuestionsPool() => _allQuestionsPool;

  static const List<IqQuestion> _allQuestionsPool = [
      // =======================================================================
      // 1. MATRIKS POLA ABSTRAK - RAVEN PROGRESSIVE MATRICES (15 Soal)
      // =======================================================================
      const IqQuestion(
        id: 'fl_1',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.95,
        irtDiscrimination: 1.15,
        questionText:
            'Amati matriks visual 3×3 berikut. Pilih figur yang paling tepat menggantikan tanda tanya (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Progresi Kuantitatif',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline', 'count': 1},
              {'shape': 'circle', 'fill': 'outline', 'count': 2},
              {'shape': 'circle', 'fill': 'outline', 'count': 3},
            ],
            [
              {'shape': 'triangle', 'fill': 'outline', 'count': 1},
              {'shape': 'triangle', 'fill': 'outline', 'count': 2},
              {'shape': 'triangle', 'fill': 'outline', 'count': 3},
            ],
            [
              {'shape': 'square', 'fill': 'outline', 'count': 1},
              {'shape': 'square', 'fill': 'outline', 'count': 2},
              '?',
            ],
          ],
        },
        options: [
          '1 Persegi Polos',
          '2 Persegi Polos',
          '3 Persegi Polos',
          '3 Persegi Penuh',
          '3 Segitiga Polos',
        ],
        optionVisuals: [
          {'shape': 'square', 'fill': 'outline', 'count': 1},
          {'shape': 'square', 'fill': 'outline', 'count': 2},
          {'shape': 'square', 'fill': 'outline', 'count': 3},
          {'shape': 'square', 'fill': 'solid', 'count': 3},
          {'shape': 'triangle', 'fill': 'outline', 'count': 3},
        ],
        correctOptionIndex: 2,
        explanation:
            'Setiap baris mempertahankan jenis bentuk yang sama (lingkaran, segitiga, persegi) dan menambah jumlahnya dari 1 → 2 → 3. Baris ketiga membutuhkan 3 persegi polos.',
      ),
      const IqQuestion(
        id: 'fl_2',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.80,
        irtDiscrimination: 1.15,
        questionText:
            'Tentukan figur yang melengkapi pola arsiran pada matriks 3×3 berikut:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Progresi Arsiran',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline'},
              {'shape': 'circle', 'fill': 'halfLeft'},
              {'shape': 'circle', 'fill': 'solid'},
            ],
            [
              {'shape': 'square', 'fill': 'outline'},
              {'shape': 'square', 'fill': 'halfLeft'},
              {'shape': 'square', 'fill': 'solid'},
            ],
            [
              {'shape': 'triangle', 'fill': 'outline'},
              {'shape': 'triangle', 'fill': 'halfLeft'},
              '?',
            ],
          ],
        },
        options: [
          'Segitiga Penuh',
          'Segitiga Separuh',
          'Segitiga Polos',
          'Segitiga Bergaris',
          'Persegi Penuh',
        ],
        optionVisuals: [
          {'shape': 'triangle', 'fill': 'solid'},
          {'shape': 'triangle', 'fill': 'halfLeft'},
          {'shape': 'triangle', 'fill': 'outline'},
          {'shape': 'triangle', 'fill': 'striped'},
          {'shape': 'square', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Dari kiri ke kanan pada setiap baris, arsiran berubah konsisten: polos → terisi separuh kiri → terisi penuh.',
      ),
      const IqQuestion(
        id: 'fl_3',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.70,
        irtDiscrimination: 1.20,
        questionText:
            'Perhatikan bagaimana elemen pada kolom 1 dan kolom 2 bergabung membentuk kolom 3:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Superposisi Garis',
          'grid': [
            [
              {'shape': 'none', 'segments': ['N', 'S']},
              {'shape': 'none', 'segments': ['E', 'W']},
              {'shape': 'none', 'segments': ['N', 'S', 'E', 'W']},
            ],
            [
              {'shape': 'none', 'segments': ['NE', 'SW']},
              {'shape': 'none', 'segments': ['NW', 'SE']},
              {'shape': 'none', 'segments': ['NE', 'SW', 'NW', 'SE']},
            ],
            [
              {'shape': 'none', 'segments': ['top', 'bottom']},
              {'shape': 'none', 'segments': ['left', 'right']},
              '?',
            ],
          ],
        },
        options: [
          'Bingkai Persegi Utuh',
          'Tanda Tambah (+)',
          'Tanda Silang (X)',
          'Garis Atas & Kiri',
          'Garis Diagonal Ganda',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['top', 'bottom', 'left', 'right']},
          {'shape': 'none', 'segments': ['N', 'S', 'E', 'W']},
          {'shape': 'none', 'segments': ['diag1', 'diag2']},
          {'shape': 'none', 'segments': ['top', 'left']},
          {'shape': 'none', 'segments': ['NW', 'SE']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Kolom 3 adalah hasil penggabungan (OR) garis dari Kolom 1 dan Kolom 2. Dua sisi horizontal digabung dua sisi vertikal membentuk bingkai persegi utuh.',
      ),
      const IqQuestion(
        id: 'fl_4',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.85,
        irtDiscrimination: 1.15,
        questionText:
            'Analisis pola rotasi pada matriks 2×2 berikut untuk menggantikan tanda tanya (?):',
        diagramType: DiagramType.ravenMatrix2x2,
        diagramData: {
          'title': 'Matriks Rotasi 90°',
          'grid': [
            [
              {'shape': 'arrow', 'rotation': 0},
              {'shape': 'arrow', 'rotation': 90},
            ],
            [
              {'shape': 'arrow', 'rotation': 180},
              '?',
            ],
          ],
        },
        options: [
          'Panah Kiri (270°)',
          'Panah Atas (0°)',
          'Panah Kanan (90°)',
          'Panah Bawah (180°)',
          'Panah Serong (45°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 270},
          {'shape': 'arrow', 'rotation': 0},
          {'shape': 'arrow', 'rotation': 90},
          {'shape': 'arrow', 'rotation': 180},
          {'shape': 'arrow', 'rotation': 45},
        ],
        correctOptionIndex: 0,
        explanation:
            'Dari kiri ke kanan panah berputar 90° searah jarum jam: Atas → Kanan pada baris 1, dan Bawah (180°) → Kiri (270°) pada baris 2.',
      ),
      const IqQuestion(
        id: 'fl_5',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.60,
        irtDiscrimination: 1.20,
        questionText:
            'Setiap baris dan kolom memuat aturan distribusi bentuk yang unik. Lengkapi sel (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Distribusi Bentuk (Latin Square)',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline'},
              {'shape': 'triangle', 'fill': 'outline'},
              {'shape': 'square', 'fill': 'outline'},
            ],
            [
              {'shape': 'triangle', 'fill': 'outline'},
              {'shape': 'square', 'fill': 'outline'},
              {'shape': 'circle', 'fill': 'outline'},
            ],
            [
              {'shape': 'square', 'fill': 'outline'},
              {'shape': 'circle', 'fill': 'outline'},
              '?',
            ],
          ],
        },
        options: [
          'Segitiga Polos',
          'Lingkaran Polos',
          'Persegi Polos',
          'Belah Ketupat Polos',
          'Segitiga Penuh',
        ],
        optionVisuals: [
          {'shape': 'triangle', 'fill': 'outline'},
          {'shape': 'circle', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'outline'},
          {'shape': 'diamond', 'fill': 'outline'},
          {'shape': 'triangle', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Setiap baris dan setiap kolom tepat memuat 3 bentuk unik: Lingkaran, Segitiga, dan Persegi polos. Baris 3 baru memiliki Persegi dan Lingkaran, maka kurang Segitiga polos.',
      ),
      const IqQuestion(
        id: 'fl_6',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -0.55,
        irtDiscrimination: 1.20,
        questionText:
            'Perhatikan keteraturan bentuk per baris dan jenis arsiran per kolom pada matriks 3×3 berikut:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Kombinasi Baris & Kolom',
          'grid': [
            [
              {'shape': 'diamond', 'fill': 'outline'},
              {'shape': 'diamond', 'fill': 'striped'},
              {'shape': 'diamond', 'fill': 'solid'},
            ],
            [
              {'shape': 'pentagon', 'fill': 'outline'},
              {'shape': 'pentagon', 'fill': 'striped'},
              {'shape': 'pentagon', 'fill': 'solid'},
            ],
            [
              {'shape': 'hexagon', 'fill': 'outline'},
              {'shape': 'hexagon', 'fill': 'striped'},
              '?',
            ],
          ],
        },
        options: [
          'Segienam Penuh',
          'Segienam Polos',
          'Segienam Bergaris',
          'Segilima Penuh',
          'Lingkaran Penuh',
        ],
        optionVisuals: [
          {'shape': 'hexagon', 'fill': 'solid'},
          {'shape': 'hexagon', 'fill': 'outline'},
          {'shape': 'hexagon', 'fill': 'striped'},
          {'shape': 'pentagon', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Baris 3 seluruhnya berbentuk segienam, sedangkan Kolom 3 seluruhnya berarsir penuh (solid). Kombinasinya adalah Segienam Penuh.',
      ),
      const IqQuestion(
        id: 'fl_7',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.25,
        irtDiscrimination: 1.30,
        questionText:
            'Pada matriks ini, baik jenis bentuk maupun jenis arsirannya terdistribusi merata. Manakah pengisi (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Distribusi Ganda',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline'},
              {'shape': 'square', 'fill': 'halfTop'},
              {'shape': 'triangle', 'fill': 'solid'},
            ],
            [
              {'shape': 'triangle', 'fill': 'halfTop'},
              {'shape': 'circle', 'fill': 'solid'},
              {'shape': 'square', 'fill': 'outline'},
            ],
            [
              {'shape': 'square', 'fill': 'solid'},
              {'shape': 'triangle', 'fill': 'outline'},
              '?',
            ],
          ],
        },
        options: [
          'Lingkaran Separuh Atas',
          'Lingkaran Penuh',
          'Lingkaran Polos',
          'Persegi Separuh Atas',
          'Segitiga Separuh Atas',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'halfTop'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'halfTop'},
          {'shape': 'triangle', 'fill': 'halfTop'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Setiap baris memuat tepat 1 Lingkaran, 1 Persegi, 1 Segitiga serta 1 Polos, 1 Separuh Atas, 1 Penuh. Baris 3 kurang bentuk Lingkaran dan arsiran Separuh Atas.',
      ),
      const IqQuestion(
        id: 'fl_8',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.35,
        questionText:
            'Perhatikan aturan eliminasi garis (XOR) antara kolom 1 dan kolom 2 untuk menghasilkan kolom 3:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Logika XOR Garis',
          'grid': [
            [
              {'shape': 'none', 'segments': ['top', 'right', 'bottom', 'left']},
              {'shape': 'none', 'segments': ['top', 'bottom']},
              {'shape': 'none', 'segments': ['right', 'left']},
            ],
            [
              {'shape': 'none', 'segments': ['N', 'E', 'S', 'W']},
              {'shape': 'none', 'segments': ['N', 'S']},
              {'shape': 'none', 'segments': ['E', 'W']},
            ],
            [
              {'shape': 'none', 'segments': ['top', 'right', 'diag1']},
              {'shape': 'none', 'segments': ['right', 'diag1']},
              '?',
            ],
          ],
        },
        options: [
          'Garis Atas Saja',
          'Garis Kanan Saja',
          'Garis Diagonal Saja',
          'Garis Atas & Kanan',
          'Bingkai Tanpa Bawah',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['top']},
          {'shape': 'none', 'segments': ['right']},
          {'shape': 'none', 'segments': ['diag1']},
          {'shape': 'none', 'segments': ['top', 'right']},
          {'shape': 'none', 'segments': ['top', 'right', 'left']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Garis yang muncul di Kolom 1 dan Kolom 2 saling meniadakan (XOR). Pada baris 3, garis kanan dan diagonal muncul di kedua kolom sehingga tereliminasi, menyisakan garis atas saja.',
      ),
      const IqQuestion(
        id: 'fl_9',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.40,
        irtDiscrimination: 1.30,
        questionText:
            'Amati perpindahan posisi titik hitam di dalam kisi 3×3 dari baris ke baris dan kolom ke kolom:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Pergeseran Posisi Kisi',
          'grid': [
            [
              {'shape': 'none', 'gridDots': [0]},
              {'shape': 'none', 'gridDots': [1]},
              {'shape': 'none', 'gridDots': [2]},
            ],
            [
              {'shape': 'none', 'gridDots': [3]},
              {'shape': 'none', 'gridDots': [4]},
              {'shape': 'none', 'gridDots': [5]},
            ],
            [
              {'shape': 'none', 'gridDots': [6]},
              {'shape': 'none', 'gridDots': [7]},
              '?',
            ],
          ],
        },
        options: [
          'Sudut Kanan Bawah',
          'Sudut Kiri Bawah',
          'Tengah Kanan',
          'Pusat Tengah',
          'Sudut Kanan Atas',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [8]},
          {'shape': 'none', 'gridDots': [6]},
          {'shape': 'none', 'gridDots': [5]},
          {'shape': 'none', 'gridDots': [4]},
          {'shape': 'none', 'gridDots': [2]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Setiap langkah ke kanan menggeser titik 1 kolom ke kanan, dan setiap baris turun 1 tingkat ke bawah. Posisi terakhir adalah sudut kanan bawah.',
      ),
      const IqQuestion(
        id: 'fl_10',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.55,
        irtDiscrimination: 1.35,
        questionText:
            'Perhatikan bentuk utama dan perputaran posisi titik aksen di sekelilingnya:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Orbit Titik Aksen',
          'grid': [
            [
              {'shape': 'square', 'fill': 'outline', 'dotPos': 'topLeft'},
              {'shape': 'square', 'fill': 'outline', 'dotPos': 'topRight'},
              {'shape': 'square', 'fill': 'outline', 'dotPos': 'bottomRight'},
            ],
            [
              {'shape': 'circle', 'fill': 'outline', 'dotPos': 'topRight'},
              {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottomRight'},
              {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottomLeft'},
            ],
            [
              {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'bottomRight'},
              {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'bottomLeft'},
              '?',
            ],
          ],
        },
        options: [
          'Belah Ketupat + Titik Kiri Atas',
          'Belah Ketupat + Titik Kanan Atas',
          'Belah Ketupat + Titik Kanan Bawah',
          'Persegi + Titik Kiri Atas',
          'Belah Ketupat + Titik Tengah',
        ],
        optionVisuals: [
          {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'topLeft'},
          {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'topRight'},
          {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'bottomRight'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'topLeft'},
          {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'center'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Di setiap baris, titik aksen berputar 90° searah jarum jam mengelilingi sudut (Kanan-Bawah → Kiri-Bawah → Kiri-Atas) dengan bentuk belah ketupat.',
      ),
      const IqQuestion(
        id: 'fl_11',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.30,
        questionText:
            'Amati hubungan antara struktur bentuk pada kolom 1, kolom 2, dan kolom 3:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Struktur Bersarang',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline', 'scale': 1.0},
              {'shape': 'circle', 'fill': 'solid', 'scale': 0.55},
              {'shape': 'circle', 'fill': 'nested', 'scale': 1.0},
            ],
            [
              {'shape': 'square', 'fill': 'outline', 'scale': 1.0},
              {'shape': 'square', 'fill': 'solid', 'scale': 0.55},
              {'shape': 'square', 'fill': 'nested', 'scale': 1.0},
            ],
            [
              {'shape': 'pentagon', 'fill': 'outline', 'scale': 1.0},
              {'shape': 'pentagon', 'fill': 'solid', 'scale': 0.55},
              '?',
            ],
          ],
        },
        options: [
          'Segilima Bersarang',
          'Segilima Penuh Besar',
          'Segilima Titik Tengah',
          'Segilima Bergaris',
          'Segienam Bersarang',
        ],
        optionVisuals: [
          {'shape': 'pentagon', 'fill': 'nested', 'scale': 1.0},
          {'shape': 'pentagon', 'fill': 'solid', 'scale': 1.0},
          {'shape': 'pentagon', 'fill': 'innerDot', 'scale': 1.0},
          {'shape': 'pentagon', 'fill': 'striped', 'scale': 1.0},
          {'shape': 'hexagon', 'fill': 'nested', 'scale': 1.0},
        ],
        correctOptionIndex: 0,
        explanation:
            'Kolom 1 berupa bentuk luar polos besar, Kolom 2 bentuk kecil padat, dan Kolom 3 menggabungkan keduanya menjadi bentuk bersarang konsentris.',
      ),
      const IqQuestion(
        id: 'fl_12',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.65,
        irtDiscrimination: 1.35,
        questionText:
            'Temukan figur pengisi (?) berdasarkan penjumlahan segmen arah mata angin per baris:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Penambahan Segmen',
          'grid': [
            [
              {'shape': 'none', 'segments': ['N']},
              {'shape': 'none', 'segments': ['E']},
              {'shape': 'none', 'segments': ['N', 'E']},
            ],
            [
              {'shape': 'none', 'segments': ['E', 'S']},
              {'shape': 'none', 'segments': ['W']},
              {'shape': 'none', 'segments': ['E', 'S', 'W']},
            ],
            [
              {'shape': 'none', 'segments': ['S', 'W']},
              {'shape': 'none', 'segments': ['N', 'E']},
              '?',
            ],
          ],
        },
        options: [
          'Empat Arah (+)',
          'Tiga Arah (N, S, W)',
          'Empat Diagonal (X)',
          'Dua Arah (N, S)',
          'Tiga Arah (N, E, S)',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'E', 'S', 'W']},
          {'shape': 'none', 'segments': ['N', 'S', 'W']},
          {'shape': 'none', 'segments': ['NE', 'SE', 'SW', 'NW']},
          {'shape': 'none', 'segments': ['N', 'S']},
          {'shape': 'none', 'segments': ['N', 'E', 'S']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Kolom 3 adalah gabungan segmen Kolom 1 dan Kolom 2. Segmen (S, W) digabung dengan (N, E) membentuk keempat arah utama (+).',
      ),
      const IqQuestion(
        id: 'fl_13',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 1.35,
        irtDiscrimination: 1.50,
        questionText:
            'Perhatikan aturan logika XOR pada kisi titik 3×3: titik yang muncul di posisi sama pada kolom 1 dan 2 akan hilang di kolom 3.',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks XOR Kisi 3×3',
          'grid': [
            [
              {'shape': 'none', 'gridDots': [0, 1, 4]},
              {'shape': 'none', 'gridDots': [1, 2, 4]},
              {'shape': 'none', 'gridDots': [0, 2]},
            ],
            [
              {'shape': 'none', 'gridDots': [0, 3, 6]},
              {'shape': 'none', 'gridDots': [3, 4, 6]},
              {'shape': 'none', 'gridDots': [0, 4]},
            ],
            [
              {'shape': 'none', 'gridDots': [2, 4, 5, 8]},
              {'shape': 'none', 'gridDots': [0, 2, 5, 7]},
              '?',
            ],
          ],
        },
        options: [
          'Posisi 0, 4, 7, 8',
          'Posisi 2, 5',
          'Posisi 0, 2, 4, 8',
          'Posisi 4, 7, 8',
          'Posisi 0, 4, 5, 8',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 4, 7, 8]},
          {'shape': 'none', 'gridDots': [2, 5]},
          {'shape': 'none', 'gridDots': [0, 2, 4, 8]},
          {'shape': 'none', 'gridDots': [4, 7, 8]},
          {'shape': 'none', 'gridDots': [0, 4, 5, 8]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada baris 3, titik yang berada di kedua kolom (kanan-atas dan tengah-kanan) saling meniadakan, sedangkan titik yang hanya muncul di salah satu kolom (kiri-atas, pusat, tengah-bawah, kanan-bawah) tetap bertahan.',
      ),
      const IqQuestion(
        id: 'fl_14',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 1.50,
        irtDiscrimination: 1.55,
        questionText:
            'Tiga aturan berubah serentak di setiap baris dan kolom (Bentuk, Arsiran, dan Posisi Titik). Tentukan sel (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Tiga Atribut Simultan',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
              {'shape': 'triangle', 'fill': 'striped', 'dotPos': 'right'},
              {'shape': 'diamond', 'fill': 'solid', 'dotPos': 'bottom'},
            ],
            [
              {'shape': 'diamond', 'fill': 'solid', 'dotPos': 'top'},
              {'shape': 'circle', 'fill': 'outline', 'dotPos': 'right'},
              {'shape': 'triangle', 'fill': 'striped', 'dotPos': 'bottom'},
            ],
            [
              {'shape': 'triangle', 'fill': 'striped', 'dotPos': 'top'},
              {'shape': 'diamond', 'fill': 'solid', 'dotPos': 'right'},
              '?',
            ],
          ],
        },
        options: [
          'Lingkaran Polos + Titik Bawah',
          'Lingkaran Bergaris + Titik Bawah',
          'Lingkaran Polos + Titik Atas',
          'Segitiga Polos + Titik Bawah',
          'Belah Ketupat Penuh + Titik Bawah',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottom'},
          {'shape': 'circle', 'fill': 'striped', 'dotPos': 'bottom'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'triangle', 'fill': 'outline', 'dotPos': 'bottom'},
          {'shape': 'diamond', 'fill': 'solid', 'dotPos': 'bottom'},
        ],
        correctOptionIndex: 0,
        explanation:
            '1) Setiap baris memuat Lingkaran, Segitiga, Belah Ketupat; 2) Pasangannya tetap (Lingkaran=Polos, Segitiga=Bergaris, Belah Ketupat=Penuh); 3) Setiap kolom menjaga posisi titik (Kolom 3 = Bawah). Jadi jawabannya Lingkaran Polos + Titik Bawah.',
      ),
      const IqQuestion(
        id: 'fl_15',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 1.60,
        irtDiscrimination: 1.55,
        questionText:
            'Gunakan aturan kombinasi eliminasi segmen (XOR) pada bingkai dan diagonal untuk melengkapi tanda tanya (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks XOR Bingkai & Diagonal',
          'grid': [
            [
              {'shape': 'none', 'segments': ['top', 'right', 'diag1']},
              {'shape': 'none', 'segments': ['top', 'left', 'diag1']},
              {'shape': 'none', 'segments': ['right', 'left']},
            ],
            [
              {'shape': 'none', 'segments': ['bottom', 'left', 'diag2']},
              {'shape': 'none', 'segments': ['bottom', 'right', 'diag2']},
              {'shape': 'none', 'segments': ['left', 'right']},
            ],
            [
              {'shape': 'none', 'segments': ['top', 'bottom', 'diag1', 'diag2']},
              {'shape': 'none', 'segments': ['top', 'left', 'diag1']},
              '?',
            ],
          ],
        },
        options: [
          'Bawah, Kiri, Diagonal (/ )',
          'Bawah, Kanan, Diagonal (/ )',
          'Atas, Kiri, Diagonal (\\ )',
          'Bawah, Kiri Saja',
          'Bingkai Bawah & Diagonal X',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['bottom', 'left', 'diag2']},
          {'shape': 'none', 'segments': ['bottom', 'right', 'diag2']},
          {'shape': 'none', 'segments': ['top', 'left', 'diag1']},
          {'shape': 'none', 'segments': ['bottom', 'left']},
          {'shape': 'none', 'segments': ['bottom', 'diag1', 'diag2']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Segmen yang sama pada Kolom 1 & 2 (atas dan diagonal kiri-atas ke kanan-bawah) saling menghapus. Segmen yang hanya ada di salah satu kolom (bawah, kiri, dan diagonal satunya) tersisa di Kolom 3.',
      ),
      const IqQuestion(
        id: 'fl_16',
        category: IqCategory.fluidLogic,
        difficulty: 1,
        irtDifficulty: -1.50,
        irtDiscrimination: 1.35,
        questionText:
            'Amati perubahan arsiran pada matriks 2×2 berikut. Figur manakah pengisi (?):',
        diagramType: DiagramType.ravenMatrix2x2,
        diagramData: {
          'title': 'Matriks Arsiran 2×2',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline'},
              {'shape': 'circle', 'fill': 'solid'},
            ],
            [
              {'shape': 'square', 'fill': 'outline'},
              '?',
            ],
          ],
        },
        options: [
          'Persegi Penuh',
          'Persegi Polos',
          'Lingkaran Penuh',
          'Persegi Bergaris',
          'Segitiga Penuh',
        ],
        optionVisuals: [
          {'shape': 'square', 'fill': 'solid'},
          {'shape': 'square', 'fill': 'outline'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'square', 'fill': 'striped'},
          {'shape': 'triangle', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Setiap baris mempertahankan bentuk dan mengubah isian dari polos menjadi penuh. Baris kedua membutuhkan Persegi Penuh.',
      ),
      const IqQuestion(
        id: 'fl_17',
        category: IqCategory.fluidLogic,
        difficulty: 2,
        irtDifficulty: 0.90,
        irtDiscrimination: 1.55,
        questionText:
            'Pada matriks 3×3 ini, setiap baris dan kolom memuat tepat 1 Lingkaran, 1 Segitiga, 1 Persegi serta jumlah 1, 2, dan 3 elemen. Lengkapi sel (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Bentuk & Kuantitas',
          'grid': [
            [
              {'shape': 'circle', 'fill': 'outline', 'count': 1},
              {'shape': 'triangle', 'fill': 'outline', 'count': 2},
              {'shape': 'square', 'fill': 'outline', 'count': 3},
            ],
            [
              {'shape': 'square', 'fill': 'outline', 'count': 2},
              {'shape': 'circle', 'fill': 'outline', 'count': 3},
              {'shape': 'triangle', 'fill': 'outline', 'count': 1},
            ],
            [
              {'shape': 'triangle', 'fill': 'outline', 'count': 3},
              {'shape': 'square', 'fill': 'outline', 'count': 1},
              '?',
            ],
          ],
        },
        options: [
          '2 Lingkaran Polos',
          '2 Lingkaran Penuh',
          '3 Lingkaran Polos',
          '1 Lingkaran Polos',
          '2 Segitiga Polos',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'outline', 'count': 2},
          {'shape': 'circle', 'fill': 'solid', 'count': 2},
          {'shape': 'circle', 'fill': 'outline', 'count': 3},
          {'shape': 'circle', 'fill': 'outline', 'count': 1},
          {'shape': 'triangle', 'fill': 'outline', 'count': 2},
        ],
        correctOptionIndex: 0,
        explanation:
            'Baris 3 belum memiliki bentuk Lingkaran dan jumlah 2 elemen. Kolom 3 juga belum memiliki Lingkaran dan jumlah 2 elemen. Jawabannya adalah 2 Lingkaran Polos.',
      ),
      const IqQuestion(
        id: 'fl_18',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 1.80,
        irtDiscrimination: 1.75,
        questionText:
            'Gunakan aturan logika XOR 8-arah: jari-jari yang muncul di Kolom 1 dan Kolom 2 saling meniadakan; hanya yang muncul satu kali yang bertahan di Kolom 3:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks XOR Radial 8-Arah',
          'grid': [
            [
              {'shape': 'none', 'segments': ['N', 'NE', 'E', 'S']},
              {'shape': 'none', 'segments': ['NE', 'S', 'W']},
              {'shape': 'none', 'segments': ['N', 'E', 'W']},
            ],
            [
              {'shape': 'none', 'segments': ['NW', 'N', 'SE', 'S']},
              {'shape': 'none', 'segments': ['N', 'E', 'SE']},
              {'shape': 'none', 'segments': ['NW', 'E', 'S']},
            ],
            [
              {'shape': 'none', 'segments': ['N', 'E', 'SW', 'W']},
              {'shape': 'none', 'segments': ['NE', 'E', 'S', 'W']},
              '?',
            ],
          ],
        },
        options: [
          'Arah N, NE, S, SW',
          'Arah E, W',
          'Arah N, NE, E, S',
          'Arah N, S, SW, W',
          'Arah NW, NE, S, SW',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'NE', 'S', 'SW']},
          {'shape': 'none', 'segments': ['E', 'W']},
          {'shape': 'none', 'segments': ['N', 'NE', 'E', 'S']},
          {'shape': 'none', 'segments': ['N', 'S', 'SW', 'W']},
          {'shape': 'none', 'segments': ['NW', 'NE', 'S', 'SW']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada baris 3, jari-jari E dan W muncul di kedua kolom sehingga terhapus. Yang tersisa hanya N, SW (dari Kolom 1) dan NE, S (dari Kolom 2).',
      ),
      const IqQuestion(
        id: 'fl_19',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 2.00,
        irtDiscrimination: 1.80,
        questionText:
            'Tiga atribut (Bentuk, Arsiran, Posisi Titik) mengikuti distribusi Latin Square independen di setiap baris dan kolom. Pilih pengisi (?):',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Distribusi Independen 3 Atribut',
          'grid': [
            [
              {'shape': 'hexagon', 'fill': 'outline', 'dotPos': 'topLeft'},
              {'shape': 'pentagon', 'fill': 'halfRight', 'dotPos': 'bottomRight'},
              {'shape': 'diamond', 'fill': 'striped', 'dotPos': 'center'},
            ],
            [
              {'shape': 'pentagon', 'fill': 'striped', 'dotPos': 'bottomRight'},
              {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'center'},
              {'shape': 'hexagon', 'fill': 'halfRight', 'dotPos': 'topLeft'},
            ],
            [
              {'shape': 'diamond', 'fill': 'halfRight', 'dotPos': 'center'},
              {'shape': 'hexagon', 'fill': 'striped', 'dotPos': 'topLeft'},
              '?',
            ],
          ],
        },
        options: [
          'Segilima Polos + Titik Kanan Bawah',
          'Segilima Separuh Kanan + Titik Kanan Bawah',
          'Segilima Polos + Titik Kiri Atas',
          'Segienam Polos + Titik Kanan Bawah',
          'Segilima Bergaris + Titik Tengah',
        ],
        optionVisuals: [
          {'shape': 'pentagon', 'fill': 'outline', 'dotPos': 'bottomRight'},
          {'shape': 'pentagon', 'fill': 'halfRight', 'dotPos': 'bottomRight'},
          {'shape': 'pentagon', 'fill': 'outline', 'dotPos': 'topLeft'},
          {'shape': 'hexagon', 'fill': 'outline', 'dotPos': 'bottomRight'},
          {'shape': 'pentagon', 'fill': 'striped', 'dotPos': 'center'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Baris 3 kekurangan: Bentuk = Segilima, Arsiran = Polos, dan Posisi Titik = Kanan Bawah. Ketiganya juga melengkapi himpunan Kolom 3 secara tepat.',
      ),
      const IqQuestion(
        id: 'fl_20',
        category: IqCategory.fluidLogic,
        difficulty: 3,
        irtDifficulty: 2.25,
        irtDiscrimination: 1.85,
        questionText:
            'Matriks Bilinear XOR: baik secara mendatar (baris) maupun menurun (kolom), sel ketiga merupakan hasil XOR (titik yang sama saling menghapus) dari dua sel sebelumnya:',
        diagramType: DiagramType.ravenMatrix3x3,
        diagramData: {
          'title': 'Matriks Bilinear XOR (Baris & Kolom)',
          'grid': [
            [
              {'shape': 'none', 'gridDots': [0, 2, 4]},
              {'shape': 'none', 'gridDots': [2, 6, 8]},
              {'shape': 'none', 'gridDots': [0, 4, 6, 8]},
            ],
            [
              {'shape': 'none', 'gridDots': [0, 4, 8]},
              {'shape': 'none', 'gridDots': [0, 2, 6]},
              {'shape': 'none', 'gridDots': [2, 4, 6, 8]},
            ],
            [
              {'shape': 'none', 'gridDots': [2, 8]},
              {'shape': 'none', 'gridDots': [0, 8]},
              '?',
            ],
          ],
        },
        options: [
          'Sudut Kiri Atas (0) & Kanan Atas (2)',
          'Sudut Kiri Atas (0), Kanan Atas (2), Kanan Bawah (8)',
          'Sudut Kanan Bawah (8) Saja',
          'Pusat (4) & Kanan Bawah (8)',
          'Sudut Kiri Bawah (6) & Kanan Bawah (8)',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 2]},
          {'shape': 'none', 'gridDots': [0, 2, 8]},
          {'shape': 'none', 'gridDots': [8]},
          {'shape': 'none', 'gridDots': [4, 8]},
          {'shape': 'none', 'gridDots': [6, 8]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Secara baris: [2,8] XOR [0,8] = [0,2] (titik 8 saling menghapus). Secara kolom: [0,4,6,8] XOR [2,4,6,8] = [0,2]. Keduanya menghasilkan [0, 2].',
      ),

      // =======================================================================
      // 2. PERSEPSI & ROTASI SPASIAL 2D/3D (15 Soal)
      // =======================================================================
      const IqQuestion(
        id: 'sp_1',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.85,
        irtDiscrimination: 1.15,
        questionText:
            'Jarum mula-mula menunjuk lurus ke atas (0° / Utara). Jarum diputar +90° searah jarum jam, lalu -180° berlawanan arah, lalu +45° searah jarum jam. Arah manakah posisi akhirnya?',
        diagramType: DiagramType.gridRotationVisual,
        diagramData: {
          'title': 'Transformasi Rotasi Sudut',
          'startAngle': 0,
          'rotations': ['+90° Searah', '-180° Berlawanan', '+45° Searah'],
        },
        options: [
          'Serong Kiri Atas (315°)',
          'Serong Kanan Atas (45°)',
          'Serong Kiri Bawah (225°)',
          'Serong Kanan Bawah (135°)',
          'Lurus Bawah (180°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 315},
          {'shape': 'arrow', 'rotation': 45},
          {'shape': 'arrow', 'rotation': 225},
          {'shape': 'arrow', 'rotation': 135},
          {'shape': 'arrow', 'rotation': 180},
        ],
        correctOptionIndex: 0,
        explanation:
            '0° + 90° = 90° (kanan) → 90° - 180° = -90° / 270° (kiri) → 270° + 45° = 315° (serong kiri atas).',
      ),
      const IqQuestion(
        id: 'sp_2',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.80,
        irtDiscrimination: 1.15,
        questionText:
            'Titik aksen berpindah searah jarum jam mengelilingi empat sudut bingkai. Di manakah posisi titik berikutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Rotasi Sudut Persegi',
          'frames': [
            {'shape': 'square', 'fill': 'outline', 'dotPos': 'topLeft'},
            {'shape': 'square', 'fill': 'outline', 'dotPos': 'topRight'},
            {'shape': 'square', 'fill': 'outline', 'dotPos': 'bottomRight'},
          ],
        },
        options: [
          'Sudut Kiri Bawah',
          'Sudut Kiri Atas',
          'Sudut Kanan Atas',
          'Tengah Persegi',
          'Sudut Kanan Bawah',
        ],
        optionVisuals: [
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'bottomLeft'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'topLeft'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'topRight'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'center'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'bottomRight'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Posisi titik bergerak searah jarum jam: Kiri-Atas → Kanan-Atas → Kanan-Bawah → Kiri-Bawah.',
      ),
      const IqQuestion(
        id: 'sp_3',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.65,
        irtDiscrimination: 1.20,
        questionText:
            'Jika jaring-jaring kubus datar berikut dilipat membentuk kubus tertutup, simbol manakah yang terletak tepat BERHADAPAN dengan sisi ▲?',
        diagramType: DiagramType.diceNetVisual,
        diagramData: {
          'title': 'Pelipatan Jaring-Jaring Kubus',
          'faces': ['●', '▲', '■', '◆', '★', '✚'],
        },
        options: ['◆', '●', '■', '★', '✚'],
        optionVisuals: [
          {'shape': 'diamond', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'square', 'fill': 'solid'},
          {'shape': 'star', 'fill': 'solid'},
          {'shape': 'cross', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada jaring-jaring salib: sisi paling atas (●) berhadapan dengan paling bawah (✚), sisi tengah-kiri (▲) berhadapan dengan tengah-kanan (◆), dan ■ berhadapan dengan ★.',
      ),
      const IqQuestion(
        id: 'sp_4',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.75,
        irtDiscrimination: 1.15,
        questionText:
            'Pada baris atas, figur kiri dicerminkan secara vertikal (atas ↔ bawah) menjadi figur kanan. Terapkan pencerminan yang sama untuk baris bawah:',
        diagramType: DiagramType.ravenMatrix2x2,
        diagramData: {
          'title': 'Refleksi Vertikal (Cermin Datar)',
          'grid': [
            [
              {'shape': 'triangle', 'fill': 'outline', 'rotation': 0},
              {'shape': 'triangle', 'fill': 'outline', 'rotation': 180},
            ],
            [
              {'shape': 'arrow', 'rotation': 45},
              '?',
            ],
          ],
        },
        options: [
          'Panah Serong Kanan Bawah (135°)',
          'Panah Serong Kiri Bawah (225°)',
          'Panah Serong Kiri Atas (315°)',
          'Panah Atas (0°)',
          'Panah Kanan (90°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 135},
          {'shape': 'arrow', 'rotation': 225},
          {'shape': 'arrow', 'rotation': 315},
          {'shape': 'arrow', 'rotation': 0},
          {'shape': 'arrow', 'rotation': 90},
        ],
        correctOptionIndex: 0,
        explanation:
            'Refleksi vertikal membalik arah Atas ↔ Bawah tanpa mengubah Kiri/Kanan. Panah mengarah Kanan-Atas (45°) terbalik menjadi mengarah Kanan-Bawah (135°).',
      ),
      const IqQuestion(
        id: 'sp_5',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.60,
        irtDiscrimination: 1.20,
        questionText:
            'Selembar kertas persegi dilipat 2 kali secara simetris (kanan lalu bawah), lalu dilubangi 1 kali di tengah. Saat dibuka penuh, berapa lubang yang terbentuk?',
        diagramType: DiagramType.paperFoldVisual,
        diagramData: {
          'title': 'Lipatan Kertas 2 Kali',
          'folds': ['right', 'bottom'],
          'punches': [
            [0.5, 0.5]
          ],
        },
        options: ['4 lubang', '1 lubang', '2 lubang', '3 lubang', '8 lubang'],
        correctOptionIndex: 0,
        explanation:
            'Lipatan pertama menghasilkan 2 lapisan, lipatan kedua menggandakannya menjadi 4 lapisan. Satu tusukan menembus seluruh 4 lapisan menghasilkan 4 lubang simetris.',
      ),
      const IqQuestion(
        id: 'sp_6',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -0.55,
        irtDiscrimination: 1.20,
        questionText:
            'Dua roda gigi A dan B saling bertautan langsung. Jika Roda A berputar searah jarum jam (CW), ke arah mana Roda B berputar?',
        diagramType: DiagramType.gearRotationVisual,
        diagramData: {
          'title': 'Transmisi 2 Roda Gigi',
          'gearCount': 2,
          'clockwiseFirst': true,
        },
        options: [
          'Berlawanan jarum jam (CCW)',
          'Searah jarum jam (CW)',
          'Diam tidak bergerak',
          'Bergantian maju-mundur',
          'Mengikuti ukuran gigi',
        ],
        correctOptionIndex: 0,
        explanation:
            'Dua roda gigi yang bersinggungan langsung pada titik temu bergerak saling berlawanan arah.',
      ),
      const IqQuestion(
        id: 'sp_7',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.35,
        irtDiscrimination: 1.30,
        questionText:
            'Seluruh permukaan luar kubus 3×3×3 di bawah ini dicat penuh, lalu dipisahkan menjadi 27 kubus satuan kecil. Berapa kubus kecil yang terkena cat di TEPAT 2 sisi?',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Kubus 3 × 3 × 3 Tercat Luar',
          'subtitle': 'Tersusun dari 27 unit kubus kecil',
          'cubeSize': 3,
        },
        options: ['12 kubus', '6 kubus', '8 kubus', '16 kubus', '4 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Kubus kecil dengan tepat 2 sisi tercat hanya berada di tengah setiap rusuk kubus besar. Kubus memiliki 12 rusuk, masing-masing memuat 1 unit tengah = 12 kubus.',
      ),
      const IqQuestion(
        id: 'sp_8',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.35,
        questionText:
            'Hitung jumlah seluruh kubus satuan yang menyusun struktur tumpukan 3D di bawah ini (termasuk kubus penyangga yang tertutup di bagian bawah/belakang):',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Menghitung Blok 3D Isometrik',
          'subtitle': 'Semua kolom bertumpu penuh di atas alas dasar',
          'heights': [
            [3, 2, 1],
            [2, 2, 1],
            [1, 1, 1],
          ],
        },
        options: ['14 kubus', '11 kubus', '12 kubus', '15 kubus', '16 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Jumlah blok per kolom (belakang ke depan): baris belakang (3+2+1=6), baris tengah (2+2+1=5), baris depan (1+1+1=3). Total = 6 + 5 + 3 = 14 kubus.',
      ),
      const IqQuestion(
        id: 'sp_9',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.40,
        irtDiscrimination: 1.30,
        questionText:
            'Jika jaring-jaring kubus berikut dilipat dengan sisi ■ sebagai alas BAWAH dan sisi ● di DEPAN, simbol manakah yang menjadi sisi ATAS?',
        diagramType: DiagramType.diceNetVisual,
        diagramData: {
          'title': 'Orientasi Lipatan Kubus 3D',
          'faces': ['●', '▲', '■', '◆', '★', '✚'],
        },
        options: ['★', '●', '▲', '◆', '✚'],
        optionVisuals: [
          {'shape': 'star', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'triangle', 'fill': 'solid'},
          {'shape': 'diamond', 'fill': 'solid'},
          {'shape': 'cross', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada pola salib: sisi tengah (■) berseberangan langsung dengan sisi ujung kanan (★). Maka jika ■ di bawah, ★ pasti berada di atas.',
      ),
      const IqQuestion(
        id: 'sp_10',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.30,
        questionText:
            'Kertas persegi dilipat simetris 3 kali berturut-turut (kanan, bawah, kanan), lalu dibuat 1 lubang tembus. Berapa total lubang saat dibuka penuh?',
        diagramType: DiagramType.paperFoldVisual,
        diagramData: {
          'title': 'Lipatan Kertas 3 Kali',
          'folds': ['right', 'bottom', 'right'],
          'punches': [
            [0.5, 0.5]
          ],
        },
        options: ['8 lubang', '4 lubang', '6 lubang', '12 lubang', '16 lubang'],
        correctOptionIndex: 0,
        explanation:
            'Setiap lipatan menggandakan lapisan kertas: 1 lipatan = 2, 2 lipatan = 4, 3 lipatan = 8 lapisan. Satu lubang menghasilkan 8 lubang simetris.',
      ),
      const IqQuestion(
        id: 'sp_11',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.55,
        irtDiscrimination: 1.35,
        questionText:
            'Panah awal menunjuk ke kanan (90°). Panah diputar 180°, lalu dicerminkan terhadap cermin vertikal (membalik kiri ↔ kanan). Ke mana arah akhirnya?',
        diagramType: DiagramType.gridRotationVisual,
        diagramData: {
          'title': 'Kombinasi Rotasi & Refleksi',
          'startAngle': 90,
          'rotations': ['+180° Rotasi', 'Refleksi Kiri ↔ Kanan'],
        },
        options: [
          'Kanan (90°)',
          'Kiri (270°)',
          'Atas (0°)',
          'Bawah (180°)',
          'Serong Kanan Atas (45°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 90},
          {'shape': 'arrow', 'rotation': 270},
          {'shape': 'arrow', 'rotation': 0},
          {'shape': 'arrow', 'rotation': 180},
          {'shape': 'arrow', 'rotation': 45},
        ],
        correctOptionIndex: 0,
        explanation:
            '1) Awal = Kanan (90°); 2) Diputar 180° menjadi Kiri (270°); 3) Dicerminkan kiri ↔ kanan kembali menjadi menunjuk Kanan (90°).',
      ),
      const IqQuestion(
        id: 'sp_12',
        category: IqCategory.spatialVisual,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.30,
        questionText:
            'Empat roda gigi (A, B, C, D) tersusun sejajar saling bertautan. Jika Roda A berputar searah jarum jam (CW), ke arah mana Roda D berputar?',
        diagramType: DiagramType.gearRotationVisual,
        diagramData: {
          'title': 'Rantai 4 Roda Gigi',
          'gearCount': 4,
          'clockwiseFirst': true,
        },
        options: [
          'Berlawanan jarum jam (CCW)',
          'Searah jarum jam (CW)',
          'Tidak bergerak',
          'Berputar dua arah',
          'Terkunci diam',
        ],
        correctOptionIndex: 0,
        explanation:
            'Arah putar bergantian di setiap tautan: A = CW, B = CCW, C = CW, D = CCW (Berlawanan arah jarum jam).',
      ),
      const IqQuestion(
        id: 'sp_13',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 1.35,
        irtDiscrimination: 1.45,
        questionText:
            'Seluruh permukaan luar kubus 4×4×4 dicat biru, lalu dipotong menjadi 64 kubus satuan kecil. Berapa banyak kubus kecil yang TIDAK terkena cat sama sekali?',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Kubus 4 × 4 × 4 Tercat Luar',
          'subtitle': 'Total 64 kubus satuan (1×1×1)',
          'cubeSize': 4,
        },
        options: ['8 kubus', '4 kubus', '12 kubus', '16 kubus', '24 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Lapisan luar (kulit) tercat mengelilingi kubus inti di bagian dalam berukuran 2×2×2. Jumlah kubus inti tanpa cat adalah 2×2×2 = 8 kubus.',
      ),
      const IqQuestion(
        id: 'sp_14',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 1.50,
        irtDiscrimination: 1.50,
        questionText:
            'Hitung total seluruh kubus satuan penyusun struktur tangga 3D berikut (termasuk blok bagian dalam yang menopang menara):',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Struktur Bertingkat 3D',
          'subtitle': 'Setiap menara tertopang penuh dari dasar',
          'heights': [
            [3, 3, 2],
            [3, 2, 1],
            [2, 1, 1],
          ],
        },
        options: ['18 kubus', '15 kubus', '16 kubus', '19 kubus', '21 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Hitung tinggi tiap kolom pada grid 3×3: baris belakang (3+3+2 = 8), baris tengah (3+2+1 = 6), baris depan (2+1+1 = 4). Total = 8 + 6 + 4 = 18 kubus.',
      ),
      const IqQuestion(
        id: 'sp_15',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 1.55,
        irtDiscrimination: 1.50,
        questionText:
            'Kubus 3×3×3 utuh memiliki 54 kotak permukaan (1×1) di bagian luarnya. Jika tepat 1 kubus sudut dilepas seperti pada gambar, berapa total kotak permukaan luar yang tampak sekarang?',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Kubus 3×3×3 Tanpa 1 Sudut',
          'subtitle': '1 blok sudut dilepas dari struktur utuh',
          'cubeSize': 3,
          'cutCorner': true,
        },
        options: [
          '54 kotak permukaan',
          '51 kotak permukaan',
          '57 kotak permukaan',
          '52 kotak permukaan',
          '48 kotak permukaan',
        ],
        correctOptionIndex: 0,
        explanation:
            'Melepas 1 blok sudut menghilangkan 3 bidang luarnya, namun pada saat yang sama membuka tepat 3 bidang baru di bagian dalam cekungan sudut. Jadi total luas permukaannya tetap 54.',
      ),
      const IqQuestion(
        id: 'sp_16',
        category: IqCategory.spatialVisual,
        difficulty: 1,
        irtDifficulty: -1.50,
        irtDiscrimination: 1.35,
        questionText:
            'Panah awal menghadap lurus ke atas (0°). Jika panah diputar 90° searah jarum jam, arah manakah yang ditunjuknya sekarang?',
        diagramType: DiagramType.gridRotationVisual,
        diagramData: {
          'title': 'Rotasi Tunggal 90°',
          'startAngle': 0,
          'rotations': ['+90° Searah Jarum Jam'],
        },
        options: [
          'Kanan (90°)',
          'Kiri (270°)',
          'Bawah (180°)',
          'Atas (0°)',
          'Serong Kanan Atas (45°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 90},
          {'shape': 'arrow', 'rotation': 270},
          {'shape': 'arrow', 'rotation': 180},
          {'shape': 'arrow', 'rotation': 0},
          {'shape': 'arrow', 'rotation': 45},
        ],
        correctOptionIndex: 0,
        explanation:
            'Dari atas (0°), rotasi +90° searah jarum jam mengarahkan panah tepat ke kanan (90°).',
      ),
      const IqQuestion(
        id: 'sp_17',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 1.70,
        irtDiscrimination: 1.65,
        questionText:
            'Kertas persegi dilipat simetris 2 kali (ke kanan lalu ke bawah), kemudian dibuat 2 lubang tembus yang berbeda. Berapa total lubang yang terlihat saat kertas dibuka utuh?',
        diagramType: DiagramType.paperFoldVisual,
        diagramData: {
          'title': 'Lipatan 2 Kali dengan 2 Lubang',
          'folds': ['right', 'bottom'],
          'punches': [
            [0.32, 0.32],
            [0.70, 0.70],
          ],
        },
        options: ['8 lubang', '4 lubang', '6 lubang', '12 lubang', '16 lubang'],
        correctOptionIndex: 0,
        explanation:
            'Dua lipatan simetris membentuk 4 lapisan kertas. Setiap tusukan menembus 4 lapisan, sehingga 2 tusukan menghasilkan 2 × 4 = 8 lubang.',
      ),
      const IqQuestion(
        id: 'sp_18',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 1.90,
        irtDiscrimination: 1.75,
        questionText:
            'Hitung seluruh kubus satuan penyusun menara bertingkat 3D berikut (termasuk kubus penyangga tersembunyi di bawah kolom tinggi):',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Menara Kubus 4 Lantai',
          'subtitle': 'Seluruh kolom berdiri di atas lantai dasar yang sama',
          'heights': [
            [4, 3, 2],
            [3, 2, 1],
            [2, 2, 1],
          ],
        },
        options: ['20 kubus', '17 kubus', '18 kubus', '22 kubus', '24 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Baris belakang: 4 + 3 + 2 = 9; baris tengah: 3 + 2 + 1 = 6; baris depan: 2 + 2 + 1 = 5. Total = 9 + 6 + 5 = 20 kubus satuan.',
      ),
      const IqQuestion(
        id: 'sp_19',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 2.10,
        irtDiscrimination: 1.80,
        questionText:
            'Jaring-jaring berikut dilipat menjadi kubus dengan ▲ di ATAS, ■ di DEPAN, dan ★ di BELAKANG. Jika kubus digulingkan 90° ke arah DEPAN (mendekati Anda) lalu diputar 90° searah jarum jam (dilihat dari atas), simbol manakah yang berada di ATAS?',
        diagramType: DiagramType.diceNetVisual,
        diagramData: {
          'title': 'Rotasi 3D Kubus Bertahap',
          'faces': ['▲', '●', '■', '◆', '★', '✚'],
        },
        options: ['★', '▲', '■', '●', '✚'],
        optionVisuals: [
          {'shape': 'star', 'fill': 'solid'},
          {'shape': 'triangle', 'fill': 'solid'},
          {'shape': 'square', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'cross', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Menggulingkan kubus ke depan memindahkan sisi Atas (▲) ke Depan, sedangkan sisi Belakang (★) naik ke Atas. Memutar 90° searah jarum jam pada sumbu vertikal tidak mengubah sisi Atas, sehingga ★ tetap di Atas.',
      ),
      const IqQuestion(
        id: 'sp_20',
        category: IqCategory.spatialVisual,
        difficulty: 3,
        irtDifficulty: 2.25,
        irtDiscrimination: 1.85,
        questionText:
            'Kubus 4×4×4 di bawah ini dicat seluruh permukaan luarnya lalu dipotong menjadi 64 kubus satuan kecil. Berapa banyak kubus kecil yang terkena cat pada TEPAT 1 SISI saja?',
        diagramType: DiagramType.geometricCountVisual,
        diagramData: {
          'title': 'Kubus 4 × 4 × 4 (Analisis 1 Sisi)',
          'subtitle': 'Total 64 kubus satuan (1×1×1)',
          'cubeSize': 4,
        },
        options: ['24 kubus', '8 kubus', '12 kubus', '16 kubus', '32 kubus'],
        correctOptionIndex: 0,
        explanation:
            'Pada setiap bidang luar 4×4, hanya kotak tengah berukuran 2×2 (= 4 kubus) yang tidak menyentuh tepi/rusuk dan hanya terkena cat di 1 sisi. Karena kubus memiliki 6 bidang luar, totalnya = 6 × 4 = 24 kubus.',
      ),

      // =======================================================================
      // 3. DERET TRANSFORMASI VISUAL - CFIT SERIES (15 Soal)
      // =======================================================================
      const IqQuestion(
        id: 'ps_1',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.90,
        irtDiscrimination: 1.15,
        questionText:
            'Amati arah panah pada empat panel berikut. Figur manakah yang melanjutkan deret secara logis?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Rotasi Panah +45°',
          'frames': [
            {'shape': 'arrow', 'rotation': 0},
            {'shape': 'arrow', 'rotation': 45},
            {'shape': 'arrow', 'rotation': 90},
            {'shape': 'arrow', 'rotation': 135},
          ],
        },
        options: [
          'Panah Bawah (180°)',
          'Panah Kiri (270°)',
          'Panah Kanan (90°)',
          'Panah Serong Bawah (225°)',
          'Panah Atas (0°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 180},
          {'shape': 'arrow', 'rotation': 270},
          {'shape': 'arrow', 'rotation': 90},
          {'shape': 'arrow', 'rotation': 225},
          {'shape': 'arrow', 'rotation': 0},
        ],
        correctOptionIndex: 0,
        explanation:
            'Panah berputar konsisten +45° searah jarum jam pada setiap langkah: 0° → 45° → 90° → 135° → 180°.',
      ),
      const IqQuestion(
        id: 'ps_2',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.80,
        irtDiscrimination: 1.15,
        questionText:
            'Amati perubahan jumlah sisi pada poligon berikut. Figur apakah yang melengkapi urutan selanjutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Pengurangan Sisi Poligon',
          'frames': [
            {'shape': 'hexagon', 'fill': 'outline'},
            {'shape': 'pentagon', 'fill': 'outline'},
            {'shape': 'square', 'fill': 'outline'},
          ],
        },
        options: [
          'Segitiga Polos',
          'Lingkaran Polos',
          'Segilima Polos',
          'Segienam Polos',
          'Persegi Penuh',
        ],
        optionVisuals: [
          {'shape': 'triangle', 'fill': 'outline'},
          {'shape': 'circle', 'fill': 'outline'},
          {'shape': 'pentagon', 'fill': 'outline'},
          {'shape': 'hexagon', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Jumlah sisi berkurang 1 di setiap langkah: 6 sisi → 5 sisi → 4 sisi → 3 sisi (Segitiga).',
      ),
      const IqQuestion(
        id: 'ps_3',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.75,
        irtDiscrimination: 1.20,
        questionText:
            'Perhatikan pergerakan titik aksen di sepanjang tepi lingkaran berikut. Posisi manakah selanjutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Orbit Titik',
          'frames': [
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'right'},
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottom'},
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'left'},
          ],
        },
        options: [
          'Titik di Atas',
          'Titik di Kanan',
          'Titik di Bawah',
          'Titik di Tengah',
          'Titik di Kiri Atas',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'right'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottom'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'center'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'topLeft'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik mengelilingi lingkaran searah jarum jam 90° per langkah: Atas → Kanan → Bawah → Kiri → kembali ke Atas.',
      ),
      const IqQuestion(
        id: 'ps_4',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.70,
        irtDiscrimination: 1.20,
        questionText:
            'Amati siklus perubahan arsiran pada belah ketupat berikut untuk menentukan figur selanjutnya:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Siklus Arsiran',
          'frames': [
            {'shape': 'diamond', 'fill': 'outline'},
            {'shape': 'diamond', 'fill': 'halfLeft'},
            {'shape': 'diamond', 'fill': 'solid'},
            {'shape': 'diamond', 'fill': 'outline'},
          ],
        },
        options: [
          'Belah Ketupat Separuh Kiri',
          'Belah Ketupat Penuh',
          'Belah Ketupat Polos',
          'Belah Ketupat Separuh Kanan',
          'Belah Ketupat Bergaris',
        ],
        optionVisuals: [
          {'shape': 'diamond', 'fill': 'halfLeft'},
          {'shape': 'diamond', 'fill': 'solid'},
          {'shape': 'diamond', 'fill': 'outline'},
          {'shape': 'diamond', 'fill': 'halfRight'},
          {'shape': 'diamond', 'fill': 'striped'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pola berulang dengan periode 3: Polos → Separuh Kiri → Penuh → Polos → Separuh Kiri.',
      ),
      const IqQuestion(
        id: 'ps_5',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.60,
        irtDiscrimination: 1.20,
        questionText:
            'Amati jalur pergerakan titik hitam di dalam kisi 3×3 berikut. Di mana posisi berikutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Lintasan Kisi 3×3',
          'frames': [
            {'shape': 'none', 'gridDots': [0]},
            {'shape': 'none', 'gridDots': [1]},
            {'shape': 'none', 'gridDots': [2]},
            {'shape': 'none', 'gridDots': [5]},
          ],
        },
        options: [
          'Kanan Bawah',
          'Tengah Pusat',
          'Kiri Bawah',
          'Kanan Atas',
          'Kiri Tengah',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [8]},
          {'shape': 'none', 'gridDots': [4]},
          {'shape': 'none', 'gridDots': [6]},
          {'shape': 'none', 'gridDots': [2]},
          {'shape': 'none', 'gridDots': [3]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik menyusuri tepi luar kisi searah jarum jam 1 petak per langkah: Kiri-Atas → Tengah-Atas → Kanan-Atas → Kanan-Tengah → Kanan-Bawah.',
      ),
      const IqQuestion(
        id: 'ps_6',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -0.55,
        irtDiscrimination: 1.20,
        questionText:
            'Setiap langkah menambahkan satu ruas garis searah jarum jam. Figur manakah yang melengkapi deret?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Penambahan Ruas Garis',
          'frames': [
            {'shape': 'none', 'segments': ['N']},
            {'shape': 'none', 'segments': ['N', 'NE']},
            {'shape': 'none', 'segments': ['N', 'NE', 'E']},
            {'shape': 'none', 'segments': ['N', 'NE', 'E', 'SE']},
          ],
        },
        options: [
          'Tambah Arah Selatan (S)',
          'Tambah Arah Barat (W)',
          'Hanya Arah Selatan (S)',
          'Tambah Arah Barat Laut (NW)',
          'Empat Arah Utama (+)',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'NE', 'E', 'SE', 'S']},
          {'shape': 'none', 'segments': ['N', 'NE', 'E', 'SE', 'W']},
          {'shape': 'none', 'segments': ['S']},
          {'shape': 'none', 'segments': ['N', 'NE', 'E', 'SE', 'NW']},
          {'shape': 'none', 'segments': ['N', 'E', 'S', 'W']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Ruas garis bertambah berurutan setiap 45° searah jarum jam: N → NE → E → SE → S.',
      ),
      const IqQuestion(
        id: 'ps_7',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.30,
        irtDiscrimination: 1.30,
        questionText:
            'Bentuk bergantian dan titik aksen berputar bersamaan. Tentukan figur kelima yang tepat:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Dua Aturan (Bentuk + Orbit)',
          'frames': [
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
            {'shape': 'square', 'fill': 'outline', 'dotPos': 'right'},
            {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottom'},
            {'shape': 'square', 'fill': 'outline', 'dotPos': 'left'},
          ],
        },
        options: [
          'Lingkaran + Titik Atas',
          'Persegi + Titik Atas',
          'Lingkaran + Titik Bawah',
          'Lingkaran + Titik Kanan',
          'Segitiga + Titik Atas',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'square', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'bottom'},
          {'shape': 'circle', 'fill': 'outline', 'dotPos': 'right'},
          {'shape': 'triangle', 'fill': 'outline', 'dotPos': 'top'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Bentuk bergantian Lingkaran ↔ Persegi (langkah ke-5 = Lingkaran), sedangkan titik berputar +90° searah jarum jam: Atas → Kanan → Bawah → Kiri → Atas.',
      ),
      const IqQuestion(
        id: 'ps_8',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.35,
        questionText:
            'Sudut putar jarum bertambah besar pada setiap langkah. Tentukan arah panah pada panel tanda tanya (?):',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Akselerasi Rotasi',
          'frames': [
            {'shape': 'arrow', 'rotation': 0},
            {'shape': 'arrow', 'rotation': 45},
            {'shape': 'arrow', 'rotation': 135},
            {'shape': 'arrow', 'rotation': 270},
          ],
        },
        options: [
          'Panah Kanan (90°)',
          'Panah Atas (0°)',
          'Panah Serong Kanan Atas (45°)',
          'Panah Bawah (180°)',
          'Panah Serong Kiri Atas (315°)',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 90},
          {'shape': 'arrow', 'rotation': 0},
          {'shape': 'arrow', 'rotation': 45},
          {'shape': 'arrow', 'rotation': 180},
          {'shape': 'arrow', 'rotation': 315},
        ],
        correctOptionIndex: 0,
        explanation:
            'Penambahan sudut searah jarum jam naik +45° setiap langkah: +45° (45°), +90° (135°), +135° (270°), lalu +180° → 270° + 180° = 450° = 90° (Kanan).',
      ),
      const IqQuestion(
        id: 'ps_9',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.40,
        irtDiscrimination: 1.30,
        questionText:
            'Dua titik bergerak berlawanan arah menyusuri petak kisi 3×3. Apa yang terlihat saat keduanya tiba di langkah ke-5?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Konvergensi Dua Titik',
          'frames': [
            {'shape': 'none', 'gridDots': [0, 8]},
            {'shape': 'none', 'gridDots': [1, 7]},
            {'shape': 'none', 'gridDots': [2, 6]},
            {'shape': 'none', 'gridDots': [3, 5]},
          ],
        },
        options: [
          'Bertemu di Tengah (Pusat)',
          'Kembali ke Posisi 0 & 8',
          'Posisi 1 & 7',
          'Posisi 2 & 6',
          'Hanya di Kiri Atas',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [4]},
          {'shape': 'none', 'gridDots': [0, 8]},
          {'shape': 'none', 'gridDots': [1, 7]},
          {'shape': 'none', 'gridDots': [2, 6]},
          {'shape': 'none', 'gridDots': [0]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik pertama maju urut petak 0 → 1 → 2 → 3 → 4, titik kedua mundur 8 → 7 → 6 → 5 → 4. Pada langkah ke-5 keduanya bertumpuk tepat di petak pusat (4).',
      ),
      const IqQuestion(
        id: 'ps_10',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.35,
        questionText:
            'Dua siklus berbeda berjalan bersamaan (siklus bentuk berperiode 3 dan siklus arsiran berperiode 2). Lengkapi panel kelima:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Poliritme Siklus (3 × 2)',
          'frames': [
            {'shape': 'triangle', 'fill': 'outline'},
            {'shape': 'square', 'fill': 'solid'},
            {'shape': 'hexagon', 'fill': 'outline'},
            {'shape': 'triangle', 'fill': 'solid'},
          ],
        },
        options: [
          'Persegi Polos',
          'Persegi Penuh',
          'Segienam Polos',
          'Segitiga Polos',
          'Persegi Bergaris',
        ],
        optionVisuals: [
          {'shape': 'square', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'solid'},
          {'shape': 'hexagon', 'fill': 'outline'},
          {'shape': 'triangle', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'striped'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Bentuk berulang tiap 3 langkah: Segitiga → Persegi → Segienam → Segitiga → Persegi. Arsiran bergantian Polos ↔ Penuh (langkah 5 = Polos).',
      ),
      const IqQuestion(
        id: 'ps_11',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.55,
        irtDiscrimination: 1.35,
        questionText:
            'Perhatikan urutan konstruksi garis bingkai dan diagonal pada deret berikut:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Konstruksi Segmen',
          'frames': [
            {'shape': 'none', 'segments': ['top']},
            {'shape': 'none', 'segments': ['top', 'right']},
            {'shape': 'none', 'segments': ['top', 'right', 'bottom']},
            {'shape': 'none', 'segments': ['top', 'right', 'bottom', 'left']},
          ],
        },
        options: [
          'Bingkai + 1 Diagonal',
          'Bingkai + 2 Diagonal',
          'Hanya 1 Diagonal',
          'Bingkai Tanpa Kiri',
          'Bingkai + Garis Tengah',
        ],
        optionVisuals: [
          {
            'shape': 'none',
            'segments': ['top', 'right', 'bottom', 'left', 'diag1']
          },
          {
            'shape': 'none',
            'segments': ['top', 'right', 'bottom', 'left', 'diag1', 'diag2']
          },
          {'shape': 'none', 'segments': ['diag1']},
          {'shape': 'none', 'segments': ['top', 'right', 'bottom']},
          {
            'shape': 'none',
            'segments': ['top', 'right', 'bottom', 'left', 'hMid']
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Keempat sisi bingkai luar sudah lengkap di panel ke-4, sehingga langkah ke-5 menambahkan 1 garis diagonal pertama di dalamnya.',
      ),
      const IqQuestion(
        id: 'ps_12',
        category: IqCategory.patternSeries,
        difficulty: 2,
        irtDifficulty: 0.60,
        irtDiscrimination: 1.35,
        questionText:
            'Segitiga berputar 90° searah jarum jam dan arsirannya berganti secara berurutan. Figur manakah berikutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Rotasi & Arsiran Segitiga',
          'frames': [
            {'shape': 'triangle', 'fill': 'outline', 'rotation': 0},
            {'shape': 'triangle', 'fill': 'striped', 'rotation': 90},
            {'shape': 'triangle', 'fill': 'solid', 'rotation': 180},
            {'shape': 'triangle', 'fill': 'outline', 'rotation': 270},
          ],
        },
        options: [
          'Segitiga Atas Bergaris',
          'Segitiga Atas Polos',
          'Segitiga Atas Penuh',
          'Segitiga Kanan Bergaris',
          'Segitiga Bawah Bergaris',
        ],
        optionVisuals: [
          {'shape': 'triangle', 'fill': 'striped', 'rotation': 0},
          {'shape': 'triangle', 'fill': 'outline', 'rotation': 0},
          {'shape': 'triangle', 'fill': 'solid', 'rotation': 0},
          {'shape': 'triangle', 'fill': 'striped', 'rotation': 90},
          {'shape': 'triangle', 'fill': 'striped', 'rotation': 180},
        ],
        correctOptionIndex: 0,
        explanation:
            'Rotasi: 0° → 90° → 180° → 270° → 0° (kembali menghadap atas). Arsiran berperiode 3: Polos → Bergaris → Penuh → Polos → Bergaris.',
      ),
      const IqQuestion(
        id: 'ps_13',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 1.35,
        irtDiscrimination: 1.50,
        questionText:
            'Tiga aturan bergerak bersamaan: Bentuk (siklus 3), Arsiran (siklus 4), dan Titik (orbit +90°). Tentukan panel ke-5:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Kompleks 3 Variabel',
          'frames': [
            {'shape': 'diamond', 'fill': 'outline', 'dotPos': 'top'},
            {'shape': 'pentagon', 'fill': 'halfLeft', 'dotPos': 'right'},
            {'shape': 'hexagon', 'fill': 'striped', 'dotPos': 'bottom'},
            {'shape': 'diamond', 'fill': 'solid', 'dotPos': 'left'},
          ],
        },
        options: [
          'Segilima Polos + Titik Atas',
          'Segilima Penuh + Titik Atas',
          'Segilima Separuh + Titik Atas',
          'Segienam Polos + Titik Atas',
          'Segilima Polos + Titik Bawah',
        ],
        optionVisuals: [
          {'shape': 'pentagon', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'pentagon', 'fill': 'solid', 'dotPos': 'top'},
          {'shape': 'pentagon', 'fill': 'halfLeft', 'dotPos': 'top'},
          {'shape': 'hexagon', 'fill': 'outline', 'dotPos': 'top'},
          {'shape': 'pentagon', 'fill': 'outline', 'dotPos': 'bottom'},
        ],
        correctOptionIndex: 0,
        explanation:
            '1) Bentuk: Ketupat → Segilima → Segienam → Ketupat → Segilima; 2) Arsiran: Polos → Separuh → Bergaris → Penuh → Polos; 3) Titik: Atas → Kanan → Bawah → Kiri → Atas.',
      ),
      const IqQuestion(
        id: 'ps_14',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 1.45,
        irtDiscrimination: 1.50,
        questionText:
            'Dua jarum bergerak bebas berlawanan arah: jarum pertama (+90° CW) dan jarum kedua (-45° CCW). Mana posisi keduanya di langkah ke-5?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Dual-Jarum Berlawanan',
          'frames': [
            {'shape': 'none', 'segments': ['N', 'NW']},
            {'shape': 'none', 'segments': ['E', 'W']},
            {'shape': 'none', 'segments': ['S', 'SW']},
            {'shape': 'none', 'segments': ['W', 'S']},
          ],
        },
        options: [
          'Utara (N) & Tenggara (SE)',
          'Utara (N) & Barat Daya (SW)',
          'Timur (E) & Tenggara (SE)',
          'Utara (N) & Timur (E)',
          'Selatan (S) & Barat Laut (NW)',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'SE']},
          {'shape': 'none', 'segments': ['N', 'SW']},
          {'shape': 'none', 'segments': ['E', 'SE']},
          {'shape': 'none', 'segments': ['N', 'E']},
          {'shape': 'none', 'segments': ['S', 'NW']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Jarum 1 (+90° CW): N → E → S → W → N. Jarum 2 (-45° CCW): NW → W → SW → S → SE. Gabungannya di langkah 5 adalah N dan SE.',
      ),
      const IqQuestion(
        id: 'ps_15',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 1.60,
        irtDiscrimination: 1.55,
        questionText:
            'Dua titik bergerak sepanjang tepi luar kisi 3×3 searah jarum jam: Titik A maju 1 petak, Titik B maju 2 petak per langkah. Tentukan figur ke-5:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Kecepatan Berbeda (1× vs 2×)',
          'frames': [
            {'shape': 'none', 'gridDots': [0]},
            {'shape': 'none', 'gridDots': [1, 2]},
            {'shape': 'none', 'gridDots': [2, 8]},
            {'shape': 'none', 'gridDots': [5, 6]},
          ],
        },
        options: [
          'Kiri Atas (0) & Kanan Bawah (8)',
          'Kanan Tengah (5) & Kiri Bawah (6)',
          'Kiri Tengah (3) & Kanan Bawah (8)',
          'Tengah Atas (1) & Kiri Bawah (6)',
          'Pusat (4) & Kanan Bawah (8)',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 8]},
          {'shape': 'none', 'gridDots': [5, 6]},
          {'shape': 'none', 'gridDots': [3, 8]},
          {'shape': 'none', 'gridDots': [1, 6]},
          {'shape': 'none', 'gridDots': [4, 8]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Lintasan tepi CW: 0 → 1 → 2 → 5 → 8 → 7 → 6 → 3 → 0. Titik A (+1 petak): 0 → 1 → 2 → 5 → 8. Titik B (+2 petak): 0 → 2 → 8 → 6 → 0.',
      ),
      const IqQuestion(
        id: 'ps_16',
        category: IqCategory.patternSeries,
        difficulty: 1,
        irtDifficulty: -1.50,
        irtDiscrimination: 1.35,
        questionText:
            'Amati pergantian dua bentuk secara bergantian pada deret berikut. Bentuk manakah yang muncul berikutnya?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Alternasi Bentuk Sederhana',
          'frames': [
            {'shape': 'circle', 'fill': 'solid'},
            {'shape': 'square', 'fill': 'solid'},
            {'shape': 'circle', 'fill': 'solid'},
            {'shape': 'square', 'fill': 'solid'},
          ],
        },
        options: [
          'Lingkaran Penuh',
          'Persegi Penuh',
          'Segitiga Penuh',
          'Lingkaran Polos',
          'Belah Ketupat Penuh',
        ],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'square', 'fill': 'solid'},
          {'shape': 'triangle', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'outline'},
          {'shape': 'diamond', 'fill': 'solid'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Bentuk bergantian konsisten antara Lingkaran Penuh dan Persegi Penuh, sehingga langkah ke-5 adalah Lingkaran Penuh.',
      ),
      const IqQuestion(
        id: 'ps_17',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 1.75,
        irtDiscrimination: 1.65,
        questionText:
            'Dua titik bergerak sepanjang tepi luar kisi 3×3: Titik A melompat +2 petak searah jarum jam, Titik B bergerak -1 petak berlawanan arah jarum jam. Pilih panel ke-5:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Orbit Berlawanan (+2 CW vs -1 CCW)',
          'frames': [
            {'shape': 'none', 'gridDots': [0, 7]},
            {'shape': 'none', 'gridDots': [2, 8]},
            {'shape': 'none', 'gridDots': [8, 5]},
            {'shape': 'none', 'gridDots': [6, 2]},
          ],
        },
        options: [
          'Kiri Atas (0) & Tengah Atas (1)',
          'Kanan Atas (2) & Tengah Atas (1)',
          'Kiri Atas (0) & Kanan Bawah (8)',
          'Kiri Tengah (3) & Tengah Atas (1)',
          'Kiri Atas (0) & Pusat (4)',
        ],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 1]},
          {'shape': 'none', 'gridDots': [2, 1]},
          {'shape': 'none', 'gridDots': [0, 8]},
          {'shape': 'none', 'gridDots': [3, 1]},
          {'shape': 'none', 'gridDots': [0, 4]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Lintasan tepi CW: [0,1,2,5,8,7,6,3]. Titik A (+2 CW): 0 → 2 → 8 → 6 → 0. Titik B (-1 CCW): 7 → 8 → 5 → 2 → 1. Hasilnya adalah [0, 1].',
      ),
      const IqQuestion(
        id: 'ps_18',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 1.95,
        irtDiscrimination: 1.75,
        questionText:
            'Sudut panah bertambah dengan loncatan meningkat (+45°, +90°, +135°, +180°) dan titik aksen berpindah sudut secara berselang-seling. Tentukan panel ke-5:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Akselerasi Sudut + Titik Alternan',
          'frames': [
            {'shape': 'arrow', 'rotation': 45, 'dotPos': 'topLeft'},
            {'shape': 'arrow', 'rotation': 90, 'dotPos': 'bottomRight'},
            {'shape': 'arrow', 'rotation': 180, 'dotPos': 'topLeft'},
            {'shape': 'arrow', 'rotation': 315, 'dotPos': 'bottomRight'},
          ],
        },
        options: [
          'Panah 135° + Titik Kiri Atas',
          'Panah 135° + Titik Kanan Bawah',
          'Panah 90° + Titik Kiri Atas',
          'Panah 225° + Titik Kiri Atas',
          'Panah 45° + Titik Kiri Atas',
        ],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 135, 'dotPos': 'topLeft'},
          {'shape': 'arrow', 'rotation': 135, 'dotPos': 'bottomRight'},
          {'shape': 'arrow', 'rotation': 90, 'dotPos': 'topLeft'},
          {'shape': 'arrow', 'rotation': 225, 'dotPos': 'topLeft'},
          {'shape': 'arrow', 'rotation': 45, 'dotPos': 'topLeft'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Sudut: 45° (+45) → 90° (+90) → 180° (+135) → 315° (+180) → 495° = 135°. Titik aksen bergantian Kiri-Atas ↔ Kanan-Bawah (langkah 5 = Kiri-Atas).',
      ),
      const IqQuestion(
        id: 'ps_19',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 2.10,
        irtDiscrimination: 1.80,
        questionText:
            'Dua jari-jari berputar searah jarum jam dengan kecepatan berbeda (yang satu +90°, yang lain +135°). Pada panel kedua keduanya berhimpit di arah Timur (E). Tentukan posisi panel ke-5:',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Okultasi Dua Jarum',
          'frames': [
            {'shape': 'none', 'segments': ['N', 'NW']},
            {'shape': 'none', 'segments': ['E']},
            {'shape': 'none', 'segments': ['S', 'SW']},
            {'shape': 'none', 'segments': ['W', 'N']},
          ],
        },
        options: [
          'Utara (N) & Tenggara (SE)',
          'Utara (N) & Barat Daya (SW)',
          'Timur (E) & Tenggara (SE)',
          'Utara (N) Saja',
          'Selatan (S) & Tenggara (SE)',
        ],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'SE']},
          {'shape': 'none', 'segments': ['N', 'SW']},
          {'shape': 'none', 'segments': ['E', 'SE']},
          {'shape': 'none', 'segments': ['N']},
          {'shape': 'none', 'segments': ['S', 'SE']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Jarum 1 (+90° CW): N → E → S → W → N. Jarum 2 (+135° CW): NW → E → SW → N → SE. Di panel ke-5 posisinya adalah N dan SE.',
      ),
      const IqQuestion(
        id: 'ps_20',
        category: IqCategory.patternSeries,
        difficulty: 3,
        irtDifficulty: 2.30,
        irtDiscrimination: 1.85,
        questionText:
            'Tiga aturan independen berjalan serentak: Bentuk (periode 3), Arsiran (periode 4), dan Rotasi (+90° CW per langkah). Figur mana yang melengkapi panel ke-5?',
        diagramType: DiagramType.shapeSequenceVisual,
        diagramData: {
          'title': 'Deret Multi-Siklus (3 × 4 × 4)',
          'frames': [
            {'shape': 'triangle', 'fill': 'outline', 'rotation': 0},
            {'shape': 'pentagon', 'fill': 'halfLeft', 'rotation': 90},
            {'shape': 'hexagon', 'fill': 'striped', 'rotation': 180},
            {'shape': 'triangle', 'fill': 'solid', 'rotation': 270},
          ],
        },
        options: [
          'Segilima Polos (0°)',
          'Segilima Penuh (0°)',
          'Segilima Polos (90°)',
          'Segienam Polos (0°)',
          'Segilima Bergaris (0°)',
        ],
        optionVisuals: [
          {'shape': 'pentagon', 'fill': 'outline', 'rotation': 0},
          {'shape': 'pentagon', 'fill': 'solid', 'rotation': 0},
          {'shape': 'pentagon', 'fill': 'outline', 'rotation': 90},
          {'shape': 'hexagon', 'fill': 'outline', 'rotation': 0},
          {'shape': 'pentagon', 'fill': 'striped', 'rotation': 0},
        ],
        correctOptionIndex: 0,
        explanation:
            'Bentuk (periode 3): Segitiga → Segilima → Segienam → Segitiga → Segilima. Arsiran (periode 4): Polos → Separuh → Bergaris → Penuh → Polos. Rotasi: 0° → 90° → 180° → 270° → 0°.',
      ),

      // =======================================================================
      // 4. KLASIFIKASI & TOPOLOGI FIGUR - CFIT (15 Soal)
      // =======================================================================
      const IqQuestion(
        id: 'ra_1',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.90,
        irtDiscrimination: 1.15,
        questionText:
            'Empat dari lima figur di bawah ini memiliki kesamaan jenis bentuk meski diputar atau diarsir berbeda. Temukan SATU figur yang berbeda:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Invariansi Bentuk (CFIT)',
          'subtitle': 'Abaikan rotasi dan isi; fokus pada geometri dasarnya',
        },
        options: [
          'Figur 1',
          'Figur 2',
          'Figur 3',
          'Figur 4',
          'Figur 5',
        ],
        optionVisuals: [
          {'shape': 'pentagon', 'fill': 'outline', 'rotation': 0},
          {'shape': 'triangle', 'fill': 'outline', 'rotation': 0},
          {'shape': 'triangle', 'fill': 'solid', 'rotation': 90},
          {'shape': 'triangle', 'fill': 'striped', 'rotation': 180},
          {'shape': 'triangle', 'fill': 'halfLeft', 'rotation': 270},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur adalah segitiga (3 sisi) dalam berbagai rotasi dan arsiran. Hanya satu figur yang berbentuk segilima (5 sisi).',
      ),
      const IqQuestion(
        id: 'ra_2',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.75,
        irtDiscrimination: 1.15,
        questionText:
            'Temukan SATU figur yang menyimpang dari kesamaan jumlah sisi genap/ganjil:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Simetri & Sisi',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'triangle', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'outline'},
          {'shape': 'diamond', 'fill': 'solid'},
          {'shape': 'hexagon', 'fill': 'outline'},
          {'shape': 'square', 'fill': 'striped'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur memiliki jumlah sisi genap (4 dan 6 sisi), sedangkan satu figur (segitiga) memiliki 3 sisi (ganjil).',
      ),
      const IqQuestion(
        id: 'ra_3',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.65,
        irtDiscrimination: 1.20,
        questionText:
            'Empat figur memuat jumlah elemen yang sama. Pilih satu figur yang jumlahnya berbeda:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Kuantitas Elemen',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'circle', 'fill': 'outline', 'count': 3},
          {'shape': 'circle', 'fill': 'solid', 'count': 2},
          {'shape': 'square', 'fill': 'outline', 'count': 2},
          {'shape': 'triangle', 'fill': 'solid', 'count': 2},
          {'shape': 'diamond', 'fill': 'outline', 'count': 2},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur masing-masing terdiri dari tepat 2 elemen, sedangkan satu figur terdiri dari 3 elemen.',
      ),
      const IqQuestion(
        id: 'ra_4',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.35,
        irtDiscrimination: 1.30,
        questionText:
            'Amati banyaknya segmen garis pada setiap figur. Temukan satu figur yang jumlah ruas garisnya berbeda:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Kompleksitas Garis',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'none', 'segments': ['top', 'right', 'bottom', 'left']},
          {'shape': 'none', 'segments': ['N', 'E', 'S']},
          {'shape': 'none', 'segments': ['top', 'right', 'diag1']},
          {'shape': 'none', 'segments': ['left', 'bottom', 'diag2']},
          {'shape': 'none', 'segments': ['NW', 'NE', 'S']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur dibentuk oleh tepat 3 ruas garis, sedangkan figur bingkai persegi utuh dibentuk oleh 4 ruas garis.',
      ),
      const IqQuestion(
        id: 'ra_5',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.35,
        questionText:
            'Perhatikan hubungan arah panah dan letak titik aksen biru. Satu figur melanggar aturan posisinya:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Relasi Arah & Titik',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'arrow', 'rotation': 0, 'dotPos': 'bottom'},
          {'shape': 'arrow', 'rotation': 0, 'dotPos': 'top'},
          {'shape': 'arrow', 'rotation': 90, 'dotPos': 'right'},
          {'shape': 'arrow', 'rotation': 180, 'dotPos': 'bottom'},
          {'shape': 'arrow', 'rotation': 270, 'dotPos': 'left'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada empat figur yang valid, titik aksen selalu berada di sisi yang ditunjuk oleh ujung panah. Pada satu figur yang menyimpang, panah menunjuk ke atas sementara titik di bawah.',
      ),
      const IqQuestion(
        id: 'ra_6',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.30,
        questionText:
            'Temukan figur yang struktur bagian luar dan dalamnya tidak identik:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Kesebangunan Bersarang',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'layers': [
              {'shape': 'circle', 'fill': 'outline', 'scale': 1.0},
              {'shape': 'triangle', 'fill': 'outline', 'scale': 0.5},
            ]
          },
          {'shape': 'circle', 'fill': 'nested', 'scale': 1.0},
          {'shape': 'square', 'fill': 'nested', 'scale': 1.0},
          {'shape': 'triangle', 'fill': 'nested', 'scale': 1.0},
          {'shape': 'hexagon', 'fill': 'nested', 'scale': 1.0},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur memuat bentuk dalam yang sebangun dengan bentuk luarnya. Hanya satu figur yang memadukan lingkaran di luar dengan segitiga di dalam.',
      ),
      const IqQuestion(
        id: 'ra_7',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 1.35,
        irtDiscrimination: 1.45,
        questionText:
            'Amati susunan 3 titik pada kisi 3×3 di bawah ini. Empat di antaranya membentuk garis lurus; temukan satu yang tidak segaris:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Kolinearitas Spasial',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 1, 4]},
          {'shape': 'none', 'gridDots': [0, 1, 2]},
          {'shape': 'none', 'gridDots': [1, 4, 7]},
          {'shape': 'none', 'gridDots': [0, 4, 8]},
          {'shape': 'none', 'gridDots': [2, 4, 6]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat kisi membentuk garis lurus (horizontal, vertikal, atau diagonal). Hanya kisi [0, 1, 4] yang membentuk sudut L (tidak segaris).',
      ),
      const IqQuestion(
        id: 'ra_8',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 1.50,
        irtDiscrimination: 1.50,
        questionText:
            'Empat figur memiliki simetri putar 180° (bentuk tetap persis sama bila dibalik setengah putaran). Temukan satu figur yang tidak simetris:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Simetri Putar 180°',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'none', 'segments': ['top', 'right', 'diag1']},
          {'shape': 'none', 'segments': ['N', 'S']},
          {'shape': 'none', 'segments': ['NE', 'SW', 'NW', 'SE']},
          {'shape': 'none', 'segments': ['top', 'bottom', 'diag1']},
          {'shape': 'none', 'segments': ['left', 'right', 'hMid']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Jika diputar 180°, garis atas+kanan berpindah menjadi bawah+kiri (berubah). Keempat figur lainnya tetap identik jika diputar 180°.',
      ),
      // --- CFIT Conditions / Topology (7 Soal) ---
      const IqQuestion(
        id: 'ra_9',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.75,
        irtDiscrimination: 1.20,
        questionText:
            'Perhatikan kotak referensi: titik merah berada di DALAM lingkaran dan di DALAM persegi secara bersamaan. Figur mana yang memiliki kondisi topologi yang sama?',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Irisan 2 Bangun (CFIT)',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.40, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.62, 'cy': 0.50, 'r': 0.28},
            ],
            'dots': [
              [0.52, 0.50]
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.42, 'r': 0.30},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.62, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.54]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.50, 'r': 0.22},
              {'kind': 'square', 'cx': 0.72, 'cy': 0.50, 'r': 0.22},
            ],
            'dots': [
              [0.30, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.40, 'cy': 0.50, 'r': 0.28},
              {'kind': 'square', 'cx': 0.64, 'cy': 0.50, 'r': 0.26},
            ],
            'dots': [
              [0.24, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.40, 'cy': 0.50, 'r': 0.28},
              {'kind': 'square', 'cx': 0.64, 'cy': 0.50, 'r': 0.26},
            ],
            'dots': [
              [0.78, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.30, 'r': 0.20},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.74, 'r': 0.20},
            ],
            'dots': [
              [0.50, 0.74]
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Pada referensi, titik berada di irisan (Lingkaran ∩ Persegi). Hanya satu figur yang menempatkan titik di dalam irisan kedua bangun tersebut.',
      ),
      const IqQuestion(
        id: 'ra_10',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.60,
        irtDiscrimination: 1.20,
        questionText:
            'Pada referensi, titik merah berada di DALAM segitiga tetapi di LUAR lingkaran. Pilih figur dengan kondisi yang identik:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Inklusi & Eksklusi',
          'target': {
            'shapes': [
              {'kind': 'triangle', 'cx': 0.44, 'cy': 0.52, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.64, 'cy': 0.54, 'r': 0.24},
            ],
            'dots': [
              [0.34, 0.66]
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'triangle', 'cx': 0.55, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.56, 'r': 0.24},
            ],
            'dots': [
              [0.70, 0.68]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'triangle', 'cx': 0.46, 'cy': 0.50, 'r': 0.30},
              {'kind': 'circle', 'cx': 0.54, 'cy': 0.52, 'r': 0.24},
            ],
            'dots': [
              [0.50, 0.54]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.20},
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.36},
            ],
            'dots': [
              [0.50, 0.52]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'triangle', 'cx': 0.42, 'cy': 0.50, 'r': 0.26},
              {'kind': 'circle', 'cx': 0.70, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.72, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.28},
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.36},
            ],
            'dots': [
              [0.24, 0.50]
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Kondisi yang diminta adalah: di dalam segitiga AND di luar lingkaran. Opsi lain menempatkan titik di dalam lingkaran atau di dalam keduanya.',
      ),
      const IqQuestion(
        id: 'ra_11',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -0.55,
        irtDiscrimination: 1.20,
        questionText:
            'Titik berada tepat di DALAM persegi saja (di luar lingkaran dan segitiga). Pilih figur yang sesuai:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Tiga Bangun',
          'target': {
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.38, 'cy': 0.40, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.62, 'cy': 0.42, 'r': 0.20},
            ],
            'dots': [
              [0.50, 0.72]
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.60, 'cy': 0.62, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.38, 'cy': 0.62, 'r': 0.20},
            ],
            'dots': [
              [0.50, 0.28]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.28},
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.36},
              {'kind': 'triangle', 'cx': 0.64, 'cy': 0.50, 'r': 0.20},
            ],
            'dots': [
              [0.34, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.50, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.38, 'cy': 0.40, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.62, 'cy': 0.42, 'r': 0.20},
            ],
            'dots': [
              [0.38, 0.40]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'circle', 'cx': 0.38, 'cy': 0.40, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.62, 'cy': 0.42, 'r': 0.20},
            ],
            'dots': [
              [0.62, 0.45]
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik harus berada di wilayah eksklusif persegi (tidak berada di dalam lingkaran maupun segitiga).',
      ),
      const IqQuestion(
        id: 'ra_12',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.40,
        irtDiscrimination: 1.30,
        questionText:
            'Dua kondisi berlaku sekaligus: 1 titik di irisan (Lingkaran ∩ Persegi), dan 1 titik di dalam Segitiga saja. Pilih figur yang memenuhi keduanya:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Kondisi Ganda',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.42, 'r': 0.24},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.42, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.22},
            ],
            'dots': [
              [0.48, 0.42],
              [0.50, 0.76],
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.36, 'r': 0.22},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.54, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.26, 'cy': 0.72, 'r': 0.20},
            ],
            'dots': [
              [0.50, 0.44],
              [0.26, 0.76],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.40, 'r': 0.20},
              {'kind': 'square', 'cx': 0.70, 'cy': 0.40, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.20},
            ],
            'dots': [
              [0.30, 0.40],
              [0.50, 0.76],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.42, 'r': 0.24},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.42, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.22},
            ],
            'dots': [
              [0.24, 0.42],
              [0.50, 0.76],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.42, 'r': 0.24},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.42, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.38},
            ],
            'dots': [
              [0.48, 0.42],
              [0.50, 0.78],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.24},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.16},
            ],
            'dots': [
              [0.50, 0.50],
              [0.50, 0.32],
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Hanya Figur 1 yang mempertahankan irisan Lingkaran ∩ Persegi (tanpa segitiga) untuk titik pertama, serta segitiga terpisah untuk titik kedua.',
      ),
      const IqQuestion(
        id: 'ra_13',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.35,
        questionText:
            'Titik merah berada di irisan KETIGA bangun sekaligus (Lingkaran ∩ Persegi ∩ Segitiga). Pilih figur yang sesuai:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Irisan Tiga Himpunan',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.42, 'cy': 0.44, 'r': 0.28},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.44, 'r': 0.26},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.62, 'r': 0.28},
            ],
            'dots': [
              [0.50, 0.52]
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.40, 'r': 0.28},
              {'kind': 'square', 'cx': 0.44, 'cy': 0.56, 'r': 0.26},
              {'kind': 'triangle', 'cx': 0.56, 'cy': 0.56, 'r': 0.28},
            ],
            'dots': [
              [0.50, 0.52]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.44, 'r': 0.22},
              {'kind': 'square', 'cx': 0.64, 'cy': 0.44, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.22},
            ],
            'dots': [
              [0.50, 0.52]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.42, 'cy': 0.44, 'r': 0.28},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.44, 'r': 0.26},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.80, 'r': 0.16},
            ],
            'dots': [
              [0.50, 0.44]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.50, 'r': 0.24},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.70, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.40, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
              {'kind': 'square', 'cx': 0.38, 'cy': 0.50, 'r': 0.18},
              {'kind': 'triangle', 'cx': 0.68, 'cy': 0.50, 'r': 0.18},
            ],
            'dots': [
              [0.38, 0.50]
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Ketiga bangun saling beririsan di pusat dan titik merah berada di dalam ketiga bangun tersebut secara bersamaan.',
      ),
      const IqQuestion(
        id: 'ra_14',
        category: IqCategory.relationalAnalogy,
        difficulty: 2,
        irtDifficulty: 0.55,
        irtDiscrimination: 1.35,
        questionText:
            'Titik berada di dalam Lingkaran dan Segitiga, tetapi di LUAR Persegi. Pilih figur yang memenuhi aturan tersebut:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Irisan Parsial',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.42, 'cy': 0.54, 'r': 0.30},
              {'kind': 'triangle', 'cx': 0.48, 'cy': 0.44, 'r': 0.28},
              {'kind': 'square', 'cx': 0.68, 'cy': 0.52, 'r': 0.20},
            ],
            'dots': [
              [0.38, 0.48]
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.58, 'cy': 0.54, 'r': 0.28},
              {'kind': 'triangle', 'cx': 0.52, 'cy': 0.44, 'r': 0.26},
              {'kind': 'square', 'cx': 0.26, 'cy': 0.50, 'r': 0.18},
            ],
            'dots': [
              [0.58, 0.48]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.26},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
            ],
            'dots': [
              [0.50, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.50, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.70, 'cy': 0.50, 'r': 0.22},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.22},
            ],
            'dots': [
              [0.30, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.42, 'cy': 0.54, 'r': 0.30},
              {'kind': 'triangle', 'cx': 0.48, 'cy': 0.44, 'r': 0.28},
              {'kind': 'square', 'cx': 0.46, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.46, 0.50]
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.58, 'cy': 0.54, 'r': 0.28},
              {'kind': 'triangle', 'cx': 0.28, 'cy': 0.44, 'r': 0.20},
              {'kind': 'square', 'cx': 0.58, 'cy': 0.54, 'r': 0.16},
            ],
            'dots': [
              [0.64, 0.54]
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik berada di dalam irisan Lingkaran dan Segitiga, namun di luar wilayah Persegi.',
      ),
      const IqQuestion(
        id: 'ra_15',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 1.50,
        irtDiscrimination: 1.55,
        questionText:
            'Dua kondisi wajib: Titik A di (Lingkaran ∩ Persegi) di luar Segitiga; Titik B di (Lingkaran ∩ Segitiga) di luar Persegi. Pilih figur yang valid:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Irisan Selektif',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.32, 'cy': 0.36, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.68, 'cy': 0.66, 'r': 0.22},
            ],
            'dots': [
              [0.36, 0.40],
              [0.64, 0.64],
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.68, 'cy': 0.36, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.32, 'cy': 0.66, 'r': 0.22},
            ],
            'dots': [
              [0.64, 0.40],
              [0.36, 0.64],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.26},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.42],
              [0.50, 0.58],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.20},
              {'kind': 'square', 'cx': 0.24, 'cy': 0.50, 'r': 0.16},
              {'kind': 'triangle', 'cx': 0.76, 'cy': 0.50, 'r': 0.16},
            ],
            'dots': [
              [0.24, 0.50],
              [0.76, 0.50],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.36, 'cy': 0.50, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.36, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.36, 0.48],
              [0.36, 0.54],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.34, 'r': 0.22},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.68, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.24},
            ],
            'dots': [
              [0.50, 0.64],
              [0.50, 0.44],
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Lingkaran beririsan secara terpisah dengan Persegi di kanan-atas (titik A) dan dengan Segitiga di kiri-bawah (titik B), tanpa saling tumpang tindih.',
      ),
      const IqQuestion(
        id: 'ra_16',
        category: IqCategory.relationalAnalogy,
        difficulty: 1,
        irtDifficulty: -1.50,
        irtDiscrimination: 1.35,
        questionText:
            'Empat figur memiliki bentuk dasar yang sama meskipun arsirannya berbeda. Temukan satu figur yang berbeda:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Bentuk Dasar',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'square', 'fill': 'outline'},
          {'shape': 'circle', 'fill': 'outline'},
          {'shape': 'circle', 'fill': 'solid'},
          {'shape': 'circle', 'fill': 'striped'},
          {'shape': 'circle', 'fill': 'halfLeft'},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur berbentuk lingkaran dalam berbagai arsiran; hanya satu figur berbentuk persegi.',
      ),
      const IqQuestion(
        id: 'ra_17',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 1.70,
        irtDiscrimination: 1.65,
        questionText:
            'Empat dari lima kisi 3×3 di bawah ini memiliki 4 titik yang membentuk blok persegi 2×2. Temukan satu figur yang tidak membentuk persegi 2×2:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Konfigurasi Blok 2×2',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'none', 'gridDots': [0, 1, 5, 8]},
          {'shape': 'none', 'gridDots': [0, 1, 3, 4]},
          {'shape': 'none', 'gridDots': [1, 2, 4, 5]},
          {'shape': 'none', 'gridDots': [3, 4, 6, 7]},
          {'shape': 'none', 'gridDots': [4, 5, 7, 8]},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat kisi membentuk blok persegi 2×2 di salah satu kuadran kisi. Kisi [0, 1, 5, 8] membentuk jalur zig-zag yang tidak membentuk persegi.',
      ),
      const IqQuestion(
        id: 'ra_18',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 1.95,
        irtDiscrimination: 1.75,
        questionText:
            'Dua kondisi wajib: 1 titik di (Lingkaran ∩ Persegi) di luar Segitiga, dan 1 titik di dalam Segitiga saja. Pilih figur yang memenuhi keduanya:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Irisan & Wilayah Eksklusif',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.38, 'r': 0.22},
              {'kind': 'square', 'cx': 0.56, 'cy': 0.38, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.22},
            ],
            'dots': [
              [0.46, 0.38],
              [0.50, 0.78],
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.62, 'cy': 0.42, 'r': 0.22},
              {'kind': 'square', 'cx': 0.42, 'cy': 0.42, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.30, 'cy': 0.72, 'r': 0.20},
            ],
            'dots': [
              [0.52, 0.42],
              [0.30, 0.76],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.30},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.26},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.50, 'r': 0.34},
            ],
            'dots': [
              [0.50, 0.50],
              [0.50, 0.24],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.40, 'r': 0.20},
              {'kind': 'square', 'cx': 0.70, 'cy': 0.40, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.20},
            ],
            'dots': [
              [0.30, 0.40],
              [0.50, 0.74],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.36, 'r': 0.22},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.54, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.48, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.44],
              [0.50, 0.66],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.36, 'cy': 0.38, 'r': 0.22},
              {'kind': 'square', 'cx': 0.56, 'cy': 0.38, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.50, 'cy': 0.72, 'r': 0.22},
            ],
            'dots': [
              [0.24, 0.38],
              [0.50, 0.76],
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Titik pertama berada tepat di irisan Lingkaran ∩ Persegi di luar Segitiga; titik kedua berada murni di dalam Segitiga.',
      ),
      const IqQuestion(
        id: 'ra_19',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 2.10,
        irtDiscrimination: 1.80,
        questionText:
            'Empat dari lima figur merupakan hasil rotasi dari bentuk kipas sudut yang identik (sudut 45° berurutan). Temukan satu figur yang sudutnya berbeda:',
        diagramType: DiagramType.visualClassification,
        diagramData: {
          'title': 'Klasifikasi Invariansi Rotasi 2D',
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {'shape': 'none', 'segments': ['N', 'E', 'S']},
          {'shape': 'none', 'segments': ['N', 'NE', 'E']},
          {'shape': 'none', 'segments': ['E', 'SE', 'S']},
          {'shape': 'none', 'segments': ['S', 'SW', 'W']},
          {'shape': 'none', 'segments': ['W', 'NW', 'N']},
        ],
        correctOptionIndex: 0,
        explanation:
            'Empat figur memiliki tiga jari-jari dengan jarak sudut 45° (total rentang 90°), hanya diputar 90°, 180°, atau 270°. Figur [N, E, S] merentang 180° penuh.',
      ),
      const IqQuestion(
        id: 'ra_20',
        category: IqCategory.relationalAnalogy,
        difficulty: 3,
        irtDifficulty: 2.30,
        irtDiscrimination: 1.85,
        questionText:
            'Tiga kondisi simultan: 1 titik di Lingkaran saja, 1 titik di irisan KETIGA bangun, dan 1 titik di (Persegi ∩ Segitiga) di luar Lingkaran. Pilih figur yang tepat:',
        diagramType: DiagramType.topologyCondition,
        diagramData: {
          'title': 'Topologi Kompleks 3 Titik',
          'target': {
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.38, 'r': 0.28},
              {'kind': 'square', 'cx': 0.42, 'cy': 0.58, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.58, 'cy': 0.58, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.20],
              [0.50, 0.52],
              [0.50, 0.72],
            ],
          },
        },
        options: ['Figur 1', 'Figur 2', 'Figur 3', 'Figur 4', 'Figur 5'],
        optionVisuals: [
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.62, 'r': 0.28},
              {'kind': 'square', 'cx': 0.42, 'cy': 0.42, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.58, 'cy': 0.42, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.80],
              [0.50, 0.48],
              [0.50, 0.28],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.38, 'r': 0.28},
              {'kind': 'square', 'cx': 0.36, 'cy': 0.62, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.64, 'cy': 0.62, 'r': 0.22},
            ],
            'dots': [
              [0.50, 0.20],
              [0.50, 0.56],
              [0.64, 0.68],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.38, 'r': 0.28},
              {'kind': 'square', 'cx': 0.42, 'cy': 0.58, 'r': 0.24},
              {'kind': 'triangle', 'cx': 0.58, 'cy': 0.58, 'r': 0.26},
            ],
            'dots': [
              [0.50, 0.20],
              [0.32, 0.58],
              [0.68, 0.58],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.50, 'cy': 0.50, 'r': 0.36},
              {'kind': 'square', 'cx': 0.44, 'cy': 0.50, 'r': 0.20},
              {'kind': 'triangle', 'cx': 0.56, 'cy': 0.50, 'r': 0.20},
            ],
            'dots': [
              [0.24, 0.50],
              [0.50, 0.50],
              [0.50, 0.60],
            ],
          },
          {
            'type': 'topology',
            'shapes': [
              {'kind': 'circle', 'cx': 0.30, 'cy': 0.50, 'r': 0.22},
              {'kind': 'square', 'cx': 0.50, 'cy': 0.50, 'r': 0.22},
              {'kind': 'triangle', 'cx': 0.70, 'cy': 0.50, 'r': 0.22},
            ],
            'dots': [
              [0.22, 0.50],
              [0.50, 0.50],
              [0.62, 0.50],
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Figur 1 memutar konfigurasi secara vertikal namun mempertahankan ketiga wilayah topologi secara persis: Lingkaran eksklusif di bawah, irisan tiga bangun di pusat, dan (Persegi ∩ Segitiga) di atas luar lingkaran.',
      ),

      // =======================================================================
      // 5. DEDUKSI & EKUIVALENSI LOGIS (15 Soal: Figure Weights & Logika Formal)
      // =======================================================================
      const IqQuestion(
        id: 'pd_1',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.90,
        irtDiscrimination: 1.15,
        questionText:
            'Amati dua neraca seimbang berikut. Kombinasi bentuk manakah yang menyeimbangkan neraca ketiga?',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Simbolik (Figure Weights)',
          'scales': [
            {
              'left': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '3 Lingkaran',
          '2 Lingkaran',
          '4 Lingkaran',
          '2 Segitiga',
          '1 Persegi + 1 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Dari neraca 1: 1 Segitiga = 2 Lingkaran. Maka 1 Lingkaran + 1 Segitiga = 1 Lingkaran + 2 Lingkaran = 3 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_2',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.80,
        irtDiscrimination: 1.15,
        questionText:
            'Tentukan kombinasi bentuk yang tepat untuk menyeimbangkan neraca ketiga:',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Simbolik 2',
          'scales': [
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '5 Lingkaran',
          '4 Lingkaran',
          '3 Lingkaran',
          '2 Persegi',
          '1 Segitiga + 1 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            '1 Persegi = 2 Lingkaran dan 1 Segitiga = 3 Lingkaran. Gabungan keduanya = 2 + 3 = 5 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_3',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.75,
        irtDiscrimination: 1.20,
        questionText:
            'Berdasarkan dua neraca seimbang berikut, 1 Belah Ketupat setara dengan berapa Lingkaran?',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Substitusi Berantai',
          'scales': [
            {
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '4 Lingkaran',
          '2 Lingkaran',
          '3 Lingkaran',
          '5 Lingkaran',
          '1 Segitiga + 1 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            '1 Ketupat = 2 Segitiga, dan setiap Segitiga = 2 Lingkaran. Maka 1 Ketupat = 2 × 2 = 4 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_4',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.35,
        irtDiscrimination: 1.30,
        questionText:
            'Selesaikan ekuivalensi simbolik pada neraca berikut untuk menggantikan tanda tanya (?):',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Eliminasi Simbol',
          'scales': [
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '4 Lingkaran',
          '3 Lingkaran',
          '5 Lingkaran',
          '2 Persegi',
          '1 Persegi + 1 Segitiga',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Dari neraca 1 & 2: Segitiga + Lingkaran = 3 Lingkaran → 1 Segitiga = 2 Lingkaran. Jadi 2 Segitiga = 4 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_5',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.45,
        irtDiscrimination: 1.35,
        questionText:
            'Pilih kombinasi yang menyeimbangkan neraca ketiga berdasarkan kesetaraan bobot berikut:',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Rasio Simbolik',
          'scales': [
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '6 Lingkaran (2× 3 Lingkaran)',
          '4 Lingkaran',
          '5 Lingkaran',
          '3 Persegi',
          '1 Segitiga + 1 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Karena 2 Persegi = 3 Lingkaran dan 1 Segitiga = 2 Persegi, maka sisi kiri (1 Segitiga + 2 Persegi) setara dengan 1 Segitiga + 3 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_6',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 1.40,
        irtDiscrimination: 1.50,
        questionText:
            'Analisis sistem 3 neraca seimbang berikut. Kombinasi manakah yang setara dengan 1 Persegi?',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Sistem 3 Persamaan',
          'scales': [
            {
              'left': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'left': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '3 Lingkaran',
          '2 Lingkaran',
          '4 Lingkaran',
          '2 Segitiga',
          '1 Segitiga + 2 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Substitusi Persegi = Lingkaran + Segitiga ke neraca 2: 2 Lingkaran + Segitiga = 2 Segitiga → 1 Segitiga = 2 Lingkaran. Maka 1 Persegi = 1 + 2 = 3 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_7',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 1.50,
        irtDiscrimination: 1.50,
        questionText:
            'Dari dua neraca berikut, tentukan beban yang menyeimbangkan 1 Belah Ketupat + 1 Segitiga:',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Relasional Lanjutan',
          'scales': [
            {
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '1 Segitiga + 2 Lingkaran',
          '1 Segitiga + 1 Lingkaran',
          '2 Segitiga + 1 Lingkaran',
          '2 Persegi',
          '3 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Substitusi Persegi = Segitiga + Lingkaran ke neraca pertama: Ketupat = (Segitiga + Lingkaran) + Lingkaran = 1 Segitiga + 2 Lingkaran.',
      ),
      // --- Deduksi Logika Formal Netral Budaya (8 Soal) ---
      const IqQuestion(
        id: 'pd_8',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.85,
        irtDiscrimination: 1.15,
        questionText:
            'Aturan sistem: "Jika tombol X ditekan, maka lampu Y menyala."\nKondisi saat ini: "Lampu Y padam (tidak menyala)."\n\nKesimpulan yang PASTI BENAR adalah:',
        options: [
          'Tombol X tidak ditekan.',
          'Tombol X ditekan dua kali.',
          'Lampu Y baru saja dimatikan tombol lain.',
          'Tombol X akan segera ditekan.',
          'Tidak dapat ditentukan.',
        ],
        correctOptionIndex: 0,
        explanation:
            'Aturan Modus Tollens: Jika P → Q dan diketahui ~Q (lampu Y tidak menyala), maka ~P pasti benar (tombol X tidak ditekan).',
      ),
      const IqQuestion(
        id: 'pd_9',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.70,
        irtDiscrimination: 1.20,
        questionText:
            'Empat objek P, Q, R, dan S memiliki tinggi berbeda:\n• P lebih tinggi dari Q\n• S lebih pendek dari R\n• R lebih pendek dari Q\n\nObjek manakah yang PALING TINGGI?',
        options: ['P', 'Q', 'R', 'S', 'P dan R sama tinggi'],
        correctOptionIndex: 0,
        explanation:
            'Urutan dari tertinggi ke terpendek: P > Q > R > S. Objek paling tinggi adalah P.',
      ),
      const IqQuestion(
        id: 'pd_10',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -0.60,
        irtDiscrimination: 1.20,
        questionText:
            'Seluruh elemen himpunan X berada di dalam himpunan Y. Sebagian elemen himpunan X berada di dalam himpunan Z.\n\nPernyataan manakah yang PASTI BENAR?',
        diagramType: DiagramType.vennLogicVisual,
        diagramData: {
          'title': 'Relasi Himpunan X, Y, Z',
          'labels': ['Y (memuat X)', 'Z'],
        },
        options: [
          'Sebagian elemen Y berada di dalam himpunan Z.',
          'Seluruh elemen Z berada di dalam himpunan X.',
          'Tidak ada elemen Y di dalam himpunan Z.',
          'Seluruh elemen Y berada di dalam himpunan Z.',
          'Elemen di luar Y pasti berada di Z.',
        ],
        correctOptionIndex: 0,
        explanation:
            'Karena seluruh X merupakan bagian dari Y dan ada sebagian X yang masuk ke Z, maka irisan tersebut otomatis juga merupakan bagian dari Y.',
      ),
      const IqQuestion(
        id: 'pd_11',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.35,
        irtDiscrimination: 1.30,
        questionText:
            'Empat posisi duduk melingkar ditempati oleh A, B, C, dan D:\n• A duduk tepat berhadapan dengan C\n• B duduk tepat di sebelah kanan A\n\nSiapakah yang duduk tepat di sebelah kiri C?',
        options: ['B', 'A', 'D', 'A atau D', 'Tidak dapat ditentukan'],
        correctOptionIndex: 0,
        explanation:
            'Pada lingkaran 4 orang, arah "kanan" dari seseorang mengarah ke titik yang sama dengan "kiri" dari orang yang berhadapan dengannya. Jadi di sebelah kiri C adalah B.',
      ),
      const IqQuestion(
        id: 'pd_12',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.50,
        irtDiscrimination: 1.35,
        questionText:
            'Sebuah penanda tersembunyi di salah satu dari 3 kotak:\n• Kotak 1: "Penanda tidak ada di sini."\n• Kotak 2: "Penanda ada di Kotak 3."\n• Kotak 3: "Pernyataan Kotak 2 benar."\n\nJika TEPAT SATU pernyataan yang benar, di mana penanda berada?',
        options: [
          'Kotak 2',
          'Kotak 1',
          'Kotak 3',
          'Kotak 1 atau Kotak 3',
          'Tidak di ketiganya',
        ],
        correctOptionIndex: 0,
        explanation:
            'Uji tiap kemungkinan:\n• Jika di Kotak 1 → 0 benar.\n• Jika di Kotak 3 → 3 benar.\n• Jika di Kotak 2 → Kotak 1 benar, Kotak 2 salah, Kotak 3 salah (tepat 1 benar).',
      ),
      const IqQuestion(
        id: 'pd_13',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.40,
        irtDiscrimination: 1.30,
        questionText:
            'Sebuah indikator berada dalam kondisi MATI. Menekan salah satu dari 3 tombol pembalik (A, B, C) akan membalik statusnya (Mati ↔ Nyala).\nJika A ditekan 3 kali, B ditekan 2 kali, dan C ditekan 1 kali, apa status akhir indikator?',
        options: [
          'Tetap Mati',
          'Menyala',
          'Berkedip',
          'Tergantung urutan tombol',
          'Tidak dapat ditentukan',
        ],
        correctOptionIndex: 0,
        explanation:
            'Total penekanan adalah 3 + 2 + 1 = 6 kali (bilangan genap). Setiap jumlah pembalikan genap selalu mengembalikan indikator ke status awalnya (Mati).',
      ),
      const IqQuestion(
        id: 'pd_14',
        category: IqCategory.problemDeduction,
        difficulty: 2,
        irtDifficulty: 0.55,
        irtDiscrimination: 1.35,
        questionText:
            'Diketahui aturan logika berantai:\n1. Jika kondisi P terjadi, kondisi Q pasti terjadi.\n2. Jika kondisi Q terjadi, kondisi R TIDAK terjadi.\n3. Saat ini kondisi R benar-benar terjadi.\n\nKesimpulan mutlak yang paling tepat adalah:',
        options: [
          'Kondisi P tidak terjadi.',
          'Kondisi Q pasti terjadi.',
          'Kondisi P dan Q terjadi bersamaan.',
          'Kondisi R memicu kondisi P.',
          'Tidak dapat ditarik kesimpulan.',
        ],
        correctOptionIndex: 0,
        explanation:
            'R terjadi → dari aturan (2), Q pasti tidak terjadi → dari aturan (1), P pasti tidak terjadi.',
      ),
      const IqQuestion(
        id: 'pd_15',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 1.45,
        irtDiscrimination: 1.50,
        questionText:
            'Ada dua tipe agen logika: Tipe J (selalu berkata benar) dan Tipe P (selalu berkata bohong).\nAnda bertemu dua agen, X dan Y. Agen X berkata: "Setidaknya satu dari kami adalah Tipe P."\n\nApa tipe sebenarnya dari X dan Y?',
        options: [
          'X adalah Tipe J, Y adalah Tipe P',
          'Keduanya Tipe P',
          'Keduanya Tipe J',
          'X adalah Tipe P, Y adalah Tipe J',
          'Mustahil ditentukan',
        ],
        correctOptionIndex: 0,
        explanation:
            'Jika X adalah Tipe P (pembohong), ucapannya ("setidaknya satu dari kami pembohong") akan bernilai benar—kontradiksi. Jadi X pasti Tipe J (jujur). Karena ucapannya benar, maka Y pasti Tipe P.',
      ),
      const IqQuestion(
        id: 'pd_16',
        category: IqCategory.problemDeduction,
        difficulty: 1,
        irtDifficulty: -1.50,
        irtDiscrimination: 1.35,
        questionText:
            'Berdasarkan neraca pertama, kombinasi manakah yang menyeimbangkan 2 Persegi?',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Simbolik Dasar',
          'scales': [
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '4 Lingkaran',
          '2 Lingkaran',
          '3 Lingkaran',
          '5 Lingkaran',
          '1 Persegi + 1 Lingkaran',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation: 'Karena 1 Persegi = 2 Lingkaran, maka 2 Persegi = 4 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_17',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 1.75,
        irtDiscrimination: 1.65,
        questionText:
            'Dari sistem tiga neraca berikut, 1 Belah Ketupat setara dengan berapa Lingkaran?',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Substitusi 3 Tingkat',
          'scales': [
            {
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '5 Lingkaran',
          '4 Lingkaran',
          '3 Lingkaran',
          '6 Lingkaran',
          '2 Persegi',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            '1 Persegi = 2 Lingkaran → 1 Segitiga = 2 + 1 = 3 Lingkaran → 1 Ketupat = 3 + 2 = 5 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_18',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 1.95,
        irtDiscrimination: 1.75,
        questionText:
            'Tiga agen (X, Y, Z) masing-masing bertipe J (selalu jujur) atau P (selalu berbohong):\n• X berkata: "Y adalah Tipe P."\n• Y berkata: "X dan Z memiliki tipe yang sama."\n• Z berkata: "X adalah Tipe P."\n\nSusunan tipe yang PASTI benar untuk (X, Y, Z) adalah:',
        options: [
          'X = J, Y = P, Z = P',
          'X = P, Y = J, Z = P',
          'X = J, Y = J, Z = P',
          'X = P, Y = P, Z = J',
          'X = J, Y = P, Z = J',
        ],
        correctOptionIndex: 0,
        explanation:
            'Uji hipotesis:\n• Jika X = P → maka Y = J → dari ucapan Y, Z = X = P → namun ucapan Z ("X adalah P") menjadi benar, kontradiksi bagi P.\n• Jika X = J → maka Y = P → ucapan Y salah sehingga Z ≠ X → Z = P → ucapan Z ("X adalah P") salah (konsisten dengan P). Jadi X=J, Y=P, Z=P.',
      ),
      const IqQuestion(
        id: 'pd_19',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 2.15,
        irtDiscrimination: 1.80,
        questionText:
            'Pecahkan sistem tiga neraca berikut untuk menentukan nilai 1 Persegi:',
        diagramType: DiagramType.figureWeights,
        diagramData: {
          'title': 'Neraca Sistem Simbolik Kompleks',
          'scales': [
            {
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
              'right': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
              ],
            },
            {
              'left': [
                {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
            },
            {
              'left': [
                {'shape': 'diamond', 'fill': 'solid'},
              ],
              'right': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
                {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              ],
            },
            {
              'target': true,
              'left': [
                {'shape': 'square', 'fill': 'solid', 'color': 'emerald'},
              ],
              'right': [],
            },
          ],
        },
        options: [
          '4 Lingkaran',
          '3 Lingkaran',
          '5 Lingkaran',
          '2 Lingkaran',
          '1 Segitiga',
        ],
        optionVisuals: [
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
              {'shape': 'circle', 'fill': 'solid', 'color': 'accent'},
            ],
          },
          {
            'type': 'balanceSet',
            'items': [
              {'shape': 'triangle', 'fill': 'solid', 'color': 'amber'},
            ],
          },
        ],
        correctOptionIndex: 0,
        explanation:
            'Substitusi neraca 2 (■ = ▲ + ●) ke neraca 3 menghasilkan ◆ = ▲ + 2●. Masukkan ke neraca 1: (▲ + 2●) + ● = 2▲ → ▲ = 3●. Maka ■ = 3● + ● = 4 Lingkaran.',
      ),
      const IqQuestion(
        id: 'pd_20',
        category: IqCategory.problemDeduction,
        difficulty: 3,
        irtDifficulty: 2.30,
        irtDiscrimination: 1.85,
        questionText:
            'Empat simbol (A, B, C, D) menempati slot berurutan 1, 2, 3, 4 (dari kiri ke kanan) dengan aturan:\n1. A tidak boleh di slot 1 maupun slot 4.\n2. B tepat di sebelah kanan A.\n3. C berada di sebelah kiri D (nomor slot C < D).\n\nPernyataan manakah yang PASTI BENAR untuk semua susunan yang valid?',
        options: [
          'Slot 1 pasti ditempati oleh C.',
          'Slot 4 pasti ditempati oleh D.',
          'Slot 2 pasti ditempati oleh A.',
          'Slot 3 pasti ditempati oleh B.',
          'B dan C selalu bersebelahan.',
        ],
        correctOptionIndex: 0,
        explanation:
            'Karena A hanya boleh di slot 2 atau 3 dan B tepat di kanannya:\n• Jika A=2, B=3 → tersisa {1,4}, sehingga C=1 dan D=4 [C,A,B,D].\n• Jika A=3, B=4 → tersisa {1,2}, sehingga C=1 dan D=2 [C,D,A,B].\nPada kedua susunan valid tersebut, Slot 1 SELALU ditempati oleh C.',
      ),
    ];
}
