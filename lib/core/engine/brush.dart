import 'package:flutter/material.dart';

enum Tool { pencil, ink, eraser, softEraser }

class ToolState extends ChangeNotifier {
  Tool tool = Tool.pencil;
  Color color = const Color(0xFF2B2B33);
  double size = 8, opacity = 1, stab = .35;
  void set(VoidCallback f) {
    f();
    notifyListeners();
  }
}

class StrokePoint {
  final Offset p;
  final double pr;
  const StrokePoint(this.p, this.pr);
}

class LiveStroke {
  final Tool tool;
  final Color color;
  final double size, opacity;
  final List<StrokePoint> pts = [];
  LiveStroke(this.tool, this.color, this.size, this.opacity);
  bool get erase => tool == Tool.eraser || tool == Tool.softEraser;
  double get strength => tool == Tool.softEraser ? .2 : 1;
}

/// Desenha o traço opaco dentro de um saveLayer e compõe com a opacidade final:
/// sobreposições do mesmo traço não acumulam transparência.
void paintStroke(Canvas c, Rect r, LiveStroke s) {
  if (s.pts.isEmpty) return;
  final a = (s.opacity * (s.erase ? s.strength : 1)).clamp(0.0, 1.0);
  c.saveLayer(
      r,
      Paint()
        ..color = Color.fromRGBO(255, 255, 255, a)
        ..blendMode = s.erase ? BlendMode.dstOut : BlendMode.srcOver);
  final k = s.tool == Tool.ink ? .8 : .5;
  double w(double pr) => s.size * (1 - k + k * pr);
  final p = Paint()
    ..isAntiAlias = true
    ..strokeCap = StrokeCap.round
    ..color = s.erase ? Colors.black : s.color;
  if (s.pts.length == 1) {
    c.drawCircle(s.pts.first.p, w(s.pts.first.pr) / 2, p);
  } else {
    p.style = PaintingStyle.stroke;
    for (var i = 1; i < s.pts.length; i++) {
      p.strokeWidth = w((s.pts[i].pr + s.pts[i - 1].pr) / 2);
      c.drawLine(s.pts[i - 1].p, s.pts[i].p, p);
    }
  }
  c.restore();
}
