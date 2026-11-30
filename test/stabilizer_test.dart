import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/engine/stabilizer.dart';

void main() {
  test('primeiro ponto passa direto', () {
    expect(Stabilizer(.5).add(const Offset(10, 10)), const Offset(10, 10));
  });
  test('suaviza e converge', () {
    final s = Stabilizer(.5)..add(Offset.zero);
    final p = s.add(const Offset(10, 0));
    expect(p.dx, closeTo(5, 1e-6));
    var q = p;
    for (var i = 0; i < 30; i++) {
      q = s.add(const Offset(10, 0));
    }
    expect(q.dx, closeTo(10, 1e-3));
  });
  test('amount 0 não suaviza', () {
    final s = Stabilizer(0)..add(Offset.zero);
    expect(s.add(const Offset(7, 3)), const Offset(7, 3));
  });
}
