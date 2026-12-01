import 'package:flutter/material.dart';
import 'app_theme.dart';

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: builder(sheetContext),
      ),
    );

/// Paleta dinâmica (tema). Sem neon na interface.
class P {
  static AppThemeState? _s;
  static void bind(AppThemeState s) => _s = s;
  static AppThemeSpec get _c => _s?.current ?? _fallback;
  static final _fallback = AppThemeSpec(id: 'd', name: 'd', bg: 0xFF25282D, surface: 0xFF30343B, accent: 0xFFA897D6, text: 0xFFE4E2E8);
  static Color get bg => Color(_c.bg);
  static Color get graphite => Color(_c.surface);
  static Color get surface => Color(_c.surface);
  static Color get accent => Color(_c.accent);
  static Color get text => Color(_c.text);
  static Color get slate => Color.lerp(text, bg, .45)!;
  // legacy names used in code
  static Color get night => Color.lerp(surface, const Color(0xFF34465C), .3)!;
  static Color get green => const Color(0xFF38594E);
  static Color get wine => const Color(0xFF704C5A);
  static Color get violet => accent;
}

ThemeData buildTheme(AppThemeState s) => s.theme;
