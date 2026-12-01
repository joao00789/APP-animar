import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/core/engine/document.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reference image stays locked beneath a new drawing layer in all frames',
      () async {
    final decoded = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      Uint8List(4 * 2 * 4)..fillRange(0, 4 * 2 * 4, 255),
      4,
      2,
      ui.PixelFormat.rgba8888,
      decoded.complete,
    );
    final source = await decoded.future;
    final doc = Document(64, 64)..addFrame();

    doc.addReferenceImage(source);

    final reference =
        doc.layers.firstWhere((layer) => layer.name == 'Imagem de referência');
    expect(reference.locked, isTrue);
    expect(doc.layers[doc.active].name, 'Desenho');
    expect(doc.layers[doc.active].locked, isFalse);
    expect(doc.active, greaterThan(doc.layers.indexOf(reference)));
    expect(doc.frames.every((frame) => frame.imgs[reference.id] != null), isTrue);
    final pixels = (await reference.img!
            .toByteData(format: ui.ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();
    expect(pixels[3], 0);
    expect(pixels[(32 * 64 + 32) * 4 + 3], 255);

    source.dispose();
    reference.img?.dispose();
    doc.dispose();
  });
}
