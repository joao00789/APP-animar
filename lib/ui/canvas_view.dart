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
  Matrix4 _m = Matrix4.identity();
  Size _sz = Size.zero;
  bool _init = false, _gesture = false;
  final _ptrs = <int, Offset>{};
  List<LiveStroke> _live = [];
  Offset? _tap;
  Stabilizer? _stab;

  @override
  void initState() {
    super.initState();
    widget.fit.addListener(_fit);
  }

  @override
  void dispose() {
    widget.fit.removeListener(_fit);
    super.dispose();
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
  void _put(Offset p, double pr, {bool replace = false}) {
    final d = widget.doc;
    final ps = [p, for (final f in mirrorFns(widget.tools.sym, d.w.toDouble(), d.h.toDouble())) f(p)];
    for (var i = 0; i < _live.length && i < ps.length; i++) {
      final s = _live[i];
      if (replace && s.pts.length > 1) s.pts.removeRange(1, s.pts.length);
      s.pts.add(StrokePoint(ps[i], pr));
    }
  }

  void _down(PointerDownEvent e) {
    if (widget.doc.playing) return;
    _ptrs[e.pointer] = e.localPosition;
    final t = widget.tools;
    if (_ptrs.length == 1 && !_gesture && t.mode != Mode.draw) {
      _tap = _toDoc(e.localPosition);
    } else if (_ptrs.length == 1 && !_gesture) {
      t.addHistory(t.color);
      _stab = Stabilizer(t.line ? 0 : t.brush.smooth);
      final n = 1 + mirrorFns(t.sym, widget.doc.w.toDouble(), widget.doc.h.toDouble()).length;
      _live = [for (var i = 0; i < n; i++) LiveStroke(t.brush.copy(), t.color, t.color2)];
      _put(_stab!.add(_toDoc(e.localPosition)), _pressure(e));
    } else if (_ptrs.length >= 2) {
      _gesture = true;
      _live = [];
      _tap = null;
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
      _put(_stab!.add(_toDoc(e.localPosition)), _pressure(e), replace: widget.tools.line);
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
    setState(() => _m = nm);
  }

  void _up(PointerEvent e, {bool commit = true}) {
    _ptrs.remove(e.pointer);
    if (_ptrs.isEmpty) {
      if (commit && _live.isNotEmpty && !_gesture) widget.doc.commitStroke(_live);
      if (commit && _tap != null && !_gesture) _action(_tap!);
      _tap = null;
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
      final p = Paint()..color = P.accent..strokeWidth = 1.5 / sc;
      if (t.sym == Sym.v || t.sym == Sym.both) c.drawLine(Offset(w / 2, 0), Offset(w / 2, h), p);
      if (t.sym == Sym.h || t.sym == Sym.both) c.drawLine(Offset(0, h / 2), Offset(w, h / 2), p);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
