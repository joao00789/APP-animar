import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/brush/brush_def.dart';
import 'package:studio_anim/core/brush/brush_engine.dart';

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
      ..custom = true
      ..accumulate = true;
    final c = BrushDef.fromJson(b.toJson());
    expect(c.glow, .33);
    expect(c.style, Style.neon);
    expect(c.custom, isTrue);
    expect(c.accumulate, isTrue);
  });
  test('copy não compartilha estado', () {
    final a = builtinBrushes.first;
    a.copy()..size = 99;
    expect(a.size, isNot(99));
  });

  test('traço uniforme evita acúmulo de alpha entre carimbos', () async {
    Future<int> renderCenterAlpha(bool accumulate) async {
      final brush = BrushDef(
        id: 'test',
        name: 'Test',
        cat: 'Test',
        style: Style.hard,
        size: 12,
        flow: .5,
        spacing: .1,
        accumulate: accumulate,
      );
      final stroke = LiveStroke(brush, const ui.Color(0xFF202020), null)
        ..pts.addAll([
          const StrokePoint(ui.Offset(10, 16), 1),
          const StrokePoint(ui.Offset(30, 16), 1),
        ]);
      final rect = const ui.Rect.fromLTWH(0, 0, 40, 32);
      final recorder = ui.PictureRecorder();
      paintStroke(ui.Canvas(recorder), rect, stroke);
      final image = recorder.endRecording().toImageSync(40, 32);
      final pixel = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .getUint8((16 * 40 + 20) * 4 + 3);
      image.dispose();
      return pixel;
    }

    final evenAlpha = await renderCenterAlpha(false);
    final buildUpAlpha = await renderCenterAlpha(true);
    expect(evenAlpha, inInclusiveRange(100, 150));
    expect(buildUpAlpha, greaterThan(evenAlpha + 40));
  });
}
