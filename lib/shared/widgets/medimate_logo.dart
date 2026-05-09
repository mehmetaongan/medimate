import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../app/theme.dart';

/// Custom-drawn MediMate logo — a pill capsule with a bell and sparkle.
class MediMateLogo extends StatelessWidget {
  final double size;

  const MediMateLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MediMateLogoPainter(),
      ),
    );
  }
}

class _MediMateLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = MediMateTheme.primaryGreen.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // Outer ring
    final ringPaint = Paint()
      ..color = MediMateTheme.primaryGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.04;
    canvas.drawCircle(center, radius * 0.92, ringPaint);

    // Capsule body
    final capsuleW = size.width * 0.32;
    final capsuleH = size.height * 0.52;
    final capsuleRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx - size.width * 0.05, center.dy + size.height * 0.02),
        width: capsuleW,
        height: capsuleH,
      ),
      Radius.circular(capsuleW / 2),
    );

    // Left half (green)
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(
      0, 0, center.dx - size.width * 0.05, size.height,
    ));
    final leftPaint = Paint()
      ..color = MediMateTheme.primaryGreen
      ..style = PaintingStyle.fill;
    canvas.drawRRect(capsuleRect, leftPaint);
    canvas.restore();

    // Right half (lighter green)
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(
      center.dx - size.width * 0.05, 0, size.width, size.height,
    ));
    final rightPaint = Paint()
      ..color = MediMateTheme.primaryGreenLight
      ..style = PaintingStyle.fill;
    canvas.drawRRect(capsuleRect, rightPaint);
    canvas.restore();

    // Capsule outline
    final outlinePaint = Paint()
      ..color = MediMateTheme.primaryGreenDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.02;
    canvas.drawRRect(capsuleRect, outlinePaint);

    // Divider line on capsule
    final dividerPaint = Paint()
      ..color = MediMateTheme.primaryGreenDark.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.015;
    canvas.drawLine(
      Offset(center.dx - size.width * 0.05,
          center.dy + size.height * 0.02 - capsuleH / 2 + capsuleW / 2),
      Offset(center.dx - size.width * 0.05,
          center.dy + size.height * 0.02 + capsuleH / 2 - capsuleW / 2),
      dividerPaint,
    );

    // Bell icon (top right)
    _drawBell(canvas, size, Offset(center.dx + size.width * 0.2, center.dy - size.height * 0.15));

    // Sparkle stars
    _drawSparkle(canvas, size, Offset(center.dx + size.width * 0.3, center.dy - size.height * 0.3), size.width * 0.06);
    _drawSparkle(canvas, size, Offset(center.dx - size.width * 0.3, center.dy - size.height * 0.25), size.width * 0.04);
    _drawSparkle(canvas, size, Offset(center.dx + size.width * 0.15, center.dy + size.height * 0.35), size.width * 0.035);

    // Small green cross
    _drawCross(canvas, size, Offset(center.dx - size.width * 0.28, center.dy + size.height * 0.28));
  }

  void _drawBell(Canvas canvas, Size size, Offset pos) {
    final bellPaint = Paint()
      ..color = MediMateTheme.streakGold
      ..style = PaintingStyle.fill;

    final bellSize = size.width * 0.15;
    final path = Path();

    // Bell body
    path.moveTo(pos.dx - bellSize / 2, pos.dy + bellSize * 0.3);
    path.quadraticBezierTo(
      pos.dx - bellSize / 2, pos.dy - bellSize * 0.3,
      pos.dx, pos.dy - bellSize * 0.5,
    );
    path.quadraticBezierTo(
      pos.dx + bellSize / 2, pos.dy - bellSize * 0.3,
      pos.dx + bellSize / 2, pos.dy + bellSize * 0.3,
    );
    path.lineTo(pos.dx - bellSize / 2, pos.dy + bellSize * 0.3);
    path.close();
    canvas.drawPath(path, bellPaint);

    // Bell bottom
    canvas.drawArc(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + bellSize * 0.45), width: bellSize * 0.35, height: bellSize * 0.25),
      0,
      math.pi,
      false,
      bellPaint,
    );

    // Bell outline
    final bellOutline = Paint()
      ..color = MediMateTheme.primaryGreenDark.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012;
    canvas.drawPath(path, bellOutline);
  }

  void _drawSparkle(Canvas canvas, Size size, Offset pos, double starSize) {
    final paint = Paint()
      ..color = MediMateTheme.streakGold
      ..style = PaintingStyle.fill;

    final path = Path();
    // 4-point star
    path.moveTo(pos.dx, pos.dy - starSize);
    path.lineTo(pos.dx + starSize * 0.3, pos.dy - starSize * 0.3);
    path.lineTo(pos.dx + starSize, pos.dy);
    path.lineTo(pos.dx + starSize * 0.3, pos.dy + starSize * 0.3);
    path.lineTo(pos.dx, pos.dy + starSize);
    path.lineTo(pos.dx - starSize * 0.3, pos.dy + starSize * 0.3);
    path.lineTo(pos.dx - starSize, pos.dy);
    path.lineTo(pos.dx - starSize * 0.3, pos.dy - starSize * 0.3);
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawCross(Canvas canvas, Size size, Offset pos) {
    final crossSize = size.width * 0.07;
    final crossWidth = crossSize * 0.4;
    final paint = Paint()
      ..color = MediMateTheme.primaryGreen.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    // Vertical bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: crossWidth, height: crossSize),
        Radius.circular(crossWidth / 4),
      ),
      paint,
    );
    // Horizontal bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pos, width: crossSize, height: crossWidth),
        Radius.circular(crossWidth / 4),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
