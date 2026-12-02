import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ui/app_scope.dart';
import 'ui/app_theme.dart';
import 'ui/home.dart';
import 'ui/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final theme = AppThemeState();
  await theme.load();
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
            home: const HomeScreen(),
          ),
        ),
      );
}
