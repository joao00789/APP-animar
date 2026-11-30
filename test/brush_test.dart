import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/brush/brush_def.dart';

void main() {
  test('16 pincéis + 4 borrachas', () {
    expect(builtinBrushes.where((b) => !b.erase).length, 16);
    expect(builtinBrushes.where((b) => b.erase).length, 4);
  });
  test('ids únicos', () {
    final ids = builtinBrushes.map((b) => b.id).toSet();
    expect(ids.length, builtinBrushes.length);
  });
  test('json ida e volta', () {
    final b = builtinBrushes.firstWhere((e) => e.id == 'neon')
      ..glow = .33
      ..custom = true;
    final c = BrushDef.fromJson(b.toJson());
    expect(c.glow, .33);
    expect(c.style, Style.neon);
    expect(c.custom, isTrue);
  });
  test('copy não compartilha estado', () {
    final a = builtinBrushes.first;
    final c = a.copy()..size = 99;
    expect(a.size, isNot(99));
  });
}
