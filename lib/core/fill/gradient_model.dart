import 'dart:math' as math;
import 'package:flutter/material.dart';

class GradStop {
  double pos;
  Color color;
  GradStop(this.pos, this.color);
  Map<String, dynamic> toJson() => {'pos': pos, 'color': color.value};
  factory GradStop.fromJson(Map<String, dynamic> j) =>
      GradStop((j['pos'] as num).toDouble(), Color(j['color'] as int));
}

class GradientModel {
  bool radial = false;
  double angle = 0; // radians
  List<GradStop> stops;
  GradientModel({required this.stops, this.radial = false, this.angle = 0});
  factory GradientModel.def() => GradientModel(stops: [
        GradStop(0, const Color(0xFF55466F)),
        GradStop(1, const Color(0xFFE4E2E8)),
      ]);

  List<Color> get colors => [for (final s in stops) s.color];
  List<double> get positions => [for (final s in stops) s.pos.clamp(0.0, 1.0)];

  Shader shader(Rect r) {
    final cs = colors;
    final ps = positions;
    if (radial) {
      return RadialGradient(colors: cs, stops: ps, center: Alignment.center, radius: 0.8)
          .createShader(r);
    }
    return LinearGradient(
      colors: cs,
      stops: ps,
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      transform: GradientRotation(angle),
    ).createShader(r);
  }
}
