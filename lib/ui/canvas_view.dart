import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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
  static const _rulerSize = 22.0;
  Matrix4 _m = Matrix4.identity();
  Size _sz = Size.zero;
  bool _init = false, _gesture = false;
  bool _userTransformed = false;
  late bool _lastRulers;
  final _ptrs = <int, Offset>{};
  List<LiveStroke> _live = [];
  Offset? _tap;
  Stabilizer? _stab;

  @override
  void initState() {
    super.initState();
    _lastRulers = widget.tools.rulers;
    widget.fit.addListener(_fit);
    widget.tools.addListener(_toolsChanged);
  }

  @override
  void dispose() {
    widget.fit.removeListener(_fit);
    widget.tools.removeListener(_toolsChanged);
    super.dispose();
  }

  void _toolsChanged() {
    final rulers = widget.tools.rulers;
    if (rulers == _lastRulers) return;
    final offset = rulers ? _rulerSize / 2 : -_rulerSize / 2;
    _lastRulers = rulers;
    setState(() {
      _m = Matrix4.translationValues(offset, offset, 0)..multiply(_m);
    });
  }

  void _fit() {
    if (_sz.isEmpty) return;
    _userTransformed = false;
    final d = widget.doc;
    final inset = widget.tools.rulers ? _rulerSize : 0.0;
    final availableWidth = math.max(_sz.width - inset, 1.0).toDouble();
    final availableHeight = math.max(_sz.height - inset, 1.0).toDouble();
    final s = math.min(availableWidth / d.w, availableHeight / d.h) * .96;
    setState(() => _m = Matrix4.identity()
      ..translate(
        inset + (availableWidth - d.w * s) / 2,
        inset + (availableHeight - d.h * s) / 2,
      )
      ..scale(s));
  }

  Offset _toDoc(Offset p) => MatrixUtils.transformPoint(Matrix4.inverted(_m), p);

  double _pressure(PointerEvent e) {
    final stylus = e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;
    if (!stylus || e.pressureMax <= e.pressureMin) return 1;
    return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin)).clamp(0.05, 1.0);
  }

  /// Adiciona o ponto ao traço e aos espelhos. Em modo régua, mantém só início e fim.
  void _put(Offset p, double pr, {bool replace = false}) {
    final d = widget.doc;
    final ps = [p, for (final f in mirrorFns(widget.tools.sym, d.w.toDouble(), d.h.toDouble())) f(p)];
    for (var i = 0; i < _live.length && i < ps.length; i++) {
      final s = _live[i];
      if (replace && s.pts.length > 1) s.pts.removeRange(1, s.pts.length);
      s.pts.add(StrokePoint(ps[i], pr));
    }
  }

  Offset? _shapeStart;
  double _shapePr = 1;

  void _down(PointerDownEvent e) {
    if (widget.doc.playing) return;
    if (widget.tools.rulers &&
        (e.localPosition.dx < _rulerSize ||
            e.localPosition.dy < _rulerSize)) {
      return;
    }
    _ptrs[e.pointer] = e.localPosition;
    final t = widget.tools;
    if (_ptrs.length == 1 && !_gesture && t.mode != Mode.draw) {
      _tap = _toDoc(e.localPosition);
    } else if (_ptrs.length == 1 && !_gesture) {
      t.addHistory(t.color);
      final p = _toDoc(e.localPosition);
      _shapeStart = p; _shapePr = _pressure(e);
      _stab = Stabilizer((t.line || t.shape != ShapeKind.none) ? 0 : t.brush.smooth);
      final n = 1 + mirrorFns(t.sym, widget.doc.w.toDouble(), widget.doc.h.toDouble()).length;
      _live = [for (var i = 0; i < n; i++) LiveStroke(t.brush.copy(), t.color, t.color2)];
      _put(_stab!.add(p), _shapePr);
    } else if (_ptrs.length >= 2) {
      _gesture = true;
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
    }
    final d = widget.doc;
    final mirrors = [ (Offset p)=>p, ...mirrorFns(t.sym, d.w.toDouble(), d.h.toDouble())];
    for (var i=0;i<_live.length && i<mirrors.length;i++) {
      final s = _live[i]; s.pts.clear();
      for (final p in pts) s.pts.add(StrokePoint(mirrors[i](p), pr));
    }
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
      if (t.shape != ShapeKind.none || t.line) {
        _shapePoints(_shapeStart ?? p, p, _pressure(e));
      } else {
        _put(_stab!.add(p), _pressure(e));
      }
      widget.doc.tick.value++;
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
    _userTransformed = true;
    setState(() => _m = nm);
  }

  void _up(PointerEvent e, {bool commit = true}) {
    _ptrs.remove(e.pointer);
    if (_ptrs.isEmpty) {
      if (commit && _live.isNotEmpty && !_gesture) widget.doc.commitStroke(_live);
      if (commit && _tap != null && !_gesture) _action(_tap!);
      _tap = null;
      _shapeStart = null;
      _live = [];
      _gesture = false;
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
    final viewportChanged = _sz != bc.biggest;
        _sz = bc.biggest;
    if (!_init || (viewportChanged && !_userTransformed)) {
          _init = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fit();
      });
        }
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: (e) => _up(e, commit: false),
          child: ClipRect(
              child: CustomPaint(
                  size: bc.biggest,
                  painter: _CanvasPainter(widget.doc, widget.tools, () => _m, () => _live.isEmpty ? null : _live))),
        );
      });
}

class _CanvasPainter extends CustomPainter {
  final Document d;
  final ToolState t;
  final Matrix4 Function() m;
  final List<LiveStroke>? Function() live;
  _CanvasPainter(this.d, this.t, this.m, this.live) : super(repaint: Listenable.merge([d.tick, t]));

  @override
  void paint(Canvas c, Size size) {
    c.save();
    if (t.rulers) {
      c.clipRect(Rect.fromLTWH(
        _CanvasViewState._rulerSize,
        _CanvasViewState._rulerSize,
        math.max(0.0, size.width - _CanvasViewState._rulerSize).toDouble(),
        math.max(0.0, size.height - _CanvasViewState._rulerSize).toDouble(),
      ));
    }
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
    c.drawRect(Rect.fromLTWH(rw, 0, size.width - rw, rw), Paint()..color = P.graphite.withOpacity(.96));
    c.drawRect(Rect.fromLTWH(0, rw, rw, size.height - rw), Paint()..color = P.graphite.withOpacity(.96));
    final tp = Paint()..color = P.text.withOpacity(.7)..strokeWidth = 1;
    final textStyle = TextStyle(color: P.text.withOpacity(.75), fontSize: 9);
    final startX = (((rw - tx) / sc) / 50).floor() * 50.0;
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
    final startY = (((rw - ty) / sc) / 50).floor() * 50.0;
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
