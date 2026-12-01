import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show compute;
import '../fill/flood_fill.dart';
import 'package:flutter/material.dart';
import '../brush/brush_engine.dart';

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

int _fid = 0;

class Frame {
  final int id = _fid++;
  final Map<int, ui.Image> imgs = {};
  int hold = 1; // duração em quadros
  Frame([Map<int, ui.Image>? m]) {
    if (m != null) imgs.addAll(m);
  }
}

class Onion {
  bool on = true;
  int before = 2, after = 1;
  double opacity = .35;
  Color cBefore = const Color(0xFFB5657A), cAfter = const Color(0xFF5E9C84);
}

class _Cmd {
  final VoidCallback undo, redo;
  _Cmd(this.undo, this.redo);
}

class Document extends ChangeNotifier {
  final int w, h;
  String id, name, folder = '';
  int fps = 8;
  bool loop = true, playing = false;
  double speed = 1;
  final layers = <Layer>[];
  final frames = <Frame>[Frame()];
  final onion = Onion();
  String paperTex = 'plain'; // plain,dots,grid,lines,kraft,cold
  int paperTint = 0xFFFFFFFF;
  double paperIntensity = 0.15;
  int active = 0, _next = 1, cur = 0, playFrame = 0;
  VoidCallback? onDirty;
  Timer? _t;
  Map<int, ui.Image>? _clip;
  List<dynamic> projectPalettes = [];
  int get nextId => _next;
  void setNext(int n) => _next = n;
  final tick = ValueNotifier<int>(0);
  final _u = <_Cmd>[], _r = <_Cmd>[];

  Document(this.w, this.h, {String? id, this.name = 'Sem título', bool blank = false})
      : id = id ?? 'd${DateTime.now().microsecondsSinceEpoch}' {
    if (!blank) layers.add(Layer(_next++, 'Camada 1'));
  }

  /// Limita o histórico pela memória (~300 MB de imagens) em telas grandes.
  int get maxUndo => (300000000 ~/ (w * h * 4)).clamp(8, 50);

