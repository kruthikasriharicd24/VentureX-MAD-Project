import 'package:flutter/material.dart';

/// Hand-drawn olive branch motif. Kept as a painter so the identity ships with
/// zero image assets and stays crisp at any density.
class VxBotanical extends StatelessWidget {
  const VxBotanical({
    super.key,
    required this.color,
    this.size = 180,
    this.opacity = 0.18,
    this.mirrored = false,
  });

  final Color color;
  final double size;
  final double opacity;
  final bool mirrored;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationY(mirrored ? 3.14159 : 0),
            child: SizedBox(
              width: size,
              height: size,
              child: CustomPaint(painter: _BranchPainter(color)),
            ),
          ),
        ),
      );
}

class _BranchPainter extends CustomPainter {
  const _BranchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.96)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.72,
        size.width * 0.9,
        size.height * 0.06,
      );
    canvas.drawPath(path, paint);

    for (var i = 0; i < 6; i++) {
      final t = 0.14 + i * 0.13;
      final x = size.width * (0.08 + 0.82 * t);
      final y = size.height * (0.96 - 0.86 * t + 0.1 * t * t);
      final direction = i.isEven ? -1 : 1;
      final leaf = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(
          x + direction * size.width * 0.14,
          y - size.height * 0.02,
          x + direction * size.width * 0.2,
          y - size.height * 0.13,
        )
        ..quadraticBezierTo(
          x + direction * size.width * 0.09,
          y - size.height * 0.14,
          x,
          y,
        );
      canvas.drawPath(leaf, paint..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _BranchPainter oldDelegate) =>
      oldDelegate.color != color;
}
