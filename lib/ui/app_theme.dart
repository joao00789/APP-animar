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
  ];
  final custom = <AppThemeSpec>[];
  late AppThemeSpec current = presets.first.copy();

  PColors get p => PColors(current.bgC, current.surfaceC, current.accentC, current.textC, Color.lerp(current.textC, current.bgC, .45)!);

  ThemeData get theme => ThemeData(
        useMaterial3: true,
        brightness: ThemeData.estimateBrightnessForColor(current.bgC) == Brightness.dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: current.bgC,
        colorScheme: ColorScheme.fromSeed(
          seedColor: current.accentC,
          brightness: ThemeData.estimateBrightnessForColor(current.bgC),
          surface: current.surfaceC,
          onSurface: current.textC,
        ),
        iconTheme: IconThemeData(color: current.textC),
        bottomSheetTheme: BottomSheetThemeData(backgroundColor: current.surfaceC, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
        sliderTheme: SliderThemeData(
          activeTrackColor: current.accentC,
          inactiveTrackColor: p.slate.withOpacity(.42),
          thumbColor: current.accentC,
          overlayColor: current.accentC.withOpacity(.18),
          valueIndicatorColor: current.accentC,
          valueIndicatorTextStyle: TextStyle(
            color: ThemeData.estimateBrightnessForColor(current.accentC) ==
                    Brightness.dark
                ? current.textC
                : current.bgC,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          trackHeight: 4,
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: 9,
            elevation: 2,
            pressedElevation: 4,
          ),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 19),
          showValueIndicator: ShowValueIndicator.always,
        ),
        appBarTheme: AppBarTheme(backgroundColor: current.bgC, foregroundColor: current.textC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: current.bgC.withOpacity(.55),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: p.slate.withOpacity(.3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: p.slate.withOpacity(.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: current.accentC, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: current.accentC,
            foregroundColor:
                ThemeData.estimateBrightnessForColor(current.accentC) ==
                        Brightness.dark
                    ? current.textC
                    : current.bgC,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: p.slate.withOpacity(.25)),
          selectedColor: current.accentC.withOpacity(.22),
        ),
      );

  Future<File> _f() async => File('${(await getApplicationDocumentsDirectory()).path}/app_theme.json');

  Future<void> load() async {
    try {
      final f = await _f();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        current = AppThemeSpec.fromJson(j['current'] as Map<String, dynamic>);
        custom.clear();
        for (final e in (j['custom'] as List? ?? [])) custom.add(AppThemeSpec.fromJson(e as Map<String, dynamic>));
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    try { await (await _f()).writeAsString(jsonEncode({'current': current.toJson(), 'custom': [for (final c in custom) c.toJson()]})); } catch (_) {}
  }

  void apply(AppThemeSpec s) { current = s.copy(); notifyListeners(); _save(); }
  void setCurrent(AppThemeSpec s) { current = s; notifyListeners(); _save(); }
  void addCustom(AppThemeSpec s) { custom.add(s); notifyListeners(); _save(); }
  void removeCustom(String id) { custom.removeWhere((c)=>c.id==id); notifyListeners(); _save(); }
}
