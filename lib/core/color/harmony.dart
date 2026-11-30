import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/painting.dart';

Color _hsl(Color c, {double dh = 0, double? l, double? s}) {
  final h = HSLColor.fromColor(c);
  return h
      .withHue((h.hue + dh) % 360)
      .withLightness((l ?? h.lightness).clamp(0.0, 1.0))
      .withSaturation((s ?? h.saturation).clamp(0.0, 1.0))
      .toColor();
}

String hex(Color c) =>
    '#${(c.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Gera paletas a partir de uma cor principal.
final harmonies = <String, List<Color> Function(Color)>{
  'Complementar': (c) => [c, _hsl(c, dh: 180)],
  'Análoga': (c) => [_hsl(c, dh: -30), c, _hsl(c, dh: 30)],
  'Triádica': (c) => [c, _hsl(c, dh: 120), _hsl(c, dh: 240)],
  'Monocromática': (c) => [for (final l in [.15, .3, .45, .6, .75, .9]) _hsl(c, l: l)],
  'Claras e escuras': (c) {
    final l = HSLColor.fromColor(c).lightness;
    return [for (final d in [-.3, -.15, 0, .15, .3]) _hsl(c, l: l + d)];
  },
  'Aleatória': (c) {
    final r = math.Random();
    return [
      for (var i = 0; i < 6; i++)
        HSLColor.fromAHSL(1, r.nextDouble() * 360, .4 + r.nextDouble() * .4,
                .3 + r.nextDouble() * .4)
            .toColor()
    ];
  },
};
