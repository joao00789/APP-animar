import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'brush_def.dart';

class StrokePoint {
  final Offset p;
  final double pr;
  const StrokePoint(this.p, this.pr);
}

class LiveStroke {
  final BrushDef def;
  final Color color;
  final Color? color2;
  final bool cacheEnabled;
  final List<StrokePoint> pts = [];
  final List<ui.Picture> _cachedPictures = [];
  int _cachedPointCount = 0;
  int _cachedStampIndex = 0;
  double _cachedStampCarry = 0;

  static const cacheChunkPointCount = 24;

  LiveStroke(this.def, this.color, this.color2, {this.cacheEnabled = false});

  int get cachedPictureCount => _cachedPictures.length;

  void invalidateCache() {
    for (final picture in _cachedPictures) {
      picture.dispose();
    }
    _cachedPictures.clear();
    _cachedPointCount = 0;
    _cachedStampIndex = 0;
    _cachedStampCarry = 0;
  }

  void disposeCache() => invalidateCache();
}

class _StampCursor {
  double carry;
  int index;
  _StampCursor({required this.carry, required this.index});
}

double _h(int n) => (math.sin(n * 12.9898 + 1.7) * 43758.5453).abs() % 1;
Color _a(Color c, double a) =>
    c.withAlpha((c.alpha * a.clamp(0.0, 1.0)).round());

Path _smooth(List<StrokePoint> pts) {
  final p = pts.map((e) => e.p).toList();
  final path = Path()..moveTo(p.first.dx, p.first.dy);
  if (p.length == 1) return path..lineTo(p.first.dx + .01, p.first.dy);
  for (var i = 1; i < p.length - 1; i++) {
    final m = Offset.lerp(p[i], p[i + 1], .5)!;
    path.quadraticBezierTo(p[i].dx, p[i].dy, m.dx, m.dy);
  }
  return path..lineTo(p.last.dx, p.last.dy);
}

/// Opacidade é aplicada na composição final (sem acúmulo entre carimbos);
/// fluxo (flow) acumula dentro do traço. Borrachas usam dstOut.
void paintStroke(Canvas c, Rect r, LiveStroke s, {ui.Image? base}) {
  if (s.pts.isEmpty) return;
  final d = s.def;
  final a = (d.opacity * (d.erase ? d.strength : 1)).clamp(0.0, 1.0);
  c.saveLayer(
      r,
      Paint()
        ..color = Color.fromRGBO(255, 255, 255, a)
        ..blendMode = d.erase ? BlendMode.dstOut : BlendMode.srcOver);
  final col = d.erase ? Colors.black : s.color;
  switch (d.style) {
    case Style.neon:
      _neon(c, s, col);
    case Style.smudge:
      _smudge(c, s, base);
    default:
      _stamps(c, s, col);
  }
  c.restore();
}

void _stamps(Canvas c, LiveStroke s, Color col) {
  final d = s.def;
  final step = math.max(.8, d.size * d.spacing).toDouble();
  if (s.cacheEnabled) {
    while (s.pts.length - s._cachedPointCount >=
        LiveStroke.cacheChunkPointCount) {
      final end = s._cachedPointCount + LiveStroke.cacheChunkPointCount;
      final start = s._cachedPointCount == 0 ? 0 : s._cachedPointCount - 1;
      final cursor = _StampCursor(
        carry: s._cachedPointCount == 0 ? step : s._cachedStampCarry,
        index: s._cachedStampIndex,
      );
      final recorder = ui.PictureRecorder();
      _stampsRange(
        Canvas(recorder),
        s,
        col,
        start,
        end,
        cursor,
        stampStart: s._cachedPointCount == 0,
      );
      s._cachedPictures.add(recorder.endRecording());
      s._cachedPointCount = end;
      s._cachedStampIndex = cursor.index;
      s._cachedStampCarry = cursor.carry;
    }
    for (final picture in s._cachedPictures) {
      c.drawPicture(picture);
    }
  }

  final start = s._cachedPointCount == 0 ? 0 : s._cachedPointCount - 1;
  final cursor = _StampCursor(
    carry: s._cachedPointCount == 0 ? step : s._cachedStampCarry,
    index: s._cachedStampIndex,
  );
  _stampsRange(
    c,
    s,
    col,
    start,
    s.pts.length,
    cursor,
    stampStart: s._cachedPointCount == 0,
  );
}

