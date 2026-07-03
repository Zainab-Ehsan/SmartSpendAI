import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color secondary = Color(0xFF2563EB);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  static const Color lightBackground = Color(0xFFF4F7FB);
  static const Color lightSurface = Color(0xFFF8FAFC);
  static const Color lightSurfaceStrong = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightMutedText = Color(0xFF475569);
  static const Color lightBorder = Color(0xFFCBD5E1);

  static const Color darkBackground = Color(0xFF07111F);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkMutedText = Color(0xFFCBD5E1);
  static const Color darkBorder = Color(0xFF334155);

  static LinearGradient get primaryGradient {
    return const LinearGradient(
      colors: [
        Color(0xFF0F766E),
        Color(0xFF14B8A6),
        Color(0xFF2563EB),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static LinearGradient get darkGradient {
    return const LinearGradient(
      colors: [
        Color(0xFF0F766E),
        Color(0xFF0F172A),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static List<BoxShadow> softShadow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.30)
            : const Color(0xFF0F172A).withOpacity(0.08),
        blurRadius: 26,
        offset: const Offset(0, 12),
      ),
    ];
  }

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: secondary,
      error: danger,
      surface: lightSurface,
      onSurface: lightText,
      surfaceContainerHighest: const Color(0xFFEAF2F1),
      onSurfaceVariant: lightMutedText,
      outline: lightBorder,
      outlineVariant: lightBorder,
    );

    final textTheme = base.textTheme.apply(
      bodyColor: lightText,
      displayColor: lightText,
      decorationColor: lightText,
    ).copyWith(
      displayLarge: const TextStyle(
        color: lightText,
        fontWeight: FontWeight.w900,
      ),
      displayMedium: const TextStyle(
        color: lightText,
        fontWeight: FontWeight.w900,
      ),
      displaySmall: const TextStyle(
        color: lightText,
        fontWeight: FontWeight.w900,
      ),
      headlineLarge: const TextStyle(
        color: lightText,
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
      ),
      headlineMedium: const TextStyle(
        color: lightText,
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
      headlineSmall: const TextStyle(
        color: lightText,
        fontSize: 22,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
      titleLarge: const TextStyle(
        color: lightText,
        fontSize: 20,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.2,
      ),
      titleMedium: const TextStyle(
        color: lightText,
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
      titleSmall: const TextStyle(
        color: lightText,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: const TextStyle(
        color: lightText,
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: const TextStyle(
        color: lightText,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: const TextStyle(
        color: lightMutedText,
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: const TextStyle(
        color: lightText,
        fontWeight: FontWeight.w800,
      ),
      labelMedium: const TextStyle(
        color: lightText,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: const TextStyle(
        color: lightMutedText,
        fontWeight: FontWeight.w700,
      ),
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: lightBackground,
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: lightBackground,
        foregroundColor: lightText,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: lightText,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(
          color: lightText,
        ),
        actionsIconTheme: IconThemeData(
          color: lightText,
        ),
      ),

      iconTheme: const IconThemeData(
        color: lightText,
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: lightSurface,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0xFF0F172A).withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(
            color: lightBorder,
            width: 0.8,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurfaceStrong,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF64748B),
          fontWeight: FontWeight.w700,
        ),
        labelStyle: const TextStyle(
          color: lightMutedText,
          fontWeight: FontWeight.w800,
        ),
        floatingLabelStyle: const TextStyle(
          color: primary,
          fontWeight: FontWeight.w900,
        ),
        prefixIconColor: lightMutedText,
        suffixIconColor: lightMutedText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: lightBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: lightBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: primary,
            width: 1.7,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: danger,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: danger,
            width: 1.7,
          ),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: const Color(0xFF94A3B8),
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.1,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(
            color: primary,
            width: 1.2,
          ),
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
          ),
        ),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 74,
        backgroundColor: lightSurfaceStrong,
        indicatorColor: primary.withOpacity(0.12),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: primary,
              );
            }

            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: lightMutedText,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(
                color: primary,
                size: 26,
              );
            }

            return const IconThemeData(
              color: lightMutedText,
              size: 24,
            );
          },
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        backgroundColor: lightText,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: lightBorder,
        thickness: 1,
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryLight,
      brightness: Brightness.dark,
      primary: primaryLight,
      secondary: secondary,
      error: danger,
      surface: darkSurface,
      onSurface: darkText,
      surfaceContainerHighest: const Color(0xFF1E293B),
      onSurfaceVariant: darkMutedText,
      outline: darkBorder,
      outlineVariant: darkBorder,
    );

    final textTheme = base.textTheme.apply(
      bodyColor: darkText,
      displayColor: darkText,
      decorationColor: darkText,
    ).copyWith(
      headlineLarge: const TextStyle(
        color: darkText,
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
      ),
      headlineMedium: const TextStyle(
        color: darkText,
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
      headlineSmall: const TextStyle(
        color: darkText,
        fontSize: 22,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
      titleLarge: const TextStyle(
        color: darkText,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
      titleMedium: const TextStyle(
        color: darkText,
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
      titleSmall: const TextStyle(
        color: darkText,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: const TextStyle(
        color: darkText,
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: const TextStyle(
        color: darkText,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: const TextStyle(
        color: darkMutedText,
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w500,
      ),
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkBackground,
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: darkBackground,
        foregroundColor: darkText,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: darkText,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(
          color: darkText,
        ),
        actionsIconTheme: IconThemeData(
          color: darkText,
        ),
      ),

      iconTheme: const IconThemeData(
        color: darkText,
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: darkSurface,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(
            color: darkBorder,
            width: 0.8,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontWeight: FontWeight.w600,
        ),
        labelStyle: const TextStyle(
          color: darkMutedText,
          fontWeight: FontWeight.w700,
        ),
        floatingLabelStyle: const TextStyle(
          color: primaryLight,
          fontWeight: FontWeight.w900,
        ),
        prefixIconColor: darkMutedText,
        suffixIconColor: darkMutedText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: darkBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: darkBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: primaryLight,
            width: 1.7,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: danger,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: danger,
            width: 1.7,
          ),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 74,
        backgroundColor: darkSurface,
        indicatorColor: primaryLight.withOpacity(0.14),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: primaryLight,
              );
            }

            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkMutedText,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(
                color: primaryLight,
                size: 26,
              );
            }

            return const IconThemeData(
              color: darkMutedText,
              size: 24,
            );
          },
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        backgroundColor: const Color(0xFFE2E8F0),
        contentTextStyle: const TextStyle(
          color: Color(0xFF0F172A),
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
      ),
    );
  }
}