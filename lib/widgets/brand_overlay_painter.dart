import 'package:flutter/material.dart';

class BrandOverlayPainter extends CustomPainter {
  final double opacityScale;

  const BrandOverlayPainter({this.opacityScale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final orbPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07 * opacityScale)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.15),
      size.shortestSide * 0.65,
      orbPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 1.05),
      size.shortestSide * 0.55,
      orbPaint,
    );

    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08 * opacityScale)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final r in [0.42, 0.62, 0.82]) {
      canvas.drawCircle(
        Offset(size.width * 0.88, size.height * 0.22),
        size.shortestSide * r,
        arcPaint,
      );
    }

    final wavePath = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.55,
        size.width * 0.58,
        size.height * 0.78,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.96,
        size.width,
        size.height * 0.72,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()..color = Colors.white.withValues(alpha: 0.06 * opacityScale),
    );
  }

  @override
  bool shouldRepaint(covariant BrandOverlayPainter oldDelegate) =>
      oldDelegate.opacityScale != opacityScale;
}
