// ============================================================================
//  views/crop/widgets/crop_overlay.dart
//
//  FIX 1: RangeError at build line 93
//    _display was [] when build ran because initialCorners arrived empty
//    before edge detection finished. Added length guard in initState,
//    didUpdateWidget, AND build so the widget stays invisible until
//    exactly 4 corners are available.
//
//  FIX 2: IgnorePointer on CustomPaint (previous fix — kept)
// ============================================================================

import 'package:flutter/material.dart';
import '../../../models/scanner_point.dart';
import 'corner_handle.dart';

class CropOverlay extends StatefulWidget {
  final Size imageSize;
  final Size displaySize;

  /// [TL, TR, BR, BL] in image-pixel coords.
  /// May arrive as [] before edge detection completes — overlay handles this.
  final List<ScannerPoint> initialCorners;

  final ValueChanged<List<ScannerPoint>>? onCornersChanged;

  const CropOverlay({
    super.key,
    required this.imageSize,
    required this.displaySize,
    required this.initialCorners,
    this.onCornersChanged,
  });

  @override
  State<CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<CropOverlay> {
  List<Offset> _display = []; // empty until 4 corners arrive

  double get _sx => widget.displaySize.width / widget.imageSize.width;
  double get _sy => widget.displaySize.height / widget.imageSize.height;

  static const double _r = CornerHandle.size / 2;

  // ── FIX: only convert when we actually have 4 corners ───────────────────
  List<Offset> _toDisplay(List<ScannerPoint> pts) {
    if (pts.length != 4) return [];
    return pts.map((p) => Offset(p.x * _sx, p.y * _sy)).toList();
  }

  List<ScannerPoint> _toImage(List<Offset> offsets) =>
      offsets.map((o) => ScannerPoint(o.dx / _sx, o.dy / _sy)).toList();

  Offset _clamp(Offset p) => Offset(
        p.dx.clamp(0.0, widget.displaySize.width),
        p.dy.clamp(0.0, widget.displaySize.height),
      );

  @override
  void initState() {
    super.initState();
    _display = _toDisplay(widget.initialCorners); // safe: returns [] if not 4
  }

  @override
  void didUpdateWidget(CropOverlay old) {
    super.didUpdateWidget(old);
    // Re-sync when corners finally arrive or when "Auto" re-runs
    if (old.initialCorners != widget.initialCorners) {
      setState(() => _display = _toDisplay(widget.initialCorners));
    }
  }

  void _onDrag(int i, DragUpdateDetails d) {
    setState(() => _display[i] = _clamp(_display[i] + d.delta));
    widget.onCornersChanged?.call(_toImage(_display));
  }

  @override
  Widget build(BuildContext context) {
    // ── FIX: hard guard — never access _display[i] unless length == 4 ──────
    if (_display.length != 4) return const SizedBox.shrink();

    return SizedBox(
      width: widget.displaySize.width,
      height: widget.displaySize.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // IgnorePointer fix (previous session) — kept
          IgnorePointer(
            child: CustomPaint(
              size: widget.displaySize,
              painter: _QuadPainter(corners: _display),
            ),
          ),

          for (int i = 0; i < 4; i++)
            Positioned(
              left: _display[i].dx - _r,
              top: _display[i].dy - _r,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) => _onDrag(i, d),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CornerHandle(index: i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _QuadPainter extends CustomPainter {
  final List<Offset> corners;
  const _QuadPainter({required this.corners});

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;

    final path = Path()
      ..moveTo(corners[0].dx, corners[0].dy)
      ..lineTo(corners[1].dx, corners[1].dy)
      ..lineTo(corners[2].dx, corners[2].dy)
      ..lineTo(corners[3].dx, corners[3].dy)
      ..close();

    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x2200C2FF)
          ..style = PaintingStyle.fill);

    canvas.drawPath(
      Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addPath(path, Offset.zero)
        ..fillType = PathFillType.evenOdd,
      Paint()
        ..color = const Color(0x88000000)
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF00C2FF)
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke);

    final gridPaint = Paint()
      ..color = const Color(0x5500C2FF)
      ..strokeWidth = 0.8;

    for (int i = 1; i <= 2; i++) {
      final t = i / 3.0;
      canvas.drawLine(
        Offset.lerp(corners[0], corners[3], t)!,
        Offset.lerp(corners[1], corners[2], t)!,
        gridPaint,
      );
      canvas.drawLine(
        Offset.lerp(corners[0], corners[1], t)!,
        Offset.lerp(corners[3], corners[2], t)!,
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) => old.corners != corners;
}
