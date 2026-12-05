import 'package:flutter/material.dart';
import 'package:rize/data/models/user_settings_model.dart';

class RizeColors {
  RizeColors._();

  // Matte Dark & Solar Gold Palette (inspired by clean reference design)
  static const Color bgPrimary = Color(0xFF111113);
  static const Color bgSecondary = Color(0xFF18181A);
  static const Color cardBg = Color(0xFF1C1C1E);
  static const Color cardElevated = Color(0xFF262629);
  static const Color borderSubtle = Color(0xFF27272B);

  static const Color accentPrimary = Color(0xFFFFD600);
  static const Color accentSecondary = Color(0xFFFACC15);
  static const Color highlight = Color(0xFFFFE45C);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF91919A);

  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFF87171);

  // Light palette counterparts
  static const Color lightBgPrimary = Color(0xFFF7F7F9);
  static const Color lightBgSecondary = Color(0xFFFFFFFF);
  static const Color lightCardBg = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE4E4EA);
  static const Color lightTextPrimary = Color(0xFF09090B);
  static const Color lightTextSecondary = Color(0xFF71717A);
}

class RizeTheme {
  RizeTheme._();

  static ThemeData dark({AccentColorOption accent = AccentColorOption.gold}) {
    final isMonochrome = accent == AccentColorOption.pearl ||
        accent == AccentColorOption.silver ||
        accent == AccentColorOption.ice;
    final colorScheme = ColorScheme.dark(
      primary: accent.primary,
      onPrimary: const Color(0xFF000000),
      secondary: accent.secondary,
      onSecondary: const Color(0xFF000000),
      surface: RizeColors.bgSecondary,
      onSurface: RizeColors.textPrimary,
      surfaceContainerHighest: RizeColors.cardBg,
      error: RizeColors.error,
      onError: Colors.black,
      outline: RizeColors.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: RizeColors.bgPrimary,
      canvasColor: RizeColors.bgPrimary,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothSlideFadePageTransitionsBuilder(),
          TargetPlatform.iOS: _SmoothSlideFadePageTransitionsBuilder(),
        },
      ),
      cardTheme: CardThemeData(
        color: RizeColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: RizeColors.borderSubtle, width: 0.8),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: RizeColors.bgPrimary,
        foregroundColor: RizeColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RizeColors.textPrimary,
          side: const BorderSide(color: RizeColors.borderSubtle),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: RizeColors.bgSecondary,
        selectedColor: accent.primary.withValues(alpha: isMonochrome ? 0.16 : 0.2),
        side: const BorderSide(color: RizeColors.borderSubtle),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: RizeColors.bgSecondary,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white, size: 24);
          }
          return const IconThemeData(color: Color(0xFF71717A), size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: Color(0xFF71717A),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: RizeColors.borderSubtle,
        thickness: 0.8,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RizeColors.bgSecondary,
        hintStyle: const TextStyle(color: RizeColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RizeColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RizeColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.primary, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFF9A9AA2);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? accent.primary
              : const Color(0xFF34343A);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent.primary,
        thumbColor: accent.primary,
        inactiveTrackColor: RizeColors.borderSubtle,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 54,
          fontWeight: FontWeight.w700,
          letterSpacing: -2.0,
        ),
        headlineMedium: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 15,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: RizeColors.textSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          color: RizeColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static ThemeData light({AccentColorOption accent = AccentColorOption.gold}) {
    final primaryDark = accent == AccentColorOption.pearl
        ? const Color(0xFF18181B)
        : accent == AccentColorOption.gold
            ? const Color(0xFFEAB308)
            : accent.secondary;
    final onPrimary = accent == AccentColorOption.gold ? Colors.black : Colors.white;
    final colorScheme = ColorScheme.light(
      primary: primaryDark,
      onPrimary: onPrimary,
      secondary: const Color(0xFF3F3F46),
      onSecondary: Colors.white,
      surface: RizeColors.lightBgSecondary,
      onSurface: RizeColors.lightTextPrimary,
      surfaceContainerHighest: RizeColors.lightCardBg,
      error: const Color(0xFFDC2626),
      onError: Colors.white,
      outline: RizeColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: RizeColors.lightBgPrimary,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothSlideFadePageTransitionsBuilder(),
          TargetPlatform.iOS: _SmoothSlideFadePageTransitionsBuilder(),
        },
      ),
      cardTheme: CardThemeData(
        color: RizeColors.lightCardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: RizeColors.lightBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: RizeColors.lightBgPrimary,
        foregroundColor: RizeColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: RizeColors.lightBgSecondary,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primaryDark
              : const Color(0xFFD4D4D8);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RizeColors.lightBgSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RizeColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RizeColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primaryDark, width: 1.5),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 54,
          fontWeight: FontWeight.w700,
          letterSpacing: -2.0,
        ),
        headlineMedium: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: RizeColors.lightTextPrimary,
          fontSize: 15,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: RizeColors.lightTextSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
    );
  }
}

class _SmoothSlideFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothSlideFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.06, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
