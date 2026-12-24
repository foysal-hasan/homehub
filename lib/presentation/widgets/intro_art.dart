import 'dart:math' as math;

import 'package:homehub/core/core.dart';

/// Night-time house whose lit windows stand for connected rooms.
class HouseArtwork extends StatelessWidget {
  const HouseArtwork({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: const CustomPaint(painter: _HousePainter(), size: Size.infinite),
  );
}

class _HousePainter extends CustomPainter {
  const _HousePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B2A4A), Color(0xFF0F6A9C), Color(0xFFF2A65A)],
          stops: [0, 0.62, 1],
        ).createShader(rect),
    );
    final random = math.Random(4);
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.45,
        ),
        0.8 + random.nextDouble() * 1.4,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
    final unit = math.min(size.width / 10, size.height / 9);
    final ground = size.height - unit * 0.9;
    final center = size.width / 2;
    canvas.drawRect(
      Rect.fromLTRB(0, ground, size.width, size.height),
      Paint()..color = const Color(0xFF0A2236),
    );

    Rect box(double x, double y, double w, double h) =>
        Rect.fromLTWH(center + x * unit, ground - y * unit, w * unit, h * unit);

    final wall = Paint()..color = const Color(0xFF123B5C);
    final side = Paint()..color = const Color(0xFF0E304C);
    final roof = Paint()..color = const Color(0xFF081C2E);
    canvas
      ..drawRect(box(-3, 4.2, 4.2, 4.2), wall)
      ..drawRect(box(1.2, 2.6, 2.4, 2.6), side)
      ..drawPath(
        Path()
          ..moveTo(center - 3.4 * unit, ground - 4.2 * unit)
          ..lineTo(center - 0.9 * unit, ground - 6.3 * unit)
          ..lineTo(center + 1.6 * unit, ground - 4.2 * unit)
          ..close(),
        roof,
      )
      ..drawRect(box(1.2, 2.9, 2.7, 0.35), roof);

    const warm = Color(0xFFFFD27A);
    void window(Rect r, Color color) {
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            r.inflate(unit * 0.18),
            Radius.circular(unit * 0.2),
          ),
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.25),
        )
        ..drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(unit * 0.08)),
          Paint()..color = color,
        );
    }

    window(box(-2.5, 3.7, 1.3, 1), warm);
    window(box(-0.6, 3.7, 1.3, 1), const Color(0xFF7CC8F0));
    window(box(-2.5, 1.9, 1.3, 1.1), warm);
    canvas
      ..drawRect(
        box(-0.35, 1.9, 0.95, 1.9),
        Paint()..color = const Color(0xFF38BDF8),
      )
      ..drawCircle(
        Offset(center + 0.38 * unit, ground - 0.9 * unit),
        unit * 0.07,
        Paint()..color = Colors.white,
      )
      ..drawRect(
        box(1.6, 1.9, 1.7, 1.9),
        Paint()..color = const Color(0xFF1B4C73),
      );
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(
        box(1.6, 1.9 - i * 0.48, 1.7, 0).topLeft,
        box(1.6, 1.9 - i * 0.48, 1.7, 0).topRight,
        Paint()
          ..color = const Color(0xFF0E304C)
          ..strokeWidth = 1.5,
      );
    }
    final signal = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = unit * 0.13;
    final hub = Offset(center - 0.9 * unit, ground - 6.7 * unit);
    for (var i = 1; i <= 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: hub, radius: unit * 0.42 * i),
        -math.pi * 0.75,
        math.pi / 2,
        false,
        signal..color = Colors.white.withValues(alpha: 1.1 - i * 0.28),
      );
    }
    canvas.drawCircle(hub, unit * 0.12, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_HousePainter old) => false;
}
