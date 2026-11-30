import 'package:flutter/widgets.dart';
import 'app_theme.dart';

class AppScope extends InheritedNotifier<AppThemeState> {
  const AppScope({super.key, required AppThemeState state, required super.child}) : super(notifier: state);
  static AppThemeState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppThemeState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
