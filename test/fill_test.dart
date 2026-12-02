import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/color/harmony.dart';
import 'package:studio_anim/core/fill/flood_fill.dart';
import 'package:studio_anim/core/fill/gradient_model.dart';
import 'dart:ui';

Uint8List _ring({bool gap = false}) {
  const w = 20;
  final px = Uint8List(w * w * 4)..fillRange(0, w * w * 4, 255);
  void black(int x, int y) {
    final i = (y * w + x) * 4;
    px[i] = px[i + 1] = px[i + 2] = 0;
  }
  for (var k = 5; k <= 14; k++) {
    black(k, 5); black(k, 14); black(5, k); black(14, k);
  }
  if (gap) {
    final i = (10 * w + 5) * 4;
    px[i] = px[i + 1] = px[i + 2] = 255;
  }
  return px;
}

Uint8List _fill(Uint8List px, int gap) => floodMask({'px': px, 'w': 20, 'h': 20, 'sx': 10, 'sy': 10, 'tol': 20, 'gap': gap, 'grow': 0});

void main() {
  test('preenche só o interior de região fechada', () {
    final m = _fill(_ring(), 0);
    expect(m[10 * 20 + 10], 255);
    expect(m[0], 0);
  });
  test('sem gap closing vaza pela falha', () {
    expect(_fill(_ring(gap: true), 0)[0], greaterThan(0));
  });
  test('gap closing impede o vazamento', () {
    final m = _fill(_ring(gap: true), 2);
    expect(m[0], 0);
    expect(m[10 * 20 + 10], 255);
  });
  test('harmonias', () {
    const c = Color(0xFFFF0000);
    expect(harmonies['Triádica']!(c).length, 3);
    expect(hex(c), '#FF0000');
  });
  test('gradiente adiciona ponto ordenado e remove com mínimo de dois', () {
    final g = GradientModel.def();
    g.addStop(.5);
    expect(g.stops.length, 3);
    expect(g.stops.map((s) => s.pos), orderedEquals([0.0, 0.5, 1.0]));
    g.removeStopAt(1);
    expect(g.stops.length, 2);
    g.removeStopAt(0);
    expect(g.stops.length, 2);
  });
  test('gradiente serializa stops, tipo e ângulo', () {
    final g = GradientModel.def()
      ..radial = true
      ..angle = 1.2;
    g.addStop(.4, const Color(0xFF123456));
    final restored = GradientModel.fromJson(g.toJson());
    expect(restored.radial, true);
    expect(restored.angle, 1.2);
    expect(restored.stops.length, 3);
  });
}
