import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadka/core/theme/app_theme.dart';

void main() {
  group('Diet-Type Visual System Tests', () {
    test('Diet colors match exact README specifications in light mode', () {
      expect(AppTheme.veganColor, const Color(0xFF1B5E20));
      expect(AppTheme.veganBg, const Color(0xFFE8F5E9));

      expect(AppTheme.vegetarianColor, const Color(0xFF388E3C));
      expect(AppTheme.vegetarianBg, const Color(0xFFF1F8E9));

      expect(AppTheme.eggetarianColor, const Color(0xFFF57F17));
      expect(AppTheme.eggetarianBg, const Color(0xFFFFF8E1));

      expect(AppTheme.nonVegColor, const Color(0xFFB71C1C));
      expect(AppTheme.nonVegBg, const Color(0xFFFFEBEE));

      expect(AppTheme.mixedColor, const Color(0xFF37474F));
      expect(AppTheme.mixedBg, const Color(0xFFECEFF1));
    });

    test('Diet icons match exact README specifications', () {
      expect(AppTheme.dietIcon('Vegan'), Icons.eco);
      expect(AppTheme.dietIcon('Vegetarian'), Icons.spa);
      expect(AppTheme.dietIcon('Eggetarian'), Icons.egg_outlined);
      expect(AppTheme.dietIcon('Non-Veg'), Icons.set_meal);
      expect(AppTheme.dietIcon('Mixed'), Icons.restaurant);
    });

    test('Diet string normalization handles casing and variations', () {
      expect(AppTheme.normalizeDietName('vegan'), 'Vegan');
      expect(AppTheme.normalizeDietName('VEGAN'), 'Vegan');
      expect(AppTheme.normalizeDietName('  vegetarian  '), 'Vegetarian');
      expect(AppTheme.normalizeDietName('veg'), 'Vegetarian');
      expect(AppTheme.normalizeDietName('non-veg'), 'Non-Veg');
      expect(AppTheme.normalizeDietName('nonveg'), 'Non-Veg');
      expect(AppTheme.normalizeDietName('eggetarian'), 'Eggetarian');
      expect(AppTheme.normalizeDietName('egg'), 'Eggetarian');
      expect(AppTheme.normalizeDietName('mixed'), 'Mixed');
      expect(AppTheme.normalizeDietName('unknown'), 'unknown');
    });

    test('dietColor and dietBgColor resolve correctly for normalized variants', () {
      expect(AppTheme.dietColor('non-veg'), const Color(0xFFB71C1C));
      expect(AppTheme.dietBgColor('non-veg'), const Color(0xFFFFEBEE));

      expect(AppTheme.dietColor('vegan'), const Color(0xFF1B5E20));
      expect(AppTheme.dietBgColor('vegan'), const Color(0xFFE8F5E9));

      expect(AppTheme.dietColor('eggetarian'), const Color(0xFFF57F17));
      expect(AppTheme.dietBgColor('eggetarian'), const Color(0xFFFFF8E1));

      expect(AppTheme.dietColor('vegetarian'), const Color(0xFF388E3C));
      expect(AppTheme.dietBgColor('vegetarian'), const Color(0xFFF1F8E9));
    });

    test('dietColor and dietBgColor support dark mode', () {
      final darkColor = AppTheme.dietColor('Vegan', isDark: true);
      final darkBg = AppTheme.dietBgColor('Vegan', isDark: true);

      expect(darkColor, const Color(0xFF81C784));
      expect(darkBg, const Color(0xFF1B3B1E));
    });

    testWidgets('buildDietBadge renders icon and normalized text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppTheme.buildDietBadge('Non-Veg'),
          ),
        ),
      );

      expect(find.text('Non-Veg'), findsOneWidget);
      expect(find.byIcon(Icons.set_meal), findsOneWidget);
    });
  });
}
