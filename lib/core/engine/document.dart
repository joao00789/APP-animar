import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'brush.dart';

class Layer {
  final int id;
  String name;
  bool visible = true, locked = false;
  double opacity = 1;
  BlendMode blend = BlendMode.srcOver;
  ui.Image? img;
  Layer(this.id, this.name);
}

const blendModes = <String, BlendMode>{
  'Normal': BlendMode.srcOver,
  'Multiply': BlendMode.multiply,
  'Screen': BlendMode.screen,
  'Overlay': BlendMode.overlay,
  'Add': BlendMode.plus,
  'Darken': BlendMode.darken,
  'Lighten': BlendMode.lighten,
};

class _Cmd {
  final VoidCallback undo, redo;
  _Cmd(this.undo, this.redo);
}

class Document extends ChangeNotifier {
  final int w, h;
  final layers = <Layer>[];
  int active = 0, _next = 1;
  final tick = ValueNotifier<int>(0);
  final _u = <_Cmd>[], _r = <_Cmd>[];

  Document(this.w, this.h) {
    layers.add(Layer(_next++, 'Camada 1'));
  }

  Layer get layer => layers[active];
  bool get canUndo => _u.isNotEmpty;
  bool get canRedo => _r.isNotEmpty;

  void changed() {
    tick.value++;
    notifyListeners();
  }

  void _push(_Cmd c) {
    _u.add(c);
    if (_u.length > 50) _u.removeAt(0);
    _r.clear();
  }

  void undo() {
    if (_u.isEmpty) return;
    final c = _u.removeLast()..undo();
    _r.add(c);
    active = active.clamp(0, layers.length - 1);
    changed();
  }

  void redo() {
    if (_r.isEmpty) return;
    final c = _r.removeLast()..redo();
    _u.add(c);
    active = active.clamp(0, layers.length - 1);
    changed();
  }

  void commitStroke(LiveStroke s) {
    final l = layer;
    if (l.locked || !l.visible) return;
    final before = l.img;
    final r = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, r);
    c.saveLayer(r, Paint());
    if (before != null) c.drawImage(before, Offset.zero, Paint());
    paintStroke(c, r, s);
    c.restore();
    final after = rec.endRecording().toImageSync(w, h);
    l.img = after;
    _push(_Cmd(() => l.img = before, () => l.img = after));
    changed();
  }

  void _insert(Layer l, int at) {
    layers.insert(at, l);
    final prev = active;
    active = at;
    _push(_Cmd(() {
      layers.remove(l);
      active = prev;
    }, () {
      layers.insert(at, l);
      active = at;
    }));
    changed();
  }

  void addLayer() => _insert(Layer(_next, 'Camada ${_next++}'), active + 1);

  void duplicate() {
    final s = layer;
    _insert(
        Layer(_next++, '${s.name} cópia')
          ..opacity = s.opacity
          ..blend = s.blend
          ..img = s.img,
        active + 1);
  }

  void deleteLayer() {
    if (layers.length == 1) return;
    final i = active, l = layers.removeAt(i);
    active = i.clamp(0, layers.length - 1);
    _push(_Cmd(() {
      layers.insert(i, l);
      active = i;
    }, () {
      layers.remove(l);
      active = i.clamp(0, layers.length - 1);
    }));
    changed();
  }

  void move(int from, int to) {
    void mv(int a, int b) {
      layers.insert(b, layers.removeAt(a));
      active = b;
    }

    mv(from, to);
    _push(_Cmd(() => mv(to, from), () => mv(from, to)));
    changed();
  }
}

void paintDocument(Canvas c, Document d, {LiveStroke? live}) {
  final r = Rect.fromLTWH(0, 0, d.w.toDouble(), d.h.toDouble());
  c.drawRect(r, Paint()..color = Colors.white);
  c.save();
  c.clipRect(r);
  for (var i = 0; i < d.layers.length; i++) {
    final l = d.layers[i];
    if (!l.visible) continue;
    final lp = Paint()
      ..color = Color.fromRGBO(255, 255, 255, l.opacity)
      ..blendMode = l.blend;
    if (live != null && i == d.active) {
      c.saveLayer(r, lp);
      if (l.img != null) c.drawImage(l.img!, Offset.zero, Paint());
      paintStroke(c, r, live);
      c.restore();
    } else if (l.img != null) {
      c.drawImage(l.img!, Offset.zero, lp);
    }
  }
  c.restore();
}
