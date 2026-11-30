import 'package:flutter/material.dart';

/// Paleta escura de baixo cansaço visual. Sem neon na interface.
class P {
  static const bg = Color(0xFF25282D);
  static const graphite = Color(0xFF30343B);
  static const night = Color(0xFF34465C);
  static const green = Color(0xFF38594E);
  static const wine = Color(0xFF704C5A);
  static const violet = Color(0xFF55466F);
  static const slate = Color(0xFF485765);
  static const text = Color(0xFFE4E2E8);
  static const accent = Color(0xFFA897D6);
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: P.bg,
      colorScheme: const ColorScheme.dark(
          primary: P.accent, surface: P.graphite, onSurface: P.text),
      bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: P.graphite,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
      sliderTheme: const SliderThemeData(
          activeTrackColor: P.accent,
          inactiveTrackColor: P.slate,
          thumbColor: P.accent,
          trackHeight: 3),
    );
