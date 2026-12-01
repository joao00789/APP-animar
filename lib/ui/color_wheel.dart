import 'dart:math' as math;
import 'package:flutter/material.dart';

class ColorWheel extends StatelessWidget {
  final Color color;
  final ValueChanged<Color> onChanged;
  const ColorWheel({super.key, required this.color, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final hsv = HSVColor.fromColor(color);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 260, height: 260,
        child: GestureDetector(
          onPanDown: (d) => _pick(d.localPosition, const Size(260,260), hsv),
          onPanUpdate: (d) => _pick(d.localPosition, const Size(260,260), hsv),
          child: CustomPaint(painter: _WheelPainter(hsv)),
        ),
      ),
      const SizedBox(height: 8),
      _SliderRow('Matiz', hsv.hue, 0, 360, (v) => onChanged(hsv.withHue(v).toColor())),
      _SliderRow('Saturação', hsv.saturation, 0, 1, (v) => onChanged(hsv.withSaturation(v).toColor())),
      _SliderRow('Valor', hsv.value, 0, 1, (v) => onChanged(hsv.withValue(v).toColor())),
      _SliderRow('Alpha', hsv.alpha, 0, 1, (v) => onChanged(hsv.withAlpha(v).toColor())),
    ]);
  }

  void _pick(Offset p, Size s, HSVColor hsv) {
    final c = Offset(s.width/2, s.height/2);
    final d = p - c;
    final r = math.min(s.width, s.height)/2 - 8;
    final dist = d.distance.clamp(0.0, r);
    final hue = (math.atan2(d.dy, d.dx) * 180 / math.pi + 360) % 360;
    final sat = (dist / r).clamp(0.0, 1.0);
    onChanged(hsv.withHue(hue).withSaturation(sat).toColor());
  }
}

class _SliderRow extends StatelessWidget {
  final String label; final double v, min, max; final ValueChanged<double> on;
  const _SliderRow(this.label, this.v, this.min, this.max, this.on);
  @override
  Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 88, child: Text(label, style: const TextStyle(fontSize: 13))),
    Expanded(child: Slider(value: v.clamp(min,max), min: min, max: max, label: v.toStringAsFixed(2), onChanged: on)),
  ]);
}

class _WheelPainter extends CustomPainter {
  final HSVColor hsv;
  _WheelPainter(this.hsv);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width/2, size.height/2);
    final r = math.min(size.width, size.height)/2 - 8;
    final rect = Rect.fromCircle(center: center, radius: r);
    final huePaint = Paint()..shader = const SweepGradient(colors: [
      Color(0xFFFF0000),Color(0xFFFFFF00),Color(0xFF00FF00),Color(0xFF00FFFF),
      Color(0xFF0000FF),Color(0xFFFF00FF),Color(0xFFFF0000),
    ]).createShader(rect);
    canvas.drawCircle(center, r, huePaint);
    final satPaint = Paint()..shader = RadialGradient(colors: [Colors.white, Colors.white.withOpacity(0)]).createShader(rect);
    canvas.drawCircle(center, r, satPaint);
    final valPaint = Paint()..color = Colors.black.withOpacity(1 - hsv.value);
    canvas.drawCircle(center, r, valPaint);
    final a = hsv.hue * math.pi / 180;
    final pr = r * hsv.saturation;
    final p = center + Offset(math.cos(a), math.sin(a)) * pr;
    canvas.drawCircle(p, 8, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(p, 6, Paint()..color = hsv.toColor());
  }
  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.hsv != hsv;
}
