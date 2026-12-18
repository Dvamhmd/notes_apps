import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/iq_test_model.dart';

/// Widget utama untuk merender diagram visual pada soal tes IQ.
class IqDiagramWidget extends StatelessWidget {
  final DiagramType diagramType;
  final Map<String, dynamic>? diagramData;

  const IqDiagramWidget({
    super.key,
    required this.diagramType,
    this.diagramData,
  });

  @override
  Widget build(BuildContext context) {
    if (diagramType == DiagramType.none) {
      return const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: _buildDiagramContent(),
        ),
      ),
    );
  }

  Widget _buildDiagramContent() {
    switch (diagramType) {
      case DiagramType.ravenMatrix3x3:
        return _buildMatrix(3);
      case DiagramType.ravenMatrix2x2:
        return _buildMatrix(2);
      case DiagramType.shapeSequenceVisual:
        return _buildVisualSequence();
      case DiagramType.visualClassification:
        return _buildClassificationBanner();
      case DiagramType.topologyCondition:
        return _buildTopologyTarget();
      case DiagramType.figureWeights:
      case DiagramType.scaleBalanceVisual:
        return _buildFigureWeights();
      case DiagramType.gridRotationVisual:
        return _buildGridRotation();
      case DiagramType.diceNetVisual:
        return _buildDiceNet();
      case DiagramType.geometricCountVisual:
        return _buildIsometricCubes();
      case DiagramType.paperFoldVisual:
        return _buildPaperFold();
      case DiagramType.gearRotationVisual:
        return _buildGearRotation();
      case DiagramType.vennLogicVisual:
        return _buildVennLogic();
      case DiagramType.none:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBadgeTitle(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF4F46E5),
        ),
      ),
    );
  }

  Widget _buildMatrix(int size) {
    final grid = (diagramData?['grid'] as List?) ?? [];
    final title = diagramData?['title'] as String? ??
        (size == 3 ? 'Matriks Logika 3 × 3' : 'Matriks Logika 2 × 2');
    final cellSize = size == 3 ? 68.0 : 78.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            children: grid.map((row) {
              final rowList = row as List;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: rowList.map((cell) {
                  final isTarget = cell == '?' ||
                      (cell is Map && cell['target'] == true);
                  return Container(
                    width: cellSize,
                    height: cellSize,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isTarget
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isTarget
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFCBD5E1),
                        width: isTarget ? 2.0 : 1.0,
                      ),
                    ),
                    child: Center(
                      child: isTarget
                          ? const Text(
                              '?',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFD97706),
                              ),
                            )
                          : _renderCellContent(cell, cellSize - 12),
                    ),
                  );
                }).toList(),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _renderCellContent(dynamic cell, double size) {
    if (cell is Map) {
      return IqGlyphBox(
        spec: Map<String, dynamic>.from(cell),
        size: size,
      );
    }
    return Text(
      cell.toString(),
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Color(0xFF1E293B),
      ),
    );
  }

  Widget _buildVisualSequence() {
    final frames = (diagramData?['frames'] as List?) ?? [];
    final title = diagramData?['title'] as String? ?? 'Deret Transformasi Visual';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...frames.asMap().entries.map((entry) {
                final frame = entry.value;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: _renderCellContent(frame, 48),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFF94A3B8),
                        size: 16,
                      ),
                    ),
                  ],
                );
              }),
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFF59E0B),
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Text(
                    '?',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClassificationBanner() {
    final title =
        diagramData?['title'] as String? ?? 'Temukan 1 Figur yang Berbeda (Odd-One-Out)';
    final subtitle = diagramData?['subtitle'] as String? ??
        'Empat figur mengikuti aturan geometris yang sama. Pilih satu figur yang menyimpang.';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.filter_none_rounded, color: Color(0xFF3B82F6), size: 28),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopologyTarget() {
    final title =
        diagramData?['title'] as String? ?? 'Kondisi Topologi Referensi';
    final target = (diagramData?['target'] as Map?) ?? {};

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          width: 130,
          height: 130,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
          ),
          child: IqTopologyBox(
            spec: Map<String, dynamic>.from(target),
            size: 112,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih figur di bawah yang memungkinkan posisi titik identik',
          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _buildFigureWeights() {
    final scales = (diagramData?['scales'] as List?) ?? [];
    final title = diagramData?['title'] as String? ?? 'Neraca Ekuivalensi Simbolik';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 12),
        ...scales.asMap().entries.map((entry) {
          final scale = Map<String, dynamic>.from(entry.value as Map);
          final leftItems = (scale['left'] as List?) ?? [];
          final rightItems = (scale['right'] as List?) ?? [];
          final isTarget = scale['target'] == true;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isTarget
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFCBD5E1),
                width: isTarget ? 1.8 : 1.0,
              ),
            ),
            child: CustomPaint(
              painter: _BalanceBeamFramePainter(isTarget: isTarget),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildPanItems(leftItems),
                    const SizedBox(width: 26),
                    isTarget
                        ? Container(
                            width: 68,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFF59E0B)),
                            ),
                            child: const Center(
                              child: Text(
                                '?',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ),
                          )
                        : _buildPanItems(rightItems),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPanItems(List items) {
    return Container(
      constraints: const BoxConstraints(minWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: items.map((item) {
          final spec = Map<String, dynamic>.from(item as Map);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: IqGlyphBox(spec: spec, size: 24),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGridRotation() {
    final steps = (diagramData?['rotations'] as List?)?.cast<String>() ??
        ['+90° (Searah)', '-180° (Berlawanan)', '+45° (Searah)'];
    final startAngleDeg = (diagramData?['startAngle'] as num?)?.toDouble() ?? 0.0;
    final title = diagramData?['title'] as String? ?? 'Transformasi Rotasi Sudut';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 82,
                height: 82,
                child: CustomPaint(
                  painter: _CompassDialPainter(startAngleDeg: startAngleDeg),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: steps
                    .map(
                      (step) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.rotate_right_rounded,
                              size: 15,
                              color: Color(0xFF4F46E5),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              step,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDiceNet() {
    final title = diagramData?['title'] as String? ?? 'Jaring-Jaring Kubus (Cross Net)';
    final faces = (diagramData?['faces'] as List?) ??
        ['1', '2', '3', '5', '4', '?']; // [top, left, front, right, back, bottom]

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: SizedBox(
            width: 180,
            height: 140,
            child: CustomPaint(
              painter: _CubeCrossNetPainter(faces: faces),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIsometricCubes() {
    final title = diagramData?['title'] as String? ?? 'Struktur Kubus 3D Isometrik';
    final subtitle = diagramData?['subtitle'] as String? ?? '';
    final cubeSize = diagramData?['cubeSize'] as int?;
    final heights = (diagramData?['heights'] as List?)
        ?.map((r) => List<int>.from(r as List))
        .toList();
    final cutCorner = diagramData?['cutCorner'] == true;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Column(
            children: [
              SizedBox(
                width: 190,
                height: 160,
                child: CustomPaint(
                  painter: _IsometricCubePainter(
                    cubeSize: cubeSize,
                    heights: heights,
                    cutCorner: cutCorner,
                  ),
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaperFold() {
    final title = diagramData?['title'] as String? ?? 'Simulasi Lipatan Kertas';
    final folds = (diagramData?['folds'] as List?)?.cast<String>() ?? ['right', 'bottom'];
    final punches = (diagramData?['punches'] as List?) ?? [
      [0.5, 0.5]
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: SizedBox(
            width: 240,
            height: 76,
            child: CustomPaint(
              painter: _PaperFoldPainter(folds: folds, punches: punches),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGearRotation() {
    final title = diagramData?['title'] as String? ?? 'Rantai Roda Gigi Bertautan';
    final count = (diagramData?['gearCount'] as int?) ?? 2;
    final clockwiseFirst = diagramData?['clockwiseFirst'] != false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: SizedBox(
            width: math.min(270.0, count * 70.0 + 20),
            height: 82,
            child: CustomPaint(
              painter: _GearChainPainter(
                gearCount: count,
                clockwiseFirst: clockwiseFirst,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVennLogic() {
    final title = diagramData?['title'] as String? ?? 'Diagram Himpunan Logika';
    final labels = (diagramData?['labels'] as List?)?.cast<String>() ?? ['P', 'Q', 'R'];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBadgeTitle(title),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: SizedBox(
            width: 190,
            height: 115,
            child: CustomPaint(
              painter: _VennDiagramPainter(labels: labels),
            ),
          ),
        ),
      ],
    );
  }
}

/// Merender satu opsi visual (glyph, topologi, atau kombinasi neraca simbolik)
/// untuk digunakan pada pilihan ganda A-E.
class IqOptionVisualWidget extends StatelessWidget {
  final Map<String, dynamic> spec;
  final double size;

  const IqOptionVisualWidget({
    super.key,
    required this.spec,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final type = spec['type'] as String? ?? 'glyph';
    if (type == 'topology') {
      return IqTopologyBox(spec: spec, size: size);
    }
    if (type == 'balanceSet') {
      final items = (spec['items'] as List?) ?? [];
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: items
            .map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: IqGlyphBox(
                  spec: Map<String, dynamic>.from(item as Map),
                  size: 26,
                ),
              ),
            )
            .toList(),
      );
    }
    return IqGlyphBox(spec: spec, size: size);
  }
}

/// Box kanvas yang melukis glif geometris vektor (shape, fill, rotasi, segmen, titik).
class IqGlyphBox extends StatelessWidget {
  final Map<String, dynamic> spec;
  final double size;

  const IqGlyphBox({
    super.key,
    required this.spec,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _IqGlyphPainter(spec: spec),
        ),
      ),
    );
  }
}

class _IqGlyphPainter extends CustomPainter {
  final Map<String, dynamic> spec;

  _IqGlyphPainter({required this.spec});

  @override
  void paint(Canvas canvas, Size size) {
    if (spec.containsKey('layers')) {
      final layers = spec['layers'] as List;
      for (final layer in layers) {
        _paintSingleLayer(canvas, size, Map<String, dynamic>.from(layer as Map));
      }
      return;
    }
    _paintSingleLayer(canvas, size, spec);
  }

  void _paintSingleLayer(
      Canvas canvas, Size size, Map<String, dynamic> layer) {
    final count = (layer['count'] as int?) ?? 1;
    final gridDots = layer['gridDots'] as List?;
    if (gridDots != null) {
      _paintGridDots(
        canvas,
        size,
        gridDots.cast<int>(),
        (layer['gridSize'] as int?) ?? 3,
      );
    }

    final segments = (layer['segments'] as List?)?.cast<String>();
    if (segments != null && segments.isNotEmpty) {
      _paintSegments(canvas, size, segments, _resolveColor(layer['color']));
    }

    final shape = layer['shape'] as String? ?? 'none';
    if (shape == 'none') return;

    final fill = layer['fill'] as String? ?? 'outline';
    final rotationDeg = (layer['rotation'] as num?)?.toDouble() ?? 0.0;
    final scale = (layer['scale'] as num?)?.toDouble() ?? 1.0;
    final color = _resolveColor(layer['color']);
    final dotPos = layer['dotPos'] as String? ?? 'none';
    final dotOutline = layer['dotFill'] == 'outline';

    final positions = _getCountOffsets(count, size);
    final baseRadius = (size.shortestSide * (count > 1 ? 0.19 : 0.36)) * scale;

    for (final center in positions) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      if (rotationDeg != 0) {
        canvas.rotate(rotationDeg * math.pi / 180.0);
      }
      _drawShape(canvas, baseRadius, shape, fill, color);
      canvas.restore();
    }

    if (dotPos != 'none') {
      _drawAccentDot(canvas, size, dotPos, dotOutline);
    }
  }

  Color _resolveColor(dynamic c) {
    if (c is int) return Color(c);
    if (c == 'accent') return const Color(0xFF4F46E5);
    if (c == 'amber') return const Color(0xFFD97706);
    if (c == 'emerald') return const Color(0xFF059669);
    return const Color(0xFF1E293B);
  }

  List<Offset> _getCountOffsets(int count, Size size) {
    final w = size.width;
    final h = size.height;
    switch (count) {
      case 2:
        return [Offset(w * 0.30, h * 0.50), Offset(w * 0.70, h * 0.50)];
      case 3:
        return [
          Offset(w * 0.50, h * 0.28),
          Offset(w * 0.28, h * 0.68),
          Offset(w * 0.72, h * 0.68),
        ];
      case 4:
        return [
          Offset(w * 0.30, h * 0.30),
          Offset(w * 0.70, h * 0.30),
          Offset(w * 0.30, h * 0.70),
          Offset(w * 0.70, h * 0.70),
        ];
      default:
        return [Offset(w * 0.50, h * 0.50)];
    }
  }

  void _drawShape(
    Canvas canvas,
    double r,
    String shape,
    String fill,
    Color color,
  ) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    if (shape == 'line') {
      canvas.drawLine(Offset(0, -r), Offset(0, r), strokePaint..strokeWidth = 2.6);
      return;
    }

    if (shape == 'arrow') {
      final path = Path()
        ..moveTo(0, -r)
        ..lineTo(0, r * 0.85)
        ..moveTo(-r * 0.48, -r * 0.35)
        ..lineTo(0, -r)
        ..lineTo(r * 0.48, -r * 0.35);
      canvas.drawPath(path, strokePaint..strokeWidth = 2.6);
      return;
    }

    if (shape == 'cross') {
      final p = Path()
        ..moveTo(-r * 0.85, 0)
        ..lineTo(r * 0.85, 0)
        ..moveTo(0, -r * 0.85)
        ..lineTo(0, r * 0.85);
      canvas.drawPath(p, strokePaint..strokeWidth = 2.6);
      return;
    }

    final path = _buildPolygonPath(shape, r);

    if (fill == 'solid') {
      canvas.drawPath(path, fillPaint);
    } else if (fill == 'halfLeft' ||
        fill == 'halfRight' ||
        fill == 'halfTop' ||
        fill == 'halfBottom') {
      canvas.save();
      canvas.clipPath(path);
      final Rect clipRect;
      if (fill == 'halfLeft') {
        clipRect = Rect.fromLTRB(-r * 1.2, -r * 1.2, 0, r * 1.2);
      } else if (fill == 'halfRight') {
        clipRect = Rect.fromLTRB(0, -r * 1.2, r * 1.2, r * 1.2);
      } else if (fill == 'halfTop') {
        clipRect = Rect.fromLTRB(-r * 1.2, -r * 1.2, r * 1.2, 0);
      } else {
        clipRect = Rect.fromLTRB(-r * 1.2, 0, r * 1.2, r * 1.2);
      }
      canvas.drawRect(clipRect, fillPaint);
      canvas.restore();
      canvas.drawPath(path, strokePaint);
    } else if (fill == 'striped') {
      canvas.save();
      canvas.clipPath(path);
      final stripePaint = Paint()
        ..color = color
        ..strokeWidth = 1.6;
      for (double x = -r * 2; x <= r * 2; x += 5.5) {
        canvas.drawLine(Offset(x, -r * 1.5), Offset(x - r, r * 1.5), stripePaint);
      }
      canvas.restore();
      canvas.drawPath(path, strokePaint);
    } else if (fill == 'innerDot') {
      canvas.drawPath(path, strokePaint);
      canvas.drawCircle(Offset.zero, r * 0.28, fillPaint);
    } else if (fill == 'nested') {
      canvas.drawPath(path, strokePaint);
      final inner = _buildPolygonPath(shape, r * 0.50);
      canvas.drawPath(inner, strokePaint);
    } else {
      canvas.drawPath(path, strokePaint);
    }
  }

  Path _buildPolygonPath(String shape, double r) {
    final path = Path();
    switch (shape) {
      case 'circle':
      case 'ring':
        path.addOval(Rect.fromCircle(center: Offset.zero, radius: r));
        return path;
      case 'semiCircle':
        path.arcTo(
          Rect.fromCircle(center: Offset.zero, radius: r),
          math.pi,
          math.pi,
          false,
        );
        path.close();
        return path;
      case 'square':
        path.addRect(Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 1.7));
        return path;
      case 'diamond':
        path
          ..moveTo(0, -r)
          ..lineTo(r * 0.85, 0)
          ..lineTo(0, r)
          ..lineTo(-r * 0.85, 0)
          ..close();
        return path;
      case 'triangle':
        return _regularPolygon(3, r * 1.08, -math.pi / 2);
      case 'pentagon':
        return _regularPolygon(5, r * 1.02, -math.pi / 2);
      case 'hexagon':
        return _regularPolygon(6, r * 1.02, -math.pi / 2);
      case 'star':
        for (int i = 0; i < 10; i++) {
          final rad = i.isEven ? r * 1.05 : r * 0.45;
          final angle = -math.pi / 2 + i * math.pi / 5;
          final pt = Offset(rad * math.cos(angle), rad * math.sin(angle));
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        return path;
      default:
        path.addOval(Rect.fromCircle(center: Offset.zero, radius: r));
        return path;
    }
  }

  Path _regularPolygon(int sides, double r, double startAngle) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = startAngle + i * (2 * math.pi / sides);
      final pt = Offset(r * math.cos(angle), r * math.sin(angle));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  void _drawAccentDot(Canvas canvas, Size size, String pos, bool outline) {
    final w = size.width;
    final h = size.height;
    final m = size.shortestSide * 0.16;
    final Offset pt;
    switch (pos) {
      case 'top':
        pt = Offset(w * 0.5, m);
        break;
      case 'topRight':
        pt = Offset(w - m, m);
        break;
      case 'right':
        pt = Offset(w - m, h * 0.5);
        break;
      case 'bottomRight':
        pt = Offset(w - m, h - m);
        break;
      case 'bottom':
        pt = Offset(w * 0.5, h - m);
        break;
      case 'bottomLeft':
        pt = Offset(m, h - m);
        break;
      case 'left':
        pt = Offset(m, h * 0.5);
        break;
      case 'topLeft':
        pt = Offset(m, m);
        break;
      default:
        pt = Offset(w * 0.5, h * 0.5);
    }

    final paint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
      ..strokeWidth = 2.0;
    if (outline) {
      canvas.drawCircle(pt, 4.0, Paint()..color = Colors.white);
    }
    canvas.drawCircle(pt, 4.0, paint);
  }

  void _paintSegments(
      Canvas canvas, Size size, List<String> segments, Color color) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.36;
    final center = Offset(cx, cy);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final faintGrid = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;

    // Titik sudut bantu agar segmen mudah dibaca
    final tl = Offset(cx - r, cy - r);
    final tr = Offset(cx + r, cy - r);
    final br = Offset(cx + r, cy + r);
    final bl = Offset(cx - r, cy + r);
    final tm = Offset(cx, cy - r);
    final rm = Offset(cx + r, cy);
    final bm = Offset(cx, cy + r);
    final lm = Offset(cx - r, cy);

    // Gambar titik referensi tipis di 4 sudut + tengah
    for (final pt in [tl, tr, br, bl, center]) {
      canvas.drawCircle(pt, 1.5, faintGrid);
    }

    for (final seg in segments) {
      switch (seg) {
        case 'N':
          canvas.drawLine(center, tm, paint);
          break;
        case 'NE':
          canvas.drawLine(center, tr, paint);
          break;
        case 'E':
          canvas.drawLine(center, rm, paint);
          break;
        case 'SE':
          canvas.drawLine(center, br, paint);
          break;
        case 'S':
          canvas.drawLine(center, bm, paint);
          break;
        case 'SW':
          canvas.drawLine(center, bl, paint);
          break;
        case 'W':
          canvas.drawLine(center, lm, paint);
          break;
        case 'NW':
          canvas.drawLine(center, tl, paint);
          break;
        case 'top':
          canvas.drawLine(tl, tr, paint);
          break;
        case 'right':
          canvas.drawLine(tr, br, paint);
          break;
        case 'bottom':
          canvas.drawLine(bl, br, paint);
          break;
        case 'left':
          canvas.drawLine(tl, bl, paint);
          break;
        case 'diag1':
          canvas.drawLine(tl, br, paint);
          break;
        case 'diag2':
          canvas.drawLine(tr, bl, paint);
          break;
        case 'hMid':
          canvas.drawLine(lm, rm, paint);
          break;
        case 'vMid':
          canvas.drawLine(tm, bm, paint);
          break;
        case 'dNE':
          canvas.drawLine(tm, rm, paint);
          break;
        case 'dSE':
          canvas.drawLine(rm, bm, paint);
          break;
        case 'dSW':
          canvas.drawLine(bm, lm, paint);
          break;
        case 'dNW':
          canvas.drawLine(lm, tm, paint);
          break;
      }
    }
  }

  void _paintGridDots(
      Canvas canvas, Size size, List<int> activeIndices, int gridSize) {
    final pad = size.shortestSide * 0.14;
    final usable = size.shortestSide - pad * 2;
    final cell = usable / gridSize;

    final gridLine = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i <= gridSize; i++) {
      final pos = pad + i * cell;
      canvas.drawLine(Offset(pad, pos), Offset(pad + usable, pos), gridLine);
      canvas.drawLine(Offset(pos, pad), Offset(pos, pad + usable), gridLine);
    }

    final dotPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.fill;

    for (final idx in activeIndices) {
      final row = idx ~/ gridSize;
      final col = idx % gridSize;
      if (row >= 0 && row < gridSize && col >= 0 && col < gridSize) {
        final cx = pad + col * cell + cell / 2;
        final cy = pad + row * cell + cell / 2;
        canvas.drawCircle(Offset(cx, cy), cell * 0.28, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IqGlyphPainter oldDelegate) =>
      !identical(oldDelegate.spec, spec) && !mapEquals(oldDelegate.spec, spec);
}

/// Box topologi (CFIT Conditions): menggambar 2–3 bangun beririsan dan titik posisi.
class IqTopologyBox extends StatelessWidget {
  final Map<String, dynamic> spec;
  final double size;

  const IqTopologyBox({
    super.key,
    required this.spec,
    this.size = 54,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _IqTopologyPainter(spec: spec),
        ),
      ),
    );
  }
}

class _IqTopologyPainter extends CustomPainter {
  final Map<String, dynamic> spec;

  _IqTopologyPainter({required this.spec});

  @override
  void paint(Canvas canvas, Size size) {
    final shapes = (spec['shapes'] as List?) ?? [];
    final dots = (spec['dots'] as List?) ?? [];

    final strokePaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    for (final s in shapes) {
      final map = Map<String, dynamic>.from(s as Map);
      final kind = map['kind'] as String? ?? 'circle';
      final cx = (map['cx'] as num).toDouble() * size.width;
      final cy = (map['cy'] as num).toDouble() * size.height;
      final r = (map['r'] as num).toDouble() * size.shortestSide;

      if (kind == 'circle') {
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);
      } else if (kind == 'square') {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy), width: r * 1.8, height: r * 1.8),
          strokePaint,
        );
      } else if (kind == 'triangle') {
        final path = Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r * 0.95, cy + r * 0.85)
          ..lineTo(cx - r * 0.95, cy + r * 0.85)
          ..close();
        canvas.drawPath(path, strokePaint);
      }
    }

    final dotPaint = Paint()
      ..color = const Color(0xFFDC2626)
      ..style = PaintingStyle.fill;

    for (final d in dots) {
      final pt = d as List;
      final dx = (pt[0] as num).toDouble() * size.width;
      final dy = (pt[1] as num).toDouble() * size.height;
      canvas.drawCircle(Offset(dx, dy), size.shortestSide * 0.06, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _IqTopologyPainter oldDelegate) =>
      !identical(oldDelegate.spec, spec) && !mapEquals(oldDelegate.spec, spec);
}

class _BalanceBeamFramePainter extends CustomPainter {
  final bool isTarget;

  _BalanceBeamFramePainter({required this.isTarget});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = isTarget ? const Color(0xFFD97706) : const Color(0xFF64748B)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final yBeam = size.height - 10;
    final midX = size.width / 2;

    // Balok neraca
    canvas.drawLine(Offset(14, yBeam), Offset(size.width - 14, yBeam), linePaint);

    // Tumpuan segitiga di tengah bawah
    final fulcrum = Path()
      ..moveTo(midX, yBeam)
      ..lineTo(midX - 8, size.height)
      ..lineTo(midX + 8, size.height)
      ..close();
    canvas.drawPath(
      fulcrum,
      Paint()
        ..color = isTarget ? const Color(0xFFF59E0B) : const Color(0xFF4F46E5)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _BalanceBeamFramePainter oldDelegate) => false;
}

class _CompassDialPainter extends CustomPainter {
  final double startAngleDeg;

  _CompassDialPainter({required this.startAngleDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFFF1F5F9)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Tanda U (Utara / 0°)
    final tp = TextPainter(
      text: const TextSpan(
        text: 'U',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Color(0xFFEF4444),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - r + 2));

    // Panah arah awal
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(startAngleDeg * math.pi / 180.0);
    final arrowPaint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, r * 0.35), Offset(0, -r * 0.52), arrowPaint);
    final head = Path()
      ..moveTo(0, -r * 0.58)
      ..lineTo(-6, -r * 0.32)
      ..lineTo(6, -r * 0.32)
      ..close();
    canvas.drawPath(head, Paint()..color = const Color(0xFF4F46E5));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) => false;
}

class _CubeCrossNetPainter extends CustomPainter {
  final List faces;

  _CubeCrossNetPainter({required this.faces});

  @override
  void paint(Canvas canvas, Size size) {
    // Layout cross net 4 kolom × 3 baris:
    // [top=(1,0), left=(0,1), front=(1,1), right=(2,1), back=(3,1), bottom=(1,2)]
    final coords = [
      const math.Point(1, 0),
      const math.Point(0, 1),
      const math.Point(1, 1),
      const math.Point(2, 1),
      const math.Point(3, 1),
      const math.Point(1, 2),
    ];
    final cell = math.min(size.width / 4.2, size.height / 3.2);
    final startX = (size.width - cell * 4) / 2;
    final startY = (size.height - cell * 3) / 2;

    for (int i = 0; i < math.min(6, faces.length); i++) {
      final pt = coords[i];
      final rect = Rect.fromLTWH(
        startX + pt.x * cell,
        startY + pt.y * cell,
        cell,
        cell,
      );
      final val = faces[i].toString();
      final isQ = val == '?';

      canvas.drawRect(
        rect,
        Paint()
          ..color = isQ ? const Color(0xFFFEF3C7) : const Color(0xFFF8FAFC)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = isQ ? const Color(0xFFF59E0B) : const Color(0xFF475569)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isQ ? 2.0 : 1.4,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: val,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isQ ? const Color(0xFFD97706) : const Color(0xFF1E293B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CubeCrossNetPainter oldDelegate) => false;
}

class _IsometricCubePainter extends CustomPainter {
  final int? cubeSize;
  final List<List<int>>? heights;
  final bool cutCorner;

  _IsometricCubePainter({
    this.cubeSize,
    this.heights,
    this.cutCorner = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (heights != null) {
      _paintHeightmap(canvas, size, heights!);
      return;
    }

    final n = cubeSize ?? 3;
    final unit = math.min(size.width, size.height) / (n * 2.25);
    final originX = size.width / 2;
    final originY = size.height * 0.56;

    // Proyeksi isometrik untuk grid n x n x n (tampak 3 sisi: atas, kiri, kanan)
    final dx = unit * 0.866;
    final dy = unit * 0.5;

    for (int z = 0; z < n; z++) {
      for (int y = 0; y < n; y++) {
        for (int x = 0; x < n; x++) {
          // Hanya gambar blok permukaan yang terlihat (depan/atas/kanan)
          if (x < n - 1 && y < n - 1 && z < n - 1) continue;
          if (cutCorner && x == n - 1 && y == 0 && z == n - 1) {
            continue;
          }
          _drawIsoBlock(
            canvas,
            originX + (x - y) * dx,
            originY + (x + y) * dy - z * unit,
            unit,
            const Color(0xFFEEF2FF),
            const Color(0xFFC7D2FE),
            const Color(0xFFA5B4FC),
          );
        }
      }
    }
  }

  void _paintHeightmap(Canvas canvas, Size size, List<List<int>> map) {
    final rows = map.length;
    final cols = map.isNotEmpty ? map[0].length : 0;
    int maxH = 1;
    for (final r in map) {
      for (final h in r) {
        if (h > maxH) maxH = h;
      }
    }

    final unit = math.min(size.width / ((rows + cols) * 1.1),
        size.height / ((rows + cols) * 0.65 + maxH * 1.05));
    final dx = unit * 0.866;
    final dy = unit * 0.5;
    final originX = size.width / 2;
    final originY = size.height * 0.45;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final h = map[r][c];
        for (int z = 0; z < h; z++) {
          _drawIsoBlock(
            canvas,
            originX + (c - r) * dx,
            originY + (c + r) * dy - z * unit,
            unit,
            const Color(0xFFFEF3C7),
            const Color(0xFFFDE68A),
            const Color(0xFFFCD34D),
          );
        }
      }
    }
  }

  void _drawIsoBlock(
    Canvas canvas,
    double cx,
    double cy,
    double u,
    Color topColor,
    Color leftColor,
    Color rightColor,
  ) {
    final dx = u * 0.866;
    final dy = u * 0.5;

    final pTop = Offset(cx, cy - u);
    final pRightTop = Offset(cx + dx, cy - u + dy);
    final pCenter = Offset(cx, cy);
    final pLeftTop = Offset(cx - dx, cy - u + dy);
    final pLeftBot = Offset(cx - dx, cy + dy);
    final pBot = Offset(cx, cy + u);
    final pRightBot = Offset(cx + dx, cy + dy);

    final stroke = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;

    final topFace = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRightTop.dx, pRightTop.dy)
      ..lineTo(pCenter.dx, pCenter.dy)
      ..lineTo(pLeftTop.dx, pLeftTop.dy)
      ..close();
    canvas.drawPath(topFace, Paint()..color = topColor);
    canvas.drawPath(topFace, stroke);

    final leftFace = Path()
      ..moveTo(pLeftTop.dx, pLeftTop.dy)
      ..lineTo(pCenter.dx, pCenter.dy)
      ..lineTo(pBot.dx, pBot.dy)
      ..lineTo(pLeftBot.dx, pLeftBot.dy)
      ..close();
    canvas.drawPath(leftFace, Paint()..color = leftColor);
    canvas.drawPath(leftFace, stroke);

    final rightFace = Path()
      ..moveTo(pCenter.dx, pCenter.dy)
      ..lineTo(pRightTop.dx, pRightTop.dy)
      ..lineTo(pRightBot.dx, pRightBot.dy)
      ..lineTo(pBot.dx, pBot.dy)
      ..close();
    canvas.drawPath(rightFace, Paint()..color = rightColor);
    canvas.drawPath(rightFace, stroke);
  }

  @override
  bool shouldRepaint(covariant _IsometricCubePainter oldDelegate) => false;
}

class _PaperFoldPainter extends CustomPainter {
  final List<String> folds;
  final List punches;

  _PaperFoldPainter({required this.folds, required this.punches});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height - 14;
    final steps = folds.length + 1;
    final gap = 22.0;
    final totalW = steps * s + (steps - 1) * gap;
    final startX = (size.width - totalW) / 2;
    const startY = 7.0;

    final paperPaint = Paint()
      ..color = const Color(0xFFEEF2FF)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final foldPaint = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 1.6;

    for (int i = 0; i < steps; i++) {
      final ox = startX + i * (s + gap);
      final rect = Rect.fromLTWH(ox, startY, s, s);
      canvas.drawRect(rect, paperPaint);
      canvas.drawRect(rect, borderPaint);

      if (i < folds.length) {
        final f = folds[i];
        if (f == 'right' || f == 'left') {
          _drawDashedLine(
            canvas,
            Offset(ox + s / 2, startY),
            Offset(ox + s / 2, startY + s),
            foldPaint,
          );
        } else if (f == 'bottom' || f == 'top') {
          _drawDashedLine(
            canvas,
            Offset(ox, startY + s / 2),
            Offset(ox + s, startY + s / 2),
            foldPaint,
          );
        } else if (f == 'diag') {
          _drawDashedLine(
            canvas,
            Offset(ox, startY),
            Offset(ox + s, startY + s),
            foldPaint,
          );
        }
        // Panah antar langkah
        final arrowX = ox + s + 5;
        final arrowY = startY + s / 2;
        canvas.drawLine(
          Offset(arrowX, arrowY),
          Offset(arrowX + gap - 10, arrowY),
          Paint()
            ..color = const Color(0xFF64748B)
            ..strokeWidth = 1.6,
        );
      } else {
        // Langkah akhir: tampilkan lubang
        for (final p in punches) {
          final pt = p as List;
          final px = ox + (pt[0] as num).toDouble() * s;
          final py = startY + (pt[1] as num).toDouble() * s;
          canvas.drawCircle(
            Offset(px, py),
            5.0,
            Paint()..color = const Color(0xFFEC4899),
          );
        }
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const space = 3.0;
    final vec = b - a;
    final len = vec.distance;
    final dir = vec / len;
    double d = 0;
    while (d < len) {
      final p1 = a + dir * d;
      final p2 = a + dir * math.min(d + dash, len);
      canvas.drawLine(p1, p2, paint);
      d += dash + space;
    }
  }

  @override
  bool shouldRepaint(covariant _PaperFoldPainter oldDelegate) => false;
}

class _GearChainPainter extends CustomPainter {
  final int gearCount;
  final bool clockwiseFirst;

  _GearChainPainter({
    required this.gearCount,
    required this.clockwiseFirst,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = 22.0;
    final spacing = r * 2.15;
    final totalW = (gearCount - 1) * spacing + r * 2;
    final startX = (size.width - totalW) / 2 + r;
    final cy = size.height / 2;

    for (int i = 0; i < gearCount; i++) {
      final cx = startX + i * spacing;
      _drawGear(
        canvas,
        Offset(cx, cy),
        r,
        i == 0 ? const Color(0xFF4F46E5) : const Color(0xFF475569),
      );

      final label = String.fromCharCode(65 + i);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));

      if (i == 0) {
        // Panah arah putar pada Gear A
        final arcPaint = Paint()
          ..color = const Color(0xFFD97706)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r + 8),
          -math.pi * 0.75,
          clockwiseFirst ? math.pi * 0.55 : -math.pi * 0.55,
          false,
          arcPaint,
        );
      }
    }
  }

  void _drawGear(Canvas canvas, Offset c, double r, Color color) {
    final teeth = 8;
    final path = Path();
    for (int i = 0; i < teeth * 2; i++) {
      final rad = i.isEven ? r : r * 0.78;
      final angle = i * math.pi / teeth;
      final pt = Offset(c.dx + rad * math.cos(angle), c.dy + rad * math.sin(angle));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      c,
      r * 0.45,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r * 0.45,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _GearChainPainter oldDelegate) => false;
}

class _VennDiagramPainter extends CustomPainter {
  final List<String> labels;

  _VennDiagramPainter({required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height * 0.34;
    final cy = size.height * 0.54;
    final c1 = Offset(size.width * 0.38, cy);
    final c2 = Offset(size.width * 0.62, cy);

    canvas.drawCircle(
      c1,
      r,
      Paint()
        ..color = const Color(0xFF4F46E5).withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c2,
      r,
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c1,
      r,
      Paint()
        ..color = const Color(0xFF4F46E5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      c2,
      r,
      Paint()
        ..color = const Color(0xFF10B981)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    if (labels.length >= 2) {
      _drawText(canvas, labels[0], Offset(c1.dx - r * 0.45, cy - 7));
      _drawText(canvas, labels[1], Offset(c2.dx + r * 0.35, cy - 7));
    }
  }

  void _drawText(Canvas canvas, String text, Offset pos) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1E293B),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant _VennDiagramPainter oldDelegate) => false;
}
