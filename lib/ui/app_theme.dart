import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AppThemeSpec {
  String id;
  String name;
  int bg;
  int surface;
  int accent;
  int text;
  bool gradient;
  int gradA;
  int gradB;
  AppThemeSpec({
    required this.id,
    required this.name,
    required this.bg,
    required this.surface,
    required this.accent,
    required this.text,
    this.gradient = false,
    int? gradA,
    int? gradB,
  })  : gradA = gradA ?? bg,
        gradB = gradB ?? surface;

  Color get bgC => Color(bg);
  Color get surfaceC => Color(surface);
  Color get accentC => Color(accent);
  Color get textC => Color(text);

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'bg': bg, 'surface': surface, 'accent': accent, 'text': text,
        'gradient': gradient, 'gradA': gradA, 'gradB': gradB,
      };
  factory AppThemeSpec.fromJson(Map<String, dynamic> j) => AppThemeSpec(
        id: j['id'] as String,
        name: j['name'] as String,
        bg: j['bg'] as int,
        surface: j['surface'] as int,
        accent: j['accent'] as int,
        text: j['text'] as int,
        gradient: j['gradient'] == true,
        gradA: j['gradA'] as int?,
        gradB: j['gradB'] as int?,
      );
  AppThemeSpec copy() => AppThemeSpec.fromJson(toJson());
}

class PColors {
  final Color bg, surface, accent, text, slate;
  const PColors(this.bg, this.surface, this.accent, this.text, this.slate);
}

class AppThemeState extends ChangeNotifier {
  final presets = <AppThemeSpec>[
    AppThemeSpec(id: 'dark', name: 'Grafite', bg: 0xFF25282D, surface: 0xFF30343B, accent: 0xFFA897D6, text: 0xFFE4E2E8),
    AppThemeSpec(id: 'night', name: 'Azul noite', bg: 0xFF1E2833, surface: 0xFF34465C, accent: 0xFF8FB3E8, text: 0xFFE4EAF2),
    AppThemeSpec(id: 'green', name: 'Verde escuro', bg: 0xFF202A26, surface: 0xFF38594E, accent: 0xFF9BC7B4, text: 0xFFE4ECE8),
    AppThemeSpec(id: 'wine', name: 'Vinho', bg: 0xFF2A2024, surface: 0xFF704C5A, accent: 0xFFD4A0B3, text: 0xFFF0E4E8),
    AppThemeSpec(id: 'violet', name: 'Roxo escuro', bg: 0xFF241F2B, surface: 0xFF55466F, accent: 0xFFC0B0E0, text: 0xFFEAE4F0),
    AppThemeSpec(id: 'slate', name: 'Cinza azulado', bg: 0xFF232A30, surface: 0xFF485765, accent: 0xFFAFC2D6, text: 0xFFE4E8EC),
    AppThemeSpec(id: 'moss', name: 'Musgo', bg: 0xFF18231F, surface: 0xFF263B32, accent: 0xFF9DBB9E, text: 0xFFE6ECE4),
    AppThemeSpec(id: 'copper', name: 'Cobre', bg: 0xFF211E1B, surface: 0xFF39302A, accent: 0xFFC98D68, text: 0xFFF0E8DF),
    AppThemeSpec(id: 'ocean', name: 'Mar profundo', bg: 0xFF17242B, surface: 0xFF263A42, accent: 0xFF73B7B2, text: 0xFFE0ECEA),
  ];
  final custom = <AppThemeSpec>[];
  late AppThemeSpec current = presets.first.copy();
  String orientation = 'portrait';

  PColors get p => PColors(current.bgC, current.surfaceC, current.accentC, current.textC, Color.lerp(current.textC, current.bgC, .45)!);

  ThemeData get theme => ThemeData(
        useMaterial3: true,
        brightness: ThemeData.estimateBrightnessForColor(current.bgC) == Brightness.dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor:
            current.gradient ? Colors.transparent : current.bgC,
        colorScheme: ColorScheme.fromSeed(seedColor: current.accentC, brightness: ThemeData.estimateBrightnessForColor(current.bgC), surface: current.surfaceC, onSurface: current.textC),
        bottomSheetTheme: BottomSheetThemeData(backgroundColor: current.surfaceC, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
        sliderTheme: SliderThemeData(activeTrackColor: current.accentC, inactiveTrackColor: p.slate, thumbColor: current.accentC, trackHeight: 3),
        appBarTheme: AppBarTheme(backgroundColor: current.bgC, foregroundColor: current.textC),
      );

  Future<File> _f() async => File('${(await getApplicationDocumentsDirectory()).path}/app_theme.json');

  Future<void> load() async {
    try {
      final f = await _f();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        current = AppThemeSpec.fromJson(j['current'] as Map<String, dynamic>);
        orientation =
            j['orientation'] == 'landscape' ? 'landscape' : 'portrait';
        custom.clear();
        for (final e in (j['custom'] as List? ?? [])) custom.add(AppThemeSpec.fromJson(e as Map<String, dynamic>));
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    try { await (await _f()).writeAsString(jsonEncode({'current': current.toJson(), 'custom': [for (final c in custom) c.toJson()], 'orientation': orientation})); } catch (_) {}
  }

  void apply(AppThemeSpec s) { current = s.copy(); notifyListeners(); _save(); }
  void setCurrent(AppThemeSpec s) { current = s; notifyListeners(); _save(); }
  void setOrientation(String value) {
    if (value != 'portrait' && value != 'landscape') return;
    orientation = value;
    notifyListeners();
    _save();
  }
  void addCustom(AppThemeSpec s) { custom.add(s); notifyListeners(); _save(); }
  void removeCustom(String id) { custom.removeWhere((c)=>c.id==id); notifyListeners(); _save(); }
}
