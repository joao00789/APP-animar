import 'dart:math' as math;
import 'package:flutter/material.dart';

class EraserIcon extends StatelessWidget {
  final double size;
  final Color color;

  const EraserIcon({super.key, this.size = 22, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _EraserPainter(color)),
      );
}

class _EraserPainter extends CustomPainter {
  final Color color;

  const _EraserPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(-math.pi / 4);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * .72,
      height: size.height * .42,
    );
    final radius = Radius.circular(rect.height * .18);
    final shape = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(shape, Paint()..color = Colors.white);
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width * .4, rect.height),
        Paint()..color = color,
      )
      ..drawLine(
        Offset(rect.left + rect.width * .4, rect.top),
        Offset(rect.left + rect.width * .4, rect.bottom),
        Paint()
          ..color = color.withOpacity(.75)
          ..strokeWidth = size.width * .055,
      )
      ..restore()
      ..drawRRect(
        shape,
        Paint()
          ..color = color.withOpacity(.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * .06,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _EraserPainter oldDelegate) =>
      oldDelegate.color != color;
}
