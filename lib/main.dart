import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ui/app_scope.dart';
import 'ui/app_theme.dart';
import 'ui/home.dart';
import 'ui/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final theme = AppThemeState();
  await theme.load();
  await SystemChrome.setPreferredOrientations(
    theme.orientation == 'landscape'
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [DeviceOrientation.portraitUp],
  );
  P.bind(theme);
  runApp(App(theme: theme));
}

class App extends StatelessWidget {
  final AppThemeState theme;
  const App({super.key, required this.theme});
  @override
  Widget build(BuildContext c) => AppScope(
        state: theme,
        child: AnimatedBuilder(
          animation: theme,
          builder: (_, __) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Studio Anim',
            theme: buildTheme(theme),
            themeAnimationDuration: const Duration(milliseconds: 420),
            themeAnimationCurve: Curves.easeInOutCubic,
            builder: (context, child) => AnimatedContainer(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeInOutCubic,
              decoration: BoxDecoration(
                color: theme.current.gradient ? null : theme.current.bgC,
                gradient: theme.current.gradient
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(theme.current.gradA),
                          Color(theme.current.gradB),
                        ],
                      )
                    : null,
              ),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const HomeScreen(),
          ),
        ),
      );
}
