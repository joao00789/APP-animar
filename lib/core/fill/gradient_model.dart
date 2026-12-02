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
  List<double> get positions => [
        for (final s in stops) s.pos.clamp(0.0, 1.0).toDouble()
      ];

  void sortStops() {
    stops.sort((a, b) => a.pos.compareTo(b.pos));
  }

  void addStop(double pos, [Color? color]) {
    pos = pos.clamp(0.0, 1.0).toDouble();
    final left = stops.where((s) => s.pos <= pos).isEmpty
        ? null
        : stops.where((s) => s.pos <= pos).last;
    final right = stops.where((s) => s.pos >= pos).isEmpty
        ? null
        : stops.where((s) => s.pos >= pos).first;
    Color interpolated;
    if (left == null) {
      interpolated = right?.color ?? const Color(0xFFFFFFFF);
    } else if (right == null) {
      interpolated = left.color;
    } else if (left.pos == right.pos) {
      interpolated = left.color;
    } else {
      final t = ((pos - left.pos) / (right.pos - left.pos))
          .clamp(0.0, 1.0)
          .toDouble();
      interpolated = Color.lerp(left.color, right.color, t) ?? left.color;
    }
    stops.add(GradStop(pos, color ?? interpolated));
    sortStops();
  }

  void setStopPosition(int index, double pos) {
    if (index < 0 || index >= stops.length) return;
    stops[index].pos = pos.clamp(0.0, 1.0).toDouble();
    sortStops();
  }

  void removeStopAt(int index) {
    if (stops.length <= 2 || index < 0 || index >= stops.length) return;
    stops.removeAt(index);
  }

  Map<String, dynamic> toJson() => {
        'radial': radial,
        'angle': angle,
        'stops': [for (final s in stops) s.toJson()],
      };

  factory GradientModel.fromJson(Map<String, dynamic> j) {
    final parsed = <GradStop>[
      for (final s in (j['stops'] as List?) ?? const [])
        GradStop.fromJson(s as Map<String, dynamic>)
    ];
    if (parsed.isEmpty) parsed.addAll(GradientModel.def().stops);
    if (parsed.length == 1) parsed.add(GradStop(1, parsed.first.color));
    final model = GradientModel(
      radial: j['radial'] as bool? ?? false,
      angle: (j['angle'] as num?)?.toDouble() ?? 0,
      stops: parsed,
    );
    model.sortStops();
    return model;
  }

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