void _stampsRange(
  Canvas c,
  LiveStroke s,
  Color col,
  int start,
  int end,
  _StampCursor cursor, {
  required bool stampStart,
}) {
  final d = s.def, pts = s.pts;
  final step = math.max(.8, d.size * d.spacing).toDouble();
  void stamp(Offset pos, double pr, double ang) {
    final sz = d.size * (1 - d.pressSize + d.pressSize * pr);
    if (sz < .3) return;
    final fl = (d.flow * (1 - d.pressFlow + d.pressFlow * pr)).clamp(0.0, 1.0);
    final hh = _h(cursor.index++);
    final al = fl * (1 - d.texture * hh);
    final p = Paint()
      ..isAntiAlias = true
      ..blendMode = d.accumulate ? BlendMode.srcOver : BlendMode.src
      ..color = _a(col, al);
    switch (d.style) {
      case Style.hard:
        c.drawCircle(pos, sz / 2, p);
      case Style.soft:
        p.shader = ui.Gradient.radial(pos, sz / 2,
            [_a(col, al), _a(col, 0)], [d.hardness.clamp(0.0, .98), 1.0]);
        c.drawCircle(pos, sz / 2, p);
      case Style.watercolor:
        p.shader = ui.Gradient.radial(
            pos, sz / 2, [_a(col, al * .5), _a(col, al * .3)], [0, 1]);
        c.drawCircle(pos, sz / 2, p);
        c.drawCircle(
            pos,
            sz / 2,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1, sz * .04)
              ..color = _a(col, al * .7));
      case Style.grain:
        final count = math.max(3, (6 * d.density).round());
        final rad = sz / 2;
        for (var k = 0; k < count; k++) {
          final t = _h(cursor.index * 7 + k) * 6.2832;
          final rr = math.sqrt(_h(cursor.index * 13 + k + 3)) * rad;
          final dot = math.max(.5, sz * (.05 + .06 * (1 - d.hardness)));
          c.drawCircle(pos + Offset(math.cos(t), math.sin(t)) * rr, dot, p);
        }
      case Style.bristle:
        final an = ang + d.rotation;
        final hairs = math.max(3, (5 * d.density).round());
        final half = (hairs - 1) / 2;
        for (var k = 0; k < hairs; k++) {
          final off = (k - half) * sz * .18;
          final o = Offset(-math.sin(an), math.cos(an)) * off;
          final h2 = _h(cursor.index * 5 + k + 9);
          final cc = Color.lerp(col, h2 > .5 ? Colors.white : Colors.black, .1 + .15 * d.texture)!;
          c.drawCircle(pos + o, sz * (.09 + .04 * d.hardness),
              Paint()..isAntiAlias = true..color = _a(cc, al * (.7 + .3 * h2)));
        }
      case Style.hatch:
        final rad = sz / 2;
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(d.rotation);
        c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: rad)));
        final gap = math.max(1.0, sz / (5.5 * d.density.clamp(.2, 2.0))).toDouble();
        final hatchPaint = Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(.45, sz * .035).toDouble()
          ..color = _a(col, al);
        for (var y = -rad; y <= rad; y += gap) {
          c.drawLine(Offset(-rad, y), Offset(rad, y), hatchPaint);
        }
        if (d.hatchCross) {
          c.rotate(math.pi / 2);
          for (var y = -rad; y <= rad; y += gap) {
            c.drawLine(Offset(-rad, y), Offset(rad, y), hatchPaint);
          }
        }
        c.restore();
      case Style.pixel:
        final g = math.max(1.0, sz);
        c.drawRect(
            Rect.fromLTWH((pos.dx / g).floorToDouble() * g,
                (pos.dy / g).floorToDouble() * g, g, g),
            p..isAntiAlias = false);
      case Style.neon:
      case Style.smudge:
        break;
    }
  }

  if (start >= end) return;
  if (stampStart) stamp(pts[start].p, pts[start].pr, 0);
  for (var i = start + 1; i < end; i++) {
    final a = pts[i - 1], b = pts[i];
    final seg = b.p - a.p, len = seg.distance;
    if (len == 0) continue;
    var t = cursor.carry;
    while (t <= len) {
      final f = t / len;
      stamp(Offset.lerp(a.p, b.p, f)!, a.pr + (b.pr - a.pr) * f, seg.direction);
      t += step;
    }
    cursor.carry = t - len;
  }
}

/// Neon por render: halo difuso + brilho médio + corpo + núcleo quase branco.
void _neon(Canvas c, LiveStroke s, Color col) {
  final d = s.def, path = _smooth(s.pts);
  final avg = s.pts.map((e) => e.pr).reduce((a, b) => a + b) / s.pts.length;
  final sz = d.size * (1 - d.pressSize + d.pressSize * avg);
  final outer = s.color2 ?? col;
  Paint pt(double w, Color cc, double blur) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true
    ..strokeWidth = w
    ..color = cc
    ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
  c.drawPath(path, pt(sz * (2 + 3 * d.halo), _a(outer, .5 * d.glow), sz * d.halo));
  c.drawPath(path, pt(sz * 1.5, _a(outer, .7 * d.glow), sz * .35));
  c.drawPath(path, pt(sz, col, sz * .08));
  c.drawPath(path, pt(sz * .4, Color.lerp(col, Colors.white, .88)!, 0));
}

/// Borrar: arrasta a cor da camada (aproximação; propagação progressiva no M6).
void _smudge(Canvas c, LiveStroke s, ui.Image? base) {
  if (base == null || s.pts.length < 2) return;
  final d = s.def, rad = d.size / 2;
  var acc = 0.0;
  for (var i = 1; i < s.pts.length; i++) {
    acc += (s.pts[i].p - s.pts[i - 1].p).distance;
    if (acc < math.max(1, d.size * d.spacing)) continue;
    acc = 0;
    final src = s.pts[math.max(0, i - 3)].p, dst = s.pts[i].p;
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: dst, radius: rad)));
    c.drawImageRect(base, Rect.fromCircle(center: src, radius: rad),
        Rect.fromCircle(center: dst, radius: rad),
        Paint()..color = Color.fromRGBO(255, 255, 255, d.flow));
    c.restore();
  }
}
