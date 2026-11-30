import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show compute, ValueNotifier;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../engine/document.dart';
import 'gif.dart';

enum Fmt { gif, mp4, pngSeq, pngFrame }

class ExportOpts {
  Fmt fmt = Fmt.gif;
  double scale = 1, quality = .7;
  bool transparent = false, loop = true;
}

class Exporter {
  static Future<ui.Image> render(Document d, int i, double scale, bool transparent,
      {bool even = false}) async {
    var w = (d.w * scale).round().clamp(2, 8192), h = (d.h * scale).round().clamp(2, 8192);
    if (even) {
      w += w % 2;
      h += h % 2;
    }
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
    c.scale(w / d.w, h / d.h);
    paintDocument(c, d, frame: i, paper: !transparent);
    return rec.endRecording().toImageSync(w, h);
  }

  static Future<Uint8List> png(ui.Image im) async =>
      (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();

  /// Retorna os caminhos dos arquivos gerados. [prog] vai de 0 a 1.
  static Future<List<String>> run(Document d, ExportOpts o, ValueNotifier<double> prog) async {
    d.flush();
    final dir = Directory('${(await getTemporaryDirectory()).path}/exp_${DateTime.now().millisecondsSinceEpoch}')
      ..createSync(recursive: true);
    final safe = d.name.replaceAll(RegExp(r'[^\w\-]+'), '_');
    final n = d.frames.length;
    final tr = o.transparent && o.fmt != Fmt.mp4;
    String num(int i) => (i + 1).toString().padLeft(4, '0');
    switch (o.fmt) {
      case Fmt.pngFrame:
        final p = '${dir.path}/${safe}_${num(d.cur)}.png';
        await File(p).writeAsBytes(await png(await render(d, d.cur, o.scale, tr)));
        return [p];
      case Fmt.pngSeq:
        final out = <String>[];
        for (var i = 0; i < n; i++) {
          final p = '${dir.path}/${safe}_${num(i)}.png';
          await File(p).writeAsBytes(await png(await render(d, i, o.scale, tr)));
          out.add(p);
          prog.value = (i + 1) / n;
        }
        return out;
      case Fmt.gif:
        final lz = <Uint8List>[], delays = <int>[];
        var w = 0, h = 0;
        for (var i = 0; i < n; i++) {
          final im = await render(d, i, o.scale, tr);
          w = im.width;
          h = im.height;
          final px = (await im.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          lz.add(await compute(lzwEncode, quantize(px, tr)));
          delays.add(((d.frames[i].hold * 100 / d.fps).round()).clamp(2, 6000));
          prog.value = (i + 1) / n;
        }
        final p = '${dir.path}/$safe.gif';
        await File(p).writeAsBytes(buildGif(w, h, lz, delays, loop: o.loop, transparent: tr));
        return [p];
      case Fmt.mp4:
        final files = <String>[];
        var w = 0, h = 0;
        for (var i = 0; i < n; i++) {
          final im = await render(d, i, o.scale, false, even: true);
          w = im.width;
          h = im.height;
          final p = '${dir.path}/f$i.png';
          await File(p).writeAsBytes(await png(im));
          files.add(p);
          prog.value = (i + 1) / (n + 1);
        }
        final out = '${dir.path}/$safe.mp4';
        await const MethodChannel('sanim/mp4').invokeMethod('encode', {
          'files': files,
          'durMs': [for (final f in d.frames) (f.hold * 1000 / d.fps).round()],
          'w': w, 'h': h, 'out': out,
          'bitrate': (w * h * o.quality * 8).round().clamp(500000, 24000000),
        });
        prog.value = 1;
        return [out];
    }
  }
}
