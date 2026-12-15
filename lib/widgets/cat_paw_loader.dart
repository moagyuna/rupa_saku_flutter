import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animasi loading kucing melambai (Maneki-neko) bergaya stop-motion ringan.
class CatPawLoader extends StatefulWidget {
  const CatPawLoader({super.key, this.size = 76, this.label});
  final double size;
  final String? label;

  @override
  State<CatPawLoader> createState() => _CatPawLoaderState();
}

class _CatPawLoaderState extends State<CatPawLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            // Stepped/stop-motion feel (6 discrete ticks per cycle)
            final step = (_ctrl.value * 6).floor();
            final angle = math.sin((step / 6) * math.pi * 2) * 0.35;
            return CustomPaint(
              size: Size(widget.size, widget.size),
              painter: _ManekiNekoPainter(pawAngle: angle),
            );
          },
        ),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final dots = '.' * (((_ctrl.value * 3).floor() % 3) + 1);
            return Text(
              '${widget.label ?? 'Memuat Rupa Saku Clay'}$dots',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFF2EFFC)
                        : const Color(0xFF2B2350),
                  ),
            );
          },
        ),
      ],
    );
  }
}

class _ManekiNekoPainter extends CustomPainter {
  const _ManekiNekoPainter({required this.pawAngle});
  final double pawAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft purple backdrop circle
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.52),
      w * 0.42,
      Paint()..color = const Color(0xFFEEE6FB),
    );

    // Cat head (pastel mint green matching Rupa Saku Clay logo)
    final headPaint = Paint()..color = const Color(0xFFBDF3DA);
    final outline = Paint()
      ..color = const Color(0xFF2B2350)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    final head = Path()
      ..moveTo(w * 0.24, h * 0.42)
      ..lineTo(w * 0.27, h * 0.18)
      ..lineTo(w * 0.42, h * 0.30)
      ..lineTo(w * 0.58, h * 0.30)
      ..lineTo(w * 0.73, h * 0.18)
      ..lineTo(w * 0.76, h * 0.42)
      ..quadraticBezierTo(w * 0.80, h * 0.78, w * 0.50, h * 0.78)
      ..quadraticBezierTo(w * 0.20, h * 0.78, w * 0.24, h * 0.42)
      ..close();
    canvas.drawPath(head, headPaint);
    canvas.drawPath(head, outline);

    // Pink inner ears
    final pink = Paint()..color = const Color(0xFFFFB7C5);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.28, h * 0.36)
        ..lineTo(w * 0.29, h * 0.23)
        ..lineTo(w * 0.39, h * 0.31)
        ..close(),
      pink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.72, h * 0.36)
        ..lineTo(w * 0.71, h * 0.23)
        ..lineTo(w * 0.61, h * 0.31)
        ..close(),
      pink,
    );

    // Soft pink blush on both cheeks
    final blush = Paint()..color = const Color(0xFFFFB7C5).withValues(alpha: 0.7);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.34, h * 0.55), width: w * 0.08, height: h * 0.045),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.66, h * 0.55), width: w * 0.08, height: h * 0.045),
      blush,
    );

    // Eyes, nose & smiling mouth
    final ink = Paint()..color = const Color(0xFF2B2350);
    canvas.drawCircle(Offset(w * 0.41, h * 0.48), w * 0.032, ink);
    canvas.drawCircle(Offset(w * 0.59, h * 0.48), w * 0.032, ink);
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.54),
      w * 0.028,
      Paint()..color = const Color(0xFFFF9BB0),
    );
    final mouth = Paint()
      ..color = const Color(0xFF2B2350)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.46, h * 0.59), width: w * 0.08, height: h * 0.06),
      0.1,
      math.pi - 0.2,
      false,
      mouth,
    );
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.54, h * 0.59), width: w * 0.08, height: h * 0.06),
      0.1,
      math.pi - 0.2,
      false,
      mouth,
    );

    // Purple collar + gold bell
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.76), width: w * 0.38, height: h * 0.07),
        const Radius.circular(99),
      ),
      Paint()..color = const Color(0xFF9F7BDD),
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.80),
      w * 0.055,
      Paint()..color = const Color(0xFFF6C945),
    );

    // Whiskers
    final whisker = Paint()
      ..color = const Color(0xFF2B2350)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(w * 0.18, h * 0.52), Offset(w * 0.32, h * 0.54), whisker);
    canvas.drawLine(
        Offset(w * 0.18, h * 0.59), Offset(w * 0.32, h * 0.58), whisker);
    canvas.drawLine(
        Offset(w * 0.68, h * 0.54), Offset(w * 0.82, h * 0.52), whisker);
    canvas.drawLine(
        Offset(w * 0.68, h * 0.58), Offset(w * 0.82, h * 0.59), whisker);

    // Waving right paw
    canvas.save();
    canvas.translate(w * 0.76, h * 0.68);
    canvas.rotate(pawAngle);
    final pawRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -h * 0.10), width: w * 0.16, height: h * 0.24),
      const Radius.circular(99),
    );
    canvas.drawRRect(pawRect, Paint()..color = const Color(0xFFBDF3DA));
    canvas.drawRRect(pawRect, outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ManekiNekoPainter oldDelegate) =>
      oldDelegate.pawAngle != pawAngle;
}
