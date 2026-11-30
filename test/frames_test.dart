import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/engine/document.dart';
import 'package:studio_anim/core/export/gif.dart';

void main() {
  test('frames: adicionar, duplicar, mover, excluir', () {
    final d = Document(64, 64);
    d.addFrame();
    d.addFrame(dup: true);
    expect(d.frames.length, 3);
    final id = d.frames[2].id;
    d.moveFrame(2, 0);
    expect(d.frames[0].id, id);
    d.deleteFrame(0);
    expect(d.frames.length, 2);
    d.deleteFrame(0);
    d.deleteFrame(0);
    expect(d.frames.length, 1);
  });
  test('sequência respeita duração e fps', () {
    final d = Document(8, 8)..fps = 10;
    d.addFrame();
    d.frames[0].hold = 3;
    expect(d.sequence(), [(0, 300), (1, 100)]);
  });
  test('gif: cabeçalho, trailer e quantização', () {
    final px = Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 0]);
    final q = quantize(px, true);
    expect(q[1], 255);
    expect(q[0], lessThan(252));
    final g = buildGif(2, 1, [lzwEncode(q)], [10], loop: true, transparent: true);
    expect(String.fromCharCodes(g.sublist(0, 6)), 'GIF89a');
    expect(g.last, 0x3B);
  });
}
