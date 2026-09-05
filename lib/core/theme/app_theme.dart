import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ----------------------------------------------------
  // CookPilot Palette (from docs/new_design)
  // ----------------------------------------------------

  /// Primary / Action: Flame – The blue of a gas ring at full heat
  static const Color flame = Color(0xFF2B6CB8);
  static const Color flameLight = Color(0xFF4C8CD9);
  static const Color flameDark = Color(0xFF1E5291);
  static const Color flameContainerLight = Color(0xFFE5EFFB);
  static const Color flameContainerDark = Color(0xFF163255);

  /// Secondary / Attention: Turmeric – Warm golden accent (Rethink, highlights)
  static const Color turmeric = Color(0xFFE8A33D);
  static const Color turmericLight = Color(0xFFF3BD6B);
  static const Color turmericDark = Color(0xFFC07F22);
  static const Color turmericContainerLight = Color(0xFFFDF4E7);
  static const Color turmericContainerDark = Color(0xFF4A3414);

  /// Positive / On-budget / Target met: Coriander
  static const Color coriander = Color(0xFF4C9A4A);
  static const Color corianderLight = Color(0xFF6EBA6C);
  static const Color corianderDark = Color(0xFF357434);
  static const Color corianderContainerLight = Color(0xFFEDF7ED);
  static const Color corianderContainerDark = Color(0xFF1B3B1B);

  /// Caution / Near ceiling / Alert: Chili
  static const Color chili = Color(0xFFD6483A);
  static const Color chiliLight = Color(0xFFE56E62);
  static const Color chiliDark = Color(0xFFA83125);
  static const Color chiliContainerLight = Color(0xFFFCEEED);
  static const Color chiliContainerDark = Color(0xFF4A1813);

  /// Base Surfaces: Rice (day) & Cast Iron (dark / cooking)
  static const Color rice = Color(0xFFFAF7F2); // Warm off-white
  static const Color riceCard = Colors.white;
  static const Color castIron = Color(0xFF1C1B1A); // Dark kitchen counter
  static const Color castIronCard = Color(0xFF262422); // Elevated dark card
  static const Color castIronSurfaceElevated = Color(0xFF312E2B);

  /// Text Colors
  static const Color textPrimaryLight = Color(0xFF211F1D); // Cast Iron
  static const Color textSecondaryLight = Color(0xFF6B6560); // Ash
  static const Color textPrimaryDark = Color(0xFFFAF7F2); // Rice
  static const Color textSecondaryDark = Color(0xFFA39E98); // Light Ash

  /// Borders
  static const Color borderLight = Color(0xFFE5E0D8);
  static const Color borderDark = Color(0xFF35322F);

  // Aliases for backwards-compatibility & Green Accent Brand
  static const Color primary = Color(0xFF2E7D32); // Fresh Coriander / Tadka Green
  static const Color primaryLight = Color(0xFF4CAF50);
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color primaryContainer = Color(0xFFE8F5E9);
  static const Color primaryContainerDark = Color(0xFF1B3B1E);

  static const Color accent = turmeric;
  static const Color accentLight = turmericLight;
  static const Color accentDark = turmericDark;
  static const Color accentContainer = turmericContainerLight;

  static const Color bgLight = rice;
  static const Color surfaceLight = riceCard;
  static const Color cardLight = riceCard;

  static const Color bgDark = castIron;
  static const Color surfaceDark = castIronCard;
  static const Color cardDark = castIronCard;

  // Nutritional Highlight Colors
  static const Color proteinColor = Color(0xFF2B6CB8); // Flame
  static const Color carbColor = Color(0xFFE8A33D); // Turmeric
  static const Color fatColor = Color(0xFFD6483A); // Chili
  static const Color fiberColor = Color(0xFF4C9A4A); // Coriander

  // ---------- Diet Type Colour System ----------
  static const Color veganColor = Color(0xFF1B5E20); // Deep Forest
  static const Color veganBg = Color(0xFFE8F5E9);
  static const Color vegetarianColor = Color(0xFF388E3C); // Fresh Green
  static const Color vegetarianBg = Color(0xFFF1F8E9);
  static const Color eggetarianColor = Color(0xFFF57F17); // Warm Amber
  static const Color eggetarianBg = Color(0xFFFFF8E1);
  static const Color nonVegColor = Color(0xFFB71C1C); // Crimson Red
  static const Color nonVegBg = Color(0xFFFFEBEE);
  static const Color mixedColor = Color(0xFF37474F); // Slate Grey
  static const Color mixedBg = Color(0xFFECEFF1);

  static String normalizeDietName(String diet) {
    final clean = diet.trim().toLowerCase();
    if (clean.contains('vegan')) return 'Vegan';
    if (clean.contains('egg')) return 'Eggetarian';
    if (clean.contains('non')) return 'Non-Veg';
    if (clean.contains('veg')) return 'Vegetarian';
    if (clean.contains('mix')) return 'Mixed';
    return diet.isEmpty ? 'Mixed' : diet;
  }

  static Color dietColor(String diet, {bool isDark = false}) {
    final norm = normalizeDietName(diet);
    if (isDark) {
      switch (norm) {
        case 'Vegan':
          return const Color(0xFF81C784); // Soft bright green
        case 'Vegetarian':
          return const Color(0xFFA5D6A7); // Pastel light green
        case 'Eggetarian':
          return const Color(0xFFFFD54F); // Warm bright amber
        case 'Non-Veg':
          return const Color(0xFFFF8A80); // Soft crimson
        case 'Mixed':
        default:
          return const Color(0xFFB0BEC5); // Soft blue-grey
      }
    }
    switch (norm) {
      case 'Vegan':
        return veganColor;
      case 'Vegetarian':
        return vegetarianColor;
      case 'Eggetarian':
        return eggetarianColor;
      case 'Non-Veg':
        return nonVegColor;
      default:
        return mixedColor;
    }
  }

  static Color dietBgColor(String diet, {bool isDark = false}) {
    final norm = normalizeDietName(diet);
    if (isDark) {
      switch (norm) {
        case 'Vegan':
          return const Color(0xFF1B3B1E);
        case 'Vegetarian':
          return const Color(0xFF1D331E);
        case 'Eggetarian':
          return const Color(0xFF382A10);
        case 'Non-Veg':
          return const Color(0xFF3E1A1A);
        case 'Mixed':
        default:
          return const Color(0xFF262C33);
      }
    }
    switch (norm) {
      case 'Vegan':
        return veganBg;
      case 'Vegetarian':
        return vegetarianBg;
      case 'Eggetarian':
        return eggetarianBg;
      case 'Non-Veg':
        return nonVegBg;
      default:
        return mixedBg;
    }
  }

  static IconData dietIcon(String diet) {
    final norm = normalizeDietName(diet);
    switch (norm) {
      case 'Vegan':
        return Icons.eco;
      case 'Vegetarian':
        return Icons.spa;
      case 'Eggetarian':
        return Icons.egg_outlined;
      case 'Non-Veg':
        return Icons.set_meal;
      case 'Mixed':
      default:
        return Icons.restaurant;
    }
  }

  /// Builds a standard, high-polish diet badge with icon and label
  static Widget buildDietBadge(
    String diet, {
    bool isDark = false,
    double fontSize = 11,
    double iconSize = 12,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    BorderRadius? borderRadius,
  }) {
    final fg = dietColor(diet, isDark: isDark);
    final bg = dietBgColor(diet, isDark: isDark);
    final icon = dietIcon(diet);
    final label = normalizeDietName(diet);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius ?? BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: bodyFont(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------
  // Typography Helpers
  // ----------------------------------------------------

  /// Fraunces for display headings and numbers that matter (budget, day counter, timer)
  static TextStyle displayFont({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
  }) {
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing ?? -0.02,
    );
  }

  /// IBM Plex Sans for body, labels, buttons, UI chrome
  static TextStyle bodyFont({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.ibmPlexSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height ?? 1.4,
      letterSpacing: letterSpacing,
    );
  }

  /// IBM Plex Mono for prices, nutrition values, tabular quantities
  static TextStyle monoFont({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // ----------------------------------------------------
  // Light Theme Definition
  // ----------------------------------------------------
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.ibmPlexSansTextTheme(ThemeData.light().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: rice,
      colorScheme: const ColorScheme.light(
        primary: primary,
        primaryContainer: primaryContainer,
        secondary: turmeric,
        secondaryContainer: turmericContainerLight,
        tertiary: flame,
        surface: riceCard,
        error: chili,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimaryLight,
        outline: borderLight,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: rice,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.ibmPlexSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimaryLight,
        ),
        iconTheme: const IconThemeData(color: textPrimaryLight),
      ),
      cardTheme: CardThemeData(
        color: riceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: riceCard,
        indicatorColor: primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary);
          }
          return const IconThemeData(color: textSecondaryLight);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return GoogleFonts.ibmPlexSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? primary : textSecondaryLight,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.ibmPlexSans(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.ibmPlexSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: riceCard,
        selectedColor: primaryContainer,
        checkmarkColor: primaryDark,
        labelStyle: GoogleFonts.ibmPlexSans(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimaryLight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderLight),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.fraunces(fontSize: 32, fontWeight: FontWeight.w800, color: textPrimaryLight, letterSpacing: -0.02),
        displayMedium: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w700, color: textPrimaryLight, letterSpacing: -0.02),
        titleLarge: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimaryLight),
        titleMedium: GoogleFonts.ibmPlexSans(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimaryLight),
        bodyLarge: GoogleFonts.ibmPlexSans(fontSize: 15, fontWeight: FontWeight.w400, color: textPrimaryLight),
        bodyMedium: GoogleFonts.ibmPlexSans(fontSize: 13, fontWeight: FontWeight.w400, color: textSecondaryLight),
        labelLarge: GoogleFonts.ibmPlexSans(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimaryLight),
      ),
    );
  }

  // ----------------------------------------------------
  // Dark Theme Definition (Cast Iron)
  // ----------------------------------------------------
  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.ibmPlexSansTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryLight,
      scaffoldBackgroundColor: castIron,
      colorScheme: const ColorScheme.dark(
        primary: primaryLight,
        primaryContainer: primaryContainerDark,
        secondary: turmericLight,
        secondaryContainer: turmericContainerDark,
        tertiary: flameLight,
        surface: castIronCard,
        error: chiliLight,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: textPrimaryDark,
        outline: borderDark,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: castIron,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.ibmPlexSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimaryDark,
        ),
        iconTheme: const IconThemeData(color: textPrimaryDark),
      ),
      cardTheme: CardThemeData(
        color: castIronCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderDark, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF171615),
        indicatorColor: primaryContainerDark,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primaryLight);
          }
          return const IconThemeData(color: textSecondaryDark);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return GoogleFonts.ibmPlexSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? primaryLight : textSecondaryDark,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.ibmPlexSans(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLight,
          side: const BorderSide(color: primaryLight, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.ibmPlexSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: castIronCard,
        selectedColor: primaryContainerDark,
        checkmarkColor: primaryLight,
        labelStyle: GoogleFonts.ibmPlexSans(fontSize: 13, fontWeight: FontWeight.w600, color: textPrimaryDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.fraunces(fontSize: 32, fontWeight: FontWeight.w800, color: textPrimaryDark, letterSpacing: -0.02),
        displayMedium: GoogleFonts.fraunces(fontSize: 26, fontWeight: FontWeight.w700, color: textPrimaryDark, letterSpacing: -0.02),
        titleLarge: GoogleFonts.fraunces(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimaryDark),
        titleMedium: GoogleFonts.ibmPlexSans(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimaryDark),
        bodyLarge: GoogleFonts.ibmPlexSans(fontSize: 15, fontWeight: FontWeight.w400, color: textPrimaryDark),
        bodyMedium: GoogleFonts.ibmPlexSans(fontSize: 13, fontWeight: FontWeight.w400, color: textSecondaryDark),
        labelLarge: GoogleFonts.ibmPlexSans(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimaryDark),
      ),
    );
  }

  /// Dark theme specifically for cooking mode (high contrast)
  static ThemeData get darkCookingTheme => darkTheme;
}
