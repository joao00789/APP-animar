import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/brush/brush_def.dart';

void main() {
  test('pincéis integrados e quatro modalidades de borracha', () {
    expect(builtinBrushes.where((b) => !b.erase).length, 19);
    expect(builtinBrushes.where((b) => b.erase).length, 4);
  });
  test('inclui pincéis de efeitos de energia', () {
    final effects = builtinBrushes.where((b) => b.cat == 'Efeitos');
    expect(effects.map((b) => b.id), containsAll([
      'neon',
      'power_arc',
      'power_aura',
      'power_burst',
    ]));
    expect(effects.where((b) => b.style == Style.neon).length, greaterThanOrEqualTo(4));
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
    a.copy()..size = 99;
    expect(a.size, isNot(99));
  });
}