  /// Mescla a camada ativa com a de baixo em todos os quadros.
  void mergeDown() {
    if (active == 0) return;
    flush();
    final top = layers[active], low = layers[active - 1];
    final r = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    for (final f in frames) {
      final a = f.imgs[top.id], b = f.imgs[low.id];
      f.imgs.remove(top.id);
      if (a == null || !top.visible) continue;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec, r);
      if (b != null) c.drawImage(b, Offset.zero, Paint());
      c.drawImage(
          a,
          Offset.zero,
          Paint()
            ..color = Color.fromRGBO(255, 255, 255, top.opacity)
            ..blendMode = top.blend);
      f.imgs[low.id] = rec.endRecording().toImageSync(w, h);
    }
    layers.removeAt(active);
    active--;
    reload();
    _fresh();
    changed();
  }

  Layer get layer => layers[active];
  bool get canUndo => _u.isNotEmpty;
  bool get canRedo => _r.isNotEmpty;

  void changed() {
    tick.value++;
    notifyListeners();
    onDirty?.call();
  }

  void _push(_Cmd c) {
    _u.add(c);
    if (_u.length > maxUndo) _u.removeAt(0);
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

  void commitStroke(List<LiveStroke> ss) {
    final l = layer;
    if (l.locked || !l.visible) return;
    final before = l.img;
    final r = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, r);
    c.saveLayer(r, Paint());
    if (before != null) c.drawImage(before, Offset.zero, Paint());
    for (final s in ss) {
      paintStroke(c, r, s, base: before);
    }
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

  void addReferenceImage(ui.Image source) {
    flush();
    final scale = math.min(w / source.width, h / source.height);
    final width = source.width * scale;
    final height = source.height * scale;
    final rect = Rect.fromLTWH(
      (w - width) / 2,
      (h - height) / 2,
      width,
      height,
    );
    final bounds = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, bounds);
    canvas.drawImageRect(
      source,
      Rect.fromLTWH(
        0,
        0,
        source.width.toDouble(),
        source.height.toDouble(),
      ),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    final image = recorder.endRecording().toImageSync(w, h);
    final reference = Layer(_next++, 'Imagem de referência')
      ..locked = true
      ..img = image;
    for (final frame in frames) {
      frame.imgs[reference.id] = image;
    }
    _insert(reference, active + 1);
    addLayer();
    layers[active].name = 'Desenho';
    changed();
  }

  void duplicate() {
    flush();
    final s = layer;
    final n = Layer(_next++, '${s.name} cópia')
      ..opacity = s.opacity
      ..blend = s.blend;
    for (final f in frames) {
      final im = f.imgs[s.id];
      if (im != null) f.imgs[n.id] = im;
    }
    n.img = frames[cur].imgs[n.id];
    _insert(n, active + 1);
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

  // ---- frames (cada quadro guarda uma imagem por camada) ----
  void flush() {
    for (final l in layers) {
      final im = l.img;
      if (im != null) {
        frames[cur].imgs[l.id] = im;
      } else {
        frames[cur].imgs.remove(l.id);
      }
    }
  }

  void reload() {
    for (final l in layers) {
      l.img = frames[cur].imgs[l.id];
    }
  }

  void _fresh() {
    _u.clear();
    _r.clear();
  }

  void setFrame(int i) {
    if (i == cur || i < 0 || i >= frames.length) return;
    flush();
    cur = i;
    reload();
    _fresh();
    changed();
  }

  void addFrame({bool dup = false}) {
    flush();
    frames.insert(cur + 1, dup ? (Frame(frames[cur].imgs)..hold = frames[cur].hold) : Frame());
    cur++;
    reload();
    _fresh();
    changed();
  }

  void deleteFrame(int i) {
    flush();
    if (frames.length == 1) {
      frames[0].imgs.clear();
    } else {
      frames.removeAt(i);
      if (i < cur) cur--;
      cur = cur.clamp(0, frames.length - 1);
    }
    reload();
    _fresh();
    changed();
  }

  void moveFrame(int from, int to) {
    flush();
    frames.insert(to, frames.removeAt(from));
    cur = to;
    reload();
    _fresh();
    changed();
  }

  void copyFrame() {
    flush();
    _clip = Map.of(frames[cur].imgs);
  }

  void pasteFrame() {
    if (_clip == null) return;
    frames[cur].imgs
      ..clear()
      ..addAll(_clip!);
    reload();
    _fresh();
    changed();
  }

  List<(int, int)> sequence() =>
      [for (var i = 0; i < frames.length; i++) (i, (frames[i].hold * 1000 / fps).round())];

  void togglePlay() {
    if (playing) {
      _t?.cancel();
      playing = false;
      changed();
      return;
    }
    flush();
    playing = true;
    var i = 0;
    void step() {
      final seq = sequence();
      if (i >= seq.length) {
        if (!loop) {
          playing = false;
          changed();
          return;
        }
        i = 0;
      }
      playFrame = seq[i].$1;
      final ms = (seq[i].$2 / speed).round();
      i++;
      tick.value++;
      _t = Timer(Duration(milliseconds: ms), step);
    }

    step();
    notifyListeners();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<ui.Image> _snap({bool all = true}) async {
    final r = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, r);
    if (all) paintDocument(c, this);
    return rec.endRecording().toImageSync(w, h);
  }

  Future<Color> sampleColor(Offset p) async {
    final b = (await (await _snap()).toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final i = (p.dy.floor().clamp(0, h - 1).toInt() * w + p.dx.floor().clamp(0, w - 1).toInt()) * 4;
    return Color.fromARGB(255, b.getUint8(i), b.getUint8(i + 1), b.getUint8(i + 2));
  }

  /// Balde: máscara calculada em isolate; cor sólida ou gradiente via shader (srcIn).
  Future<void> fill(Offset p, FillOptions o, Color c1, Color c2, {Shader? gradShader}) async {
    final l = layer;
    if (l.locked || !l.visible) return;
    final ref = o.all ? await _snap() : (l.img ?? await _snap(all: false));
    final bd = await ref.toByteData(format: ui.ImageByteFormat.rawRgba);
    final mask = await compute(floodMask, {
      'px': bd!.buffer.asUint8List(), 'w': w, 'h': h,
      'sx': p.dx.floor().clamp(0, w - 1).toInt(),
      'sy': p.dy.floor().clamp(0, h - 1).toInt(),
      'tol': (o.tol * 255).round(), 'gap': o.gap, 'grow': o.grow,
    });
    final rgba = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
    for (var i = 0; i < w * h; i++) {
      rgba[i * 4 + 3] = mask[i];
    }
    final cm = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, cm.complete);
    final m = await cm.future;
    final r = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final before = l.img;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, r);
    c.saveLayer(r, Paint());
    if (before != null) c.drawImage(before, Offset.zero, Paint());
    c.saveLayer(r, Paint());
    c.drawImage(m, Offset.zero, Paint());
    final fillPaint = Paint()..blendMode = BlendMode.srcIn..color = c1;
    if (o.pattern != 'none') {
      _paintPattern(c, r, o.pattern, o.patternScale, c1, c2);
    } else if (o.gradient) {
      fillPaint.shader = gradShader ?? ui.Gradient.linear(Offset.zero, Offset(w.toDouble(), h.toDouble()), [c1, c2]);
      c.drawRect(r, fillPaint);
    } else {
      c.drawRect(r, fillPaint);
    }
    c.restore();
    c.restore();
    final after = rec.endRecording().toImageSync(w, h);
    l.img = after;
    _push(_Cmd(() => l.img = before, () => l.img = after));
    changed();
  }

  void _paintPattern(Canvas c, Rect r, String pat, double scale, Color c1, Color c2) {
    final bg = Paint()..blendMode = BlendMode.srcIn..color = c2;
    c.drawRect(r, bg);
    final fg = Paint()..blendMode = BlendMode.srcIn..color = c1;
    final double s = scale.clamp(4.0, 128.0).toDouble();
    for (double y = 0; y < r.height; y += s) {
      for (double x = 0; x < r.width; x += s) {
        switch (pat) {
          case 'dots':
            c.drawCircle(Offset(x + s / 2, y + s / 2), s * 0.25, fg);
            break;
          case 'lines':
            c.drawRect(Rect.fromLTWH(x, y, r.width < s ? r.width : s, s * 0.2), fg);
            x = r.width;
            break;
          case 'grid':
            c.drawRect(Rect.fromLTWH(x, y, s, 1.0), fg);
            c.drawRect(Rect.fromLTWH(x, y, 1.0, s), fg);
            break;
          case 'checker':
            if (((x / s).floor() + (y / s).floor()) % 2 == 0) c.drawRect(Rect.fromLTWH(x, y, s, s), fg);
            break;
          case 'diag':
            c.drawLine(Offset(x, y + s), Offset(x + s, y), fg..strokeWidth = s * 0.15..style = PaintingStyle.stroke);
            fg.style = PaintingStyle.fill;
            break;
          case 'cross':
            c.drawRect(Rect.fromLTWH(x + s * 0.4, y, s * 0.2, s), fg);
            c.drawRect(Rect.fromLTWH(x, y + s * 0.4, s, s * 0.2), fg);
            break;
          case 'diamonds':
            final pth = Path()
              ..moveTo(x + s / 2, y)
              ..lineTo(x + s, y + s / 2)
              ..lineTo(x + s / 2, y + s)
              ..lineTo(x, y + s / 2)
              ..close();
            c.drawPath(pth, fg);
            break;
        }
      }
    }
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

void paintDocument(Canvas c, Document d,
    {List<LiveStroke>? live, int? frame, bool onion = false, bool paper = true}) {
  final r = Rect.fromLTWH(0, 0, d.w.toDouble(), d.h.toDouble());
  final f = frame ?? d.cur;
  if (paper) {
    c.drawRect(r, Paint()..color = Color(d.paperTint));
    _paintPaperTex(c, r, d.paperTex, d.paperIntensity);
  }
  c.save();
  c.clipRect(r);
  ui.Image? imgOf(Layer l, int i) => i == d.cur ? l.img : d.frames[i].imgs[l.id];
  if (onion && d.onion.on && !d.playing) {
    void ghost(int i, Color t, double op) {
      for (final l in d.layers) {
        final im = imgOf(l, i);
        if (!l.visible || im == null) continue;
        c.drawImage(im, Offset.zero,
            Paint()..colorFilter = ColorFilter.mode(t.withOpacity(op), BlendMode.srcIn));
      }
    }

    final o = d.onion;
    for (var k = o.before; k >= 1; k--) {
      if (d.cur - k >= 0) ghost(d.cur - k, o.cBefore, o.opacity * (1 - (k - 1) / (o.before + 1)));
    }
    for (var k = o.after; k >= 1; k--) {
      if (d.cur + k < d.frames.length) ghost(d.cur + k, o.cAfter, o.opacity * (1 - (k - 1) / (o.after + 1)));
    }
  }
  for (var i = 0; i < d.layers.length; i++) {
    final l = d.layers[i];
    if (!l.visible) continue;
    final im = imgOf(l, f);
    final lp = Paint()
      ..color = Color.fromRGBO(255, 255, 255, l.opacity)
      ..blendMode = l.blend;
    if (live != null && f == d.cur && i == d.active) {
      c.saveLayer(r, lp);
      if (im != null) c.drawImage(im, Offset.zero, Paint());
      for (final s in live) {
        paintStroke(c, r, s, base: im);
      }
      c.restore();
    } else if (im != null) {
      c.drawImage(im, Offset.zero, lp);
    }
  }
  c.restore();
}


void _paintPaperTex(Canvas c, Rect r, String tex, double intensity) {
  if (tex == 'plain' || intensity <= 0) return;
  final double a = intensity.clamp(0.0, 0.5).toDouble();
  final Color base = tex == 'kraft'
      ? const Color(0xFFBCA77A)
      : (tex == 'cold' ? const Color(0xFFD7DFE8) : const Color(0xFF000000));
  final p = Paint()..color = base.withOpacity(tex == 'kraft' || tex == 'cold' ? a * 0.5 : a * 0.25);
  switch (tex) {
    case 'dots':
      for (double y = 16; y < r.height; y += 16) {
        for (double x = 16; x < r.width; x += 16) {
          c.drawCircle(Offset(x, y), 1.2, p);
        }
      }
      break;
    case 'grid':
      for (double x = 0; x < r.width; x += 32) {
        c.drawRect(Rect.fromLTWH(x, 0, 1, r.height), p);
      }
      for (double y = 0; y < r.height; y += 32) {
        c.drawRect(Rect.fromLTWH(0, y, r.width, 1), p);
      }
      break;
    case 'lines':
      for (double y = 32; y < r.height; y += 32) {
        c.drawRect(Rect.fromLTWH(0, y, r.width, 1), p);
      }
      break;
    case 'kraft':
    case 'cold':
      c.drawRect(r, Paint()..color = base.withOpacity(a * 0.25));
      for (double y = 0; y < r.height; y += 8) {
        for (double x = (y % 16 == 0 ? 0.0 : 4.0); x < r.width; x += 8) {
          c.drawCircle(Offset(x, y), 0.8, Paint()..color = Colors.black.withOpacity(a * 0.08));
        }
      }
      break;
  }
}
