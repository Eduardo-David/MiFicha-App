import 'dart:math' as math;

import 'package:flutter/material.dart';

bool isTicketCalled(Object? status) =>
    status?.toString().trim().toUpperCase() == 'ATENDIENDO';

/// Entrada suave (fade + 14 px hacia arriba), con retardo opcional.
/// Respeta "reducir movimiento".
class TicketAppear extends StatelessWidget {
  const TicketAppear({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  static const int _baseMs = 380;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final total = _baseMs + delay.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(
        delay.inMilliseconds / total,
        1,
        curve: Curves.easeOutCubic,
      ),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

/// Línea horizontal punteada (radius == null) o borde rectangular punteado.
class TicketDashedPainter extends CustomPainter {
  TicketDashedPainter({required this.color, this.radius});

  final Color color;
  final double? radius;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 6.0;
    const gap = 5.0;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (radius == null) {
      path
        ..moveTo(0, size.height / 2)
        ..lineTo(size.width, size.height / 2);
    } else {
      path.addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius!)),
      );
    }

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(TicketDashedPainter old) =>
      old.color != color || old.radius != radius;
}
