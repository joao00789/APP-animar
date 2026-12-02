import 'package:flutter_test/flutter_test.dart';
import 'package:studio_anim/ui/app_theme.dart';

void main() {
  test('orientation preference accepts portrait and landscape only', () {
    final theme = AppThemeState();
    expect(theme.orientation, 'portrait');

    theme.setOrientation('landscape');
    expect(theme.orientation, 'landscape');

    theme.setOrientation('portrait');
    expect(theme.orientation, 'portrait');

    theme.setOrientation('diagonal');
    expect(theme.orientation, 'portrait');
    theme.dispose();
  });
}
