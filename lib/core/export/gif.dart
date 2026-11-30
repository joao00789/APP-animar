import 'dart:typed_data';

/// Paleta fixa 6x7x6 (252 cores) + índice 255 transparente.
Uint8List quantize(Uint8List px, bool transparent) {
  final n = px.length ~/ 4, o = Uint8List(n);
  for (var i = 0; i < n; i++) {
    final j = i * 4;
    if (transparent && px[j + 3] < 128) {
      o[i] = 255;
      continue;
    }
    o[i] = ((px[j] * 5 + 127) ~/ 255) * 42 +
        ((px[j + 1] * 6 + 127) ~/ 255) * 6 +
        ((px[j + 2] * 5 + 127) ~/ 255);
  }
  return o;
}

/// LZW do GIF (código mínimo 8). Roda em isolate via compute.
Uint8List lzwEncode(Uint8List data) {
  final bytes = <int>[];
  var acc = 0, bits = 0, size = 9, next = 258;
  final dict = <int, int>{};
  void put(int code) {
    acc |= code << bits;
    bits += size;
    while (bits >= 8) {
      bytes.add(acc & 255);
      acc >>= 8;
      bits -= 8;
    }
  }

  put(256);
  var p = data[0];
  for (var i = 1; i < data.length; i++) {
    final c = data[i], k = (p << 8) | c, e = dict[k];
    if (e != null) {
      p = e;
      continue;
    }
    put(p);
    if (next == 4096) {
      put(256);
      dict.clear();
      next = 258;
      size = 9;
    } else {
      if (next >= (1 << size)) size++;
      dict[k] = next++;
    }
    p = c;
  }
  put(p);
  put(257);
  if (bits > 0) bytes.add(acc & 255);
  return Uint8List.fromList(bytes);
}

Uint8List buildGif(int w, int h, List<Uint8List> lzw, List<int> delays,
    {required bool loop, required bool transparent}) {
  final b = BytesBuilder();
  void u16(int v) {
    b.addByte(v & 255);
    b.addByte((v >> 8) & 255);
  }

  b.add('GIF89a'.codeUnits);
  u16(w);
  u16(h);
  b.add([0xF7, 0, 0]);
  for (var i = 0; i < 256; i++) {
    if (i < 252) {
      b.add([(i ~/ 42) * 255 ~/ 5, ((i % 42) ~/ 6) * 255 ~/ 6, (i % 6) * 255 ~/ 5]);
    } else {
      b.add([0, 0, 0]);
    }
  }
  if (loop) {
    b.add([0x21, 0xFF, 0x0B]);
    b.add('NETSCAPE2.0'.codeUnits);
    b.add([3, 1, 0, 0, 0]);
  }
  for (var f = 0; f < lzw.length; f++) {
    b.add([0x21, 0xF9, 4, (2 << 2) | (transparent ? 1 : 0)]);
    u16(delays[f]);
    b.add([255, 0, 0x2C]);
    u16(0);
    u16(0);
    u16(w);
    u16(h);
    b.add([0, 8]);
    final d = lzw[f];
    for (var p = 0; p < d.length; p += 255) {
      final e = p + 255 < d.length ? p + 255 : d.length;
      b.addByte(e - p);
      b.add(d.sublist(p, e));
    }
    b.addByte(0);
  }
  b.addByte(0x3B);
  return b.toBytes();
}
