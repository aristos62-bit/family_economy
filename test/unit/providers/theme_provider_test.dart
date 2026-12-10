// ============================================================
// FILE: theme_provider_test.dart
// Path: test/unit/providers/theme_provider_test.dart
// Ρόλος: AUD-026 — σταθερό wire format για το theme_mode.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/providers/theme_provider.dart';
import 'package:material_ui/material_ui.dart';

Future<String?> _storedThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('theme_mode');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('ThemeProvider wire format', () {
    test('γράφει ρητά system/light/dark', () async {
      final provider = ThemeProvider();

      await provider.setThemeMode(ThemeMode.dark);
      expect(await _storedThemeMode(), 'dark');

      await provider.setThemeMode(ThemeMode.light);
      expect(await _storedThemeMode(), 'light');

      await provider.setThemeMode(ThemeMode.system);
      expect(await _storedThemeMode(), 'system');
    });

    test('round-trip και για τις τρεις τιμές', () async {
      const values = <ThemeMode, String>{
        ThemeMode.system: 'system',
        ThemeMode.light: 'light',
        ThemeMode.dark: 'dark',
      };

      for (final entry in values.entries) {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'theme_mode': entry.value,
        });
        final provider = ThemeProvider();
        await provider.initialize();

        expect(provider.themeMode, entry.key, reason: entry.value);
        expect(provider.isInitialized, isTrue);
      }
    });

    test('διαβάζει την τιμή της 2.4.11', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'theme_mode': 'dark',
      });
      final provider = ThemeProvider();

      await provider.initialize();

      expect(provider.themeMode, ThemeMode.dark);
    });

    test('άγνωστη τιμή → system', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'theme_mode': 'obfuscated_name',
      });
      final provider = ThemeProvider();

      await provider.initialize();

      expect(provider.themeMode, ThemeMode.system);
    });

    test('απούσα τιμή → system', () async {
      final provider = ThemeProvider();

      await provider.initialize();

      expect(provider.themeMode, ThemeMode.system);
    });
  });
}
