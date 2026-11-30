import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/engine/document.dart';
import 'package:studio_anim/core/engine/symmetry.dart';

void main() {
  test('espelhos', () {
    expect(mirrorFns(Sym.off, 100, 50), isEmpty);
    expect(mirrorFns(Sym.v, 100, 50).single(const Offset(10, 5)), const Offset(90, 5));
    expect(mirrorFns(Sym.h, 100, 50).single(const Offset(10, 5)), const Offset(10, 45));
    final q = mirrorFns(Sym.both, 100, 50);
    expect(q.length, 3);
    expect(q[2](const Offset(10, 5)), const Offset(90, 45));
  });
  test('limite de histórico por memória', () {
    expect(Document(512, 512).maxUndo, 50);
    expect(Document(4096, 4096).maxUndo, lessThan(50));
    expect(Document(4096, 4096).maxUndo, greaterThanOrEqualTo(8));
  });
  test('mesclar sem camada abaixo não faz nada', () {
    final d = Document(64, 64);
    d.mergeDown();
    expect(d.layers.length, 1);
    d.addLayer();
    d.mergeDown();
    expect(d.layers.length, 1);
  });
}
