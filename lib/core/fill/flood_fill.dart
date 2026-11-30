import 'dart:math' as math;
import 'dart:typed_data';

class FillOptions {
  double tol = .15; // tolerância de cor (0..1)
  int gap = 3; // fechamento de falhas em px
  int grow = 1; // expandir (+) / contrair (-) em px
  bool all = false; // considerar todas as camadas
  bool gradient = false; // usa gradiente
  String pattern = 'none'; // none,dots,lines,grid,checker,diag,cross,diamonds
  double patternScale = 16;
}

Uint8List _dilate(Uint8List s, int w, int h, int r) {
  final t = Uint8List(w * h), o = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final ps = Int32List(w + 1);
    for (var x = 0; x < w; x++) {
      ps[x + 1] = ps[x] + s[y * w + x];
    }
    for (var x = 0; x < w; x++) {
      t[y * w + x] = ps[math.min(w, x + r + 1)] - ps[math.max(0, x - r)] > 0 ? 1 : 0;
    }
  }
  for (var x = 0; x < w; x++) {
    final ps = Int32List(h + 1);
    for (var y = 0; y < h; y++) {
      ps[y + 1] = ps[y] + t[y * w + x];
    }
    for (var y = 0; y < h; y++) {
      o[y * w + x] = ps[math.min(h, y + r + 1)] - ps[math.max(0, y - r)] > 0 ? 1 : 0;
    }
  }
  return o;
}

Uint8List _erode(Uint8List s, int w, int h, int r) {
  final inv = Uint8List(w * h);
  for (var i = 0; i < inv.length; i++) {
    inv[i] = 1 - s[i];
  }
  final d = _dilate(inv, w, h, r);
  for (var i = 0; i < d.length; i++) {
    d[i] = 1 - d[i];
  }
  return d;
}

/// Roda em isolate (compute). Retorna máscara de alpha (0..255) w*h.
/// 1) "similar" = pixels dentro da tolerância da cor da semente.
/// 2) paredes = não similares, dilatadas por `gap` (fecha pequenas aberturas).
/// 3) flood scanline a partir da semente; 4) região reexpandida por `gap` só sobre
/// pixels similares (preenche até a linha); 5) expandir/contrair; 6) bordas suaves.
Uint8List floodMask(Map<String, dynamic> a) {
  final Uint8List px = a['px'];
  final int w = a['w'], h = a['h'], sx = a['sx'], sy = a['sy'];
  final int tol = a['tol'], gap = a['gap'], grow = a['grow'];
  final n = w * h, si = (sy * w + sx) * 4;
  final r0 = px[si], g0 = px[si + 1], b0 = px[si + 2], a0 = px[si + 3];
  final sim = Uint8List(n), wall = Uint8List(n);
  for (var i = 0; i < n; i++) {
    final j = i * 4;
    final d = math.max(math.max((px[j] - r0).abs(), (px[j + 1] - g0).abs()),
        math.max((px[j + 2] - b0).abs(), (px[j + 3] - a0).abs()));
    sim[i] = d <= tol ? 1 : 0;
    wall[i] = 1 - sim[i];
  }
  var g = gap;
  var blocked = g > 0 ? _dilate(wall, w, h, g) : wall;
  if (blocked[sy * w + sx] == 1) {
    g = 0;
    blocked = wall;
  }
  final out = Uint8List(n);
  bool ok(int x, int y) => blocked[y * w + x] == 0 && out[y * w + x] == 0;
  final st = <int>[sx, sy];
  while (st.isNotEmpty) {
    final y = st.removeLast(), x = st.removeLast();
    if (!ok(x, y)) continue;
    var l = x, r = x;
    while (l > 0 && ok(l - 1, y)) {
      l--;
    }
    while (r < w - 1 && ok(r + 1, y)) {
      r++;
    }
    for (var i = l; i <= r; i++) {
      out[y * w + i] = 1;
    }
    for (final ny in [y - 1, y + 1]) {
      if (ny < 0 || ny >= h) continue;
      var run = false;
      for (var i = l; i <= r; i++) {
        final o = ok(i, ny);
        if (o && !run) {
          st.add(i);
          st.add(ny);
          run = true;
        } else if (!o) {
          run = false;
        }
      }
    }
  }
  var m = out;
  if (g > 0) {
    m = _dilate(out, w, h, g);
    for (var i = 0; i < n; i++) {
      if (m[i] == 1 && sim[i] == 0) m[i] = 0;
    }
  }
  if (grow > 0) m = _dilate(m, w, h, grow);
  if (grow < 0) m = _erode(m, w, h, -grow);
  final res = Uint8List(n);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var s = 0;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx, yy = y + dy;
          if (xx >= 0 && yy >= 0 && xx < w && yy < h) s += m[yy * w + xx];
        }
      }
      res[y * w + x] = (s * 255 / 9).round();
    }
  }
  return res;
}
