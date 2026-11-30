import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../core/engine/brush.dart';
import '../core/engine/document.dart';
import '../core/engine/stabilizer.dart';

/// 1 dedo/caneta desenha. 2 dedos: mover, ampliar e girar a tela.
class CanvasView extends StatefulWidget {
  final Document doc;
  final ToolState tools;
  final ValueNotifier<int> fit;
  const CanvasView(
      {super.key, required this.doc, required this.tools, required this.fit});
  @override
  State<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends State<CanvasView> {
  Matrix4 _m = Matrix4.identity();
  Size _sz = Size.zero;
  bool _init = false, _gesture = false;
  final _ptrs = <int, Offset>{};
  LiveStroke? _live;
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
    final stylus = e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus;
    if (!stylus || e.pressureMax <= e.pressureMin) return 1;
    return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin))
        .clamp(0.05, 1.0);
  }

  void _down(PointerDownEvent e) {
    _ptrs[e.pointer] = e.localPosition;
    if (_ptrs.length == 1 && !_gesture) {
      final t = widget.tools;
      _stab = Stabilizer(t.stab);
      final p = _stab!.add(_toDoc(e.localPosition));
      _live = LiveStroke(t.tool, t.color, t.size, t.opacity)
        ..pts.add(StrokePoint(p, _pressure(e)));
    } else if (_ptrs.length >= 2) {
      _gesture = true;
      _live = null;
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
    } else if (_live != null) {
      final p = _stab!.add(_toDoc(e.localPosition));
      _live!.pts.add(StrokePoint(p, _pressure(e)));
      widget.doc.tick.value++;
    }
  }

  void _xform(Offset a0, Offset b0, Offset a1, Offset b1) {
    final m0 = (a0 + b0) / 2, m1 = (a1 + b1) / 2;
    final s = (b1 - a1).distance / math.max((b0 - a0).distance, 1e-3);
    final r = (b1 - a1).direction - (b0 - a0).direction;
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
      if (commit && _live != null && !_gesture) widget.doc.commitStroke(_live!);
      _live = null;
      _gesture = false;
      widget.doc.tick.value++;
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
                  painter: _CanvasPainter(widget.doc, () => _m, () => _live))),
        );
      });
}

class _CanvasPainter extends CustomPainter {
  final Document d;
  final Matrix4 Function() m;
  final LiveStroke? Function() live;
  _CanvasPainter(this.d, this.m, this.live) : super(repaint: d.tick);

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.transform(m().storage);
    final r = Rect.fromLTWH(0, 0, d.w.toDouble(), d.h.toDouble());
    c.drawRect(
        r.shift(const Offset(0, 4)),
        Paint()
          ..color = Colors.black45
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    paintDocument(c, d, live: live());
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
