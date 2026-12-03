import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/brush/brush_def.dart';
import 'package:studio_anim/core/brush/brush_engine.dart';

void main() {
  test('pincéis integrados e quatro modalidades de borracha', () {
    expect(builtinBrushes.where((b) => !b.erase).length, greaterThanOrEqualTo(38));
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

  test('borracha remove pixels da camada em vez de pintar por cima', () async {
    final brush = builtinBrushes.firstWhere((b) => b.id == 'eraser').copy()
      ..size = 12
      ..opacity = 1
      ..strength = 1;
    final stroke = LiveStroke(brush, const ui.Color(0xFF202020), null)
      ..pts.addAll([
        const StrokePoint(ui.Offset(10, 16), 1),
        const StrokePoint(ui.Offset(30, 16), 1),
      ]);
    const rect = ui.Rect.fromLTWH(0, 0, 40, 32);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(rect, ui.Paint()..color = const ui.Color(0xFF3366CC));
    paintStroke(canvas, rect, stroke);

    final image = recorder.endRecording().toImageSync(40, 32);
    final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
    expect(pixels.getUint8((16 * 40 + 20) * 4 + 3), 0);
    expect(pixels.getUint8((4 * 40 + 4) * 4 + 3), 255);
  });

  test('cache incremental preserva o traço longo e libera seus segmentos',
      () async {
    Future<List<int>> render(bool cache) async {
      final brush = builtinBrushes.firstWhere((b) => b.id == 'pencil').copy()
        ..size = 7
        ..flow = .8
        ..spacing = .12;
      final stroke = LiveStroke(brush, const ui.Color(0xFF202020), null,
          cacheEnabled: cache);
      for (var i = 0; i < 120; i++) {
        final x = 8.0 + i * 1.5;
        final y = 24.0 + 8 * (i % 2);
        stroke.pts.add(StrokePoint(ui.Offset(x, y), 1));
      }

      const rect = ui.Rect.fromLTWH(0, 0, 200, 48);
      final recorder = ui.PictureRecorder();
      paintStroke(ui.Canvas(recorder), rect, stroke);
      final image = recorder.endRecording().toImageSync(200, 48);
      final bytes =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
      image.dispose();
      final snapshot = List<int>.from(bytes);
      if (cache) {
        expect(stroke.cachedPictureCount, greaterThan(0));
        stroke.disposeCache();
        expect(stroke.cachedPictureCount, 0);
      }
      return snapshot;
    }

    expect(await render(true), equals(await render(false)));
  });
}
