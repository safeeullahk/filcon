// ============================================================================
//  views/crop/widgets/corner_handle.dart — L-shaped corner handle, pure UI
// ============================================================================

import 'package:flutter/material.dart';

class CornerHandle extends StatelessWidget {
  static const double size = 36.0;

  /// 0=TL  1=TR  2=BR  3=BL
  final int index;
  const CornerHandle({super.key, required this.index});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _HandlePainter(index: index)),
      );
}

class _HandlePainter extends CustomPainter {
  final int index;
  const _HandlePainter({required this.index});

  static const _flip = [
    [false, false], // TL
    [true, false], // TR
    [true, true], // BR
    [false, true], // BL
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 14.0;
    const thick = 3.5;
    final flipX = _flip[index][0];
    final flipY = _flip[index][1];
    final cx = flipX ? size.width : 0.0;
    final cy = flipY ? size.height : 0.0;
    final dx = flipX ? -arm : arm;
    final dy = flipY ? -arm : arm;

    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = thick
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(cx, cy), Offset(cx + dx, cy), paint);
    canvas.drawLine(Offset(cx, cy), Offset(cx, cy + dy), paint);
    canvas.drawCircle(Offset(cx, cy), thick + 1, Paint()..color = const Color(0xFF00C2FF));
  }

  @override
  bool shouldRepaint(_HandlePainter old) => old.index != index;
}
