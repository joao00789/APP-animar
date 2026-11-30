import 'package:flutter/material.dart';
import 'ui/theme.dart';
import 'ui/home.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Studio Anim',
      theme: buildTheme(),
      home: const HomeScreen());
}
