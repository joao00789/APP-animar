import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/brush/brush_engine.dart';
import '../core/brush/tool_state.dart';
import '../core/engine/document.dart';
import '../core/engine/stabilizer.dart';
import '../core/engine/symmetry.dart';
import 'theme.dart';

/// 1 dedo/caneta desenha (com simetria e régua opcionais). 2 dedos: mover, ampliar e girar.
class CanvasView extends StatefulWidget {
  final Document doc;
  final ToolState tools;
  final ValueNotifier<int> fit;
  const CanvasView({super.key, required this.doc, required this.tools, required this.fit});
  @override
  State<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends State<CanvasView> {
  Matrix4 _m = Matrix4.identity();
  Size _sz = Size.zero;
  bool _init = false, _gesture = false;
  final _ptrs = <int, Offset>{};
  List<LiveStroke> _live = [];
  Offset? _tap;
  Stabilizer? _stab;
  Timer? _holdTimer;
  _QuickShape? _quickShape;
  Rect? _quickBaseBounds;
  Offset? _quickHoldPoint;

  static const _quickShapeDelay = Duration(milliseconds: 480);

  @override
  void initState() {
    super.initState();
    widget.fit.addListener(_fit);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _disposeLiveCache();
    widget.fit.removeListener(_fit);
    super.dispose();
  }

  void _disposeLiveCache() {
    for (final stroke in _live) {
      stroke.disposeCache();
    }
  }

  void _fit() {
    if (_sz.isEmpty) return;
    final d = widget.doc;
    final s = math.min(_sz.width / d.w, _sz.height / d.h) * .92;
    setState(() => _m = Matrix4.identity()
      ..translate((_sz.width - d.w * s) / 2, (_sz.height - d.h * s) / 2)
      ..scale(s));
  }

  Offset _toDoc(Offset p) => MatrixUtils.transformPoint(Matrix4.inverted(_m), p);

  double _pressure(PointerEvent e) {
    final stylus = e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;
    if (!stylus || e.pressureMax <= e.pressureMin) return 1;
    return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin)).clamp(0.05, 1.0);
  }

  /// Adiciona o ponto ao traço e aos espelhos. Em modo régua, mantém só início e fim.
  bool _put(Offset p, double pr, {bool replace = false}) {
    final d = widget.doc;
    if (!replace && _live.isNotEmpty && _live.first.pts.isNotEmpty) {
      final brush = widget.tools.brush;
      final minStep = math.max(.35, brush.size * brush.spacing * .2);
      if ((p - _live.first.pts.last.p).distance < minStep) return false;
    }
    final ps = [p, for (final f in mirrorFns(widget.tools.sym, d.w.toDouble(), d.h.toDouble())) f(p)];
    for (var i = 0; i < _live.length && i < ps.length; i++) {
      final s = _live[i];
      if (replace && s.pts.length > 1) {
        s.invalidateCache();
        s.pts.removeRange(1, s.pts.length);
      }
      s.pts.add(StrokePoint(ps[i], pr));
    }
    return true;
  }

  Offset? _shapeStart;
  double _shapePr = 1;

  void _down(PointerDownEvent e) {
    if (widget.doc.playing) return;
    _ptrs[e.pointer] = e.localPosition;
    final t = widget.tools;
    if (_ptrs.length == 1 && !_gesture && t.mode != Mode.draw) {
      _tap = _toDoc(e.localPosition);
    } else if (_ptrs.length == 1 && !_gesture) {
      _holdTimer?.cancel();
      _quickShape = null;
      _quickBaseBounds = null;
      _quickHoldPoint = null;
      t.addHistory(t.color);
      final p = _toDoc(e.localPosition);
      _shapeStart = p; _shapePr = _pressure(e);
      _stab = Stabilizer((t.line || t.shape != ShapeKind.none) ? 0 : t.brush.smooth);
      final n = 1 + mirrorFns(t.sym, widget.doc.w.toDouble(), widget.doc.h.toDouble()).length;
      _live = [
        for (var i = 0; i < n; i++)
          LiveStroke(t.brush.copy(), t.color, t.color2, cacheEnabled: true)
      ];
      _put(_stab!.add(p), _shapePr);
    } else if (_ptrs.length >= 2) {
      _holdTimer?.cancel();
      if (_quickShape != null && mounted) setState(() => _quickShape = null);
      _quickBaseBounds = null;
      _quickHoldPoint = null;
      _gesture = true;
      _disposeLiveCache();
      _live = [];
      _tap = null; _shapeStart = null;
    }
    widget.doc.tick.value++;
  }

  Offset _snapAngle(Offset a, Offset b) {
    final d = b - a;
    final ang = math.atan2(d.dy, d.dx);
    final step = math.pi / 4;
    final snapped = (ang / step).round() * step;
    if ((ang - snapped).abs() < 0.12) {
      final len = d.distance;
      return a + Offset(math.cos(snapped), math.sin(snapped)) * len;
    }
    return b;
  }

  void _shapePoints(Offset a, Offset b, double pr) {
    final t = widget.tools;
    final pts = <Offset>[];
    if (t.shape == ShapeKind.line || t.line) {
      final bb = t.shape == ShapeKind.line ? _snapAngle(a,b) : b;
      pts.addAll([a, bb]);
    } else if (t.shape == ShapeKind.rect) {
      final r = Rect.fromPoints(a,b);
      pts.addAll([r.topLeft,r.topRight,r.bottomRight,r.bottomLeft,r.topLeft]);
    } else if (t.shape == ShapeKind.ellipse) {
      final r = Rect.fromPoints(a,b);
      for (int i=0;i<=64;i++){ final ang=i/64*math.pi*2; pts.add(Offset(r.center.dx + r.width/2*math.cos(ang), r.center.dy + r.height/2*math.sin(ang))); }
    } else if (t.shape == ShapeKind.triangle) {
      final r = Rect.fromPoints(a, b);
      pts.addAll([
        Offset(r.center.dx, r.top),
        r.bottomRight,
        Offset(r.left, r.bottom),
        Offset(r.center.dx, r.top),
      ]);
    }
    _setGeometry(pts, pr);
  }

  void _setGeometry(List<Offset> pts, double pr) {
    final t = widget.tools;
    final d = widget.doc;
    final mirrors = [ (Offset p)=>p, ...mirrorFns(t.sym, d.w.toDouble(), d.h.toDouble())];
    for (var i=0;i<_live.length && i<mirrors.length;i++) {
      final s = _live[i];
      s.invalidateCache();
      s.pts.clear();
      for (final p in pts) s.pts.add(StrokePoint(mirrors[i](p), pr));
    }
  }

  void _scheduleQuickShape() {
    final t = widget.tools;
    if (!t.quickShape || t.mode != Mode.draw || t.shape != ShapeKind.none || t.line || _live.isEmpty) return;
    _holdTimer?.cancel();
    _holdTimer = Timer(_quickShapeDelay, _activateQuickShape);
  }

  void _activateQuickShape() {
    if (!mounted || _ptrs.isEmpty || _gesture || _live.isEmpty) return;
    final points = _live.first.pts;
    if (points.length < 2) return;
    final first = points.first.p;
    final last = points.last.p;
    final bounds = _bounds(points);
    final diagonal = math.max(bounds.width, bounds.height);
    if (diagonal < 8) return;
    var length = 0.0;
    for (var i = 1; i < points.length; i++) {
      length += (points[i].p - points[i - 1].p).distance;
    }

    final closed = points.length >= 8 &&
        (last - first).distance <= diagonal * .32 &&
        bounds.width > 8 && bounds.height > 8 &&
        length > diagonal * 1.45;
    final chord = (last - first).distance;
    final isLine = !closed && chord > 12 && length / chord < 1.38;
    if (!closed && !isLine) return;

    _quickShape = closed ? _QuickShape.ellipse : _QuickShape.line;
    _quickBaseBounds = bounds;
    _quickHoldPoint = _toDoc(_ptrs.values.first);
    final pressure = points.last.pr;
    if (closed) {
      _setEllipse(bounds, pressure);
    } else {
      _setGeometry([first, _snapAngle(first, last)], pressure);
    }
    HapticFeedback.selectionClick();
    setState(() {});
    widget.doc.tick.value++;
  }

  Rect _bounds(List<StrokePoint> points) {
    var left = points.first.p.dx, right = left;
    var top = points.first.p.dy, bottom = top;
    for (final point in points.skip(1)) {
      left = math.min(left, point.p.dx).toDouble();
      right = math.max(right, point.p.dx).toDouble();
      top = math.min(top, point.p.dy).toDouble();
      bottom = math.max(bottom, point.p.dy).toDouble();
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  void _setEllipse(Rect r, double pressure) {
    final pts = <Offset>[];
    for (var i = 0; i <= 64; i++) {
      final angle = i / 64 * math.pi * 2;
      pts.add(Offset(r.center.dx + r.width / 2 * math.cos(angle),
          r.center.dy + r.height / 2 * math.sin(angle)));
    }
    _setGeometry(pts, pressure);
  }

  void _adjustQuickShape(Offset p, double pressure) {
    final shape = _quickShape;
    if (shape == null) return;
    if (shape == _QuickShape.line) {
      _setGeometry([_shapeStart!, _snapAngle(_shapeStart!, p)], pressure);
    } else {
      final base = _quickBaseBounds!;
      final delta = p - _quickHoldPoint!;
      final rect = Rect.fromLTRB(
        base.left - delta.dx,
        base.top - delta.dy,
        base.right + delta.dx,
        base.bottom + delta.dy,
      );
      _setEllipse(Rect.fromLTRB(
        rect.left,
        rect.top,
        math.max(rect.left + 1, rect.right).toDouble(),
        math.max(rect.top + 1, rect.bottom).toDouble(),
      ), pressure);
    }
    widget.doc.tick.value++;
  }

  void _move(PointerMoveEvent e) {
    if (!_ptrs.containsKey(e.pointer)) return;
    final prev = Map<int, Offset>.of(_ptrs);
    _ptrs[e.pointer] = e.localPosition;
    if (_gesture) {
      if (_ptrs.length < 2) return;
      final k = _ptrs.keys.take(2).toList();
      _xform(prev[k[0]]!, prev[k[1]]!, _ptrs[k[0]]!, _ptrs[k[1]]!);
    } else if (_live.isNotEmpty) {
      final t = widget.tools;
      final p = _toDoc(e.localPosition);
      if (_quickShape != null) {
        _adjustQuickShape(p, _pressure(e));
      } else if (t.shape != ShapeKind.none || t.line) {
        _shapePoints(_shapeStart ?? p, p, _pressure(e));
        widget.doc.tick.value++;
      } else {
        if (_put(_stab!.add(p), _pressure(e))) widget.doc.tick.value++;
        _scheduleQuickShape();
      }
    }
  }

  void _xform(Offset a0, Offset b0, Offset a1, Offset b1) {
    final m0 = (a0 + b0) / 2, m1 = (a1 + b1) / 2;
    final s = (b1 - a1).distance / math.max((b0 - a0).distance, 1e-3);
    final r = widget.tools.lockRot ? 0.0 : (b1 - a1).direction - (b0 - a0).direction;
    final t = Matrix4.identity()
      ..translate(m1.dx, m1.dy)
      ..rotateZ(r)
      ..scale(s)
      ..translate(-m0.dx, -m0.dy);
    final nm = t * _m;
    final sc = nm.getMaxScaleOnAxis();
    if (sc < .05 || sc > 60) return;
    setState(() => _m = nm);
  }

  void _up(PointerEvent e, {bool commit = true}) {
    _holdTimer?.cancel();
    _ptrs.remove(e.pointer);
    if (_ptrs.isEmpty) {
      if (commit && _live.isNotEmpty && !_gesture) widget.doc.commitStroke(_live);
      _disposeLiveCache();
      if (commit && _tap != null && !_gesture) _action(_tap!);
      _tap = null;
      _shapeStart = null;
      _quickBaseBounds = null;
      _quickHoldPoint = null;
      _live = [];
      _gesture = false;
      if (_quickShape != null && mounted) setState(() => _quickShape = null);
      widget.doc.tick.value++;
    }
  }

  Future<void> _action(Offset p) async {
    final t = widget.tools, d = widget.doc;
    if (p.dx < 0 || p.dy < 0 || p.dx >= d.w || p.dy >= d.h) return;
    if (t.mode == Mode.pick) {
      final c = await d.sampleColor(p);
      t.addHistory(c);
      t.set(() {
        t.color = c;
        t.mode = Mode.draw;
      });
    } else {
      final r = Rect.fromLTWH(0,0,d.w.toDouble(), d.h.toDouble());
      final shader = t.fill.gradient ? t.grad.shader(r) : null;
      await d.fill(p, t.fill, t.color, t.color2 ?? Colors.white, gradShader: shader);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, bc) {
        _sz = bc.biggest;
        if (!_init) {
          _init = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
        }
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: (e) => _up(e, commit: false),
          child: ClipRect(
            child: Stack(fit: StackFit.expand, children: [
              CustomPaint(
                painter: _CanvasPainter(widget.doc, widget.tools, () => _m,
                    () => _live.isEmpty ? null : _live),
              ),
              if (_quickShape != null)
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Container(
                          key: ValueKey(_quickShape),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: P.graphite.withOpacity(.94),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: P.accent.withOpacity(.5)),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(_quickShape == _QuickShape.line ? Icons.show_chart : Icons.circle_outlined, size: 16, color: P.accent),
                            const SizedBox(width: 7),
                            Text(_quickShape == _QuickShape.line ? 'Linha alinhada · arraste para ajustar' : 'Oval alinhado · arraste para ajustar', style: TextStyle(color: P.text, fontSize: 11, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        );
      });
}

enum _QuickShape { line, ellipse }

class _CanvasPainter extends CustomPainter {
  final Document d;
  final ToolState t;
  final Matrix4 Function() m;
  final List<LiveStroke>? Function() live;
  _CanvasPainter(this.d, this.t, this.m, this.live) : super(repaint: Listenable.merge([d.tick, t]));

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.transform(m().storage);
    final w = d.w.toDouble(), h = d.h.toDouble(), sc = m().getMaxScaleOnAxis();
    c.drawRect(Rect.fromLTWH(0, 4, w, h), Paint()..color = Colors.black45..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    paintDocument(c, d, live: live(), frame: d.playing ? d.playFrame : null, onion: true);
    if (t.grid) {
      final p = Paint()..color = const Color(0x33000000)..strokeWidth = 1 / sc;
      for (var x = t.gridSize; x < w; x += t.gridSize) {
        c.drawLine(Offset(x, 0), Offset(x, h), p);
      }
      for (var y = t.gridSize; y < h; y += t.gridSize) {
        c.drawLine(Offset(0, y), Offset(w, y), p);
      }
    }
    if (t.sym != Sym.off) {
      final p = Paint()..color = P.accent.withOpacity(.7)..strokeWidth = 1.5 / sc;
      if (t.sym == Sym.v || t.sym == Sym.both) c.drawLine(Offset(w / 2, 0), Offset(w / 2, h), p);
      if (t.sym == Sym.h || t.sym == Sym.both) c.drawLine(Offset(0, h / 2), Offset(w, h / 2), p);
    }
    c.restore();
    if (t.rulers) _drawRulers(c, size, m(), w, h);
  }

  void _drawRulers(Canvas c, Size size, Matrix4 m, double dw, double dh) {
    final sc = m.getMaxScaleOnAxis();
    final tx = m.getTranslation().x;
    final ty = m.getTranslation().y;
    const rw = 22.0;
    c.drawRect(Rect.fromLTWH(0, 0, size.width, rw), Paint()..color = P.graphite.withOpacity(.92));
    c.drawRect(Rect.fromLTWH(0, 0, rw, size.height), Paint()..color = P.graphite.withOpacity(.92));
    final tp = Paint()..color = P.text.withOpacity(.7)..strokeWidth = 1;
    final textStyle = TextStyle(color: P.text.withOpacity(.75), fontSize: 9);
    final startX = ((-tx / sc) / 50).floor() * 50.0;
    for (double x = startX; x <= (-tx + size.width) / sc; x += 50) {
      final sx = tx + x * sc;
      if (sx < rw) continue;
      c.drawLine(Offset(sx, rw - 6), Offset(sx, rw), tp);
      final sp = TextPainter(text: TextSpan(text: x.toInt().toString(), style: textStyle), textDirection: TextDirection.ltr)..layout();
      sp.paint(c, Offset(sx + 2, 2));
      for (int i = 1; i < 5; i++) {
        final mx = sx + i * 10 * sc;
        if (mx > rw && mx < size.width) c.drawLine(Offset(mx, rw - 3), Offset(mx, rw), tp);
      }
    }
    final startY = ((-ty / sc) / 50).floor() * 50.0;
    for (double y = startY; y <= (-ty + size.height) / sc; y += 50) {
      final sy = ty + y * sc;
      if (sy < rw) continue;
      c.drawLine(Offset(rw - 6, sy), Offset(rw, sy), tp);
      final sp = TextPainter(text: TextSpan(text: y.toInt().toString(), style: textStyle), textDirection: TextDirection.ltr)..layout();
      c.save(); c.translate(2, sy + 2); c.rotate(-math.pi / 2); sp.paint(c, Offset.zero); c.restore();
      for (int i = 1; i < 5; i++) {
        final my = sy + i * 10 * sc;
        if (my > rw && my < size.height) c.drawLine(Offset(rw - 3, my), Offset(rw, my), tp);
      }
    }
    c.drawRect(Rect.fromLTWH(0, 0, rw, rw), Paint()..color = P.bg.withOpacity(.95));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
