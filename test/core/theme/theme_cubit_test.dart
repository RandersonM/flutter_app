import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opfan/core/services/config/i_theme_service.dart';
import 'package:opfan/core/theme/bloc/theme_cubit.dart';
import 'package:opfan/core/theme/bloc/theme_state.dart';

/// Persists only when the test releases [persisted].
class _GatedThemeService implements IThemeService {
  final persisted = Completer<void>();

  @override
  bool isDarkMode = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> persistToggle() async {
    await persisted.future;
    isDarkMode = !isDarkMode;
  }

  @override
  Future<void> persistDarkMode(bool isDark) async {
    await persisted.future;
    isDarkMode = isDark;
  }
}

void main() {
  group('ThemeCubit behaviour', () {
    test('reflects the persisted theme after a toggle', () async {
      final service = _GatedThemeService()..persisted.complete();
      final cubit = ThemeCubit(service);

      await cubit.toggleTheme();

      expect(cubit.state, const ThemeState(isDarkMode: true));
      await cubit.close();
    });

    test('drops a toggle that persists after close', () async {
      final service = _GatedThemeService();
      final cubit = ThemeCubit(service);

      final toggling = cubit.toggleTheme();
      await cubit.close();
      service.persisted.complete();
      await toggling;

      expect(cubit.state, const ThemeState(isDarkMode: false));
    });
  });
}
