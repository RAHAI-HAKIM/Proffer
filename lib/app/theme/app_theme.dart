import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

export 'app_colors.dart';

/// Font families declared in `pubspec.yaml`.
abstract final class AppFonts {
  /// The "Proffer" wordmark only.
  static const wordmark = 'Cormorant Garamond';

  /// Headings and big numbers.
  static const heading = 'Manrope';

  /// Everything else.
  static const body = 'DM Sans';
}

abstract final class AppRadius {
  static const double hero = 20;
  static const double card = 16;
  static const double button = 12;
  static const double field = 12;
  static const double chip = 8;
}

abstract final class AppSizes {
  static const double pagePadding = 16;
  static const double minTapTarget = 48;
}

ThemeData buildAppTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? AppColors.light : AppColors.dark;
  final textTheme = _textTheme(c);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.light.primary,
        brightness: brightness,
      ).copyWith(
        primary: c.primary,
        onPrimary: c.onPrimary,
        secondary: c.accent,
        onSecondary: c.onAccent,
        error: c.danger,
        onError: c.surface,
        surface: c.surface,
        onSurface: c.text,
        onSurfaceVariant: c.textMuted,
        surfaceTint: Colors.transparent,
        surfaceContainerLowest: c.surface,
        surfaceContainerLow: c.surface,
        surfaceContainer: c.surface,
        surfaceContainerHigh: c.surface,
        surfaceContainerHighest: c.surfaceSoft,
        outline: c.border,
        outlineVariant: c.border,
      );

  OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.surface,
    fontFamily: AppFonts.body,
    textTheme: textTheme,
    extensions: [c],
    iconTheme: IconThemeData(color: c.text, size: 20),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.input,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      hintStyle: textTheme.bodyMedium?.copyWith(color: c.textMuted),
      border: fieldBorder(c.border),
      enabledBorder: fieldBorder(c.border),
      focusedBorder: fieldBorder(c.primary, 1.5),
      errorBorder: fieldBorder(c.danger),
      focusedErrorBorder: fieldBorder(c.danger, 1.5),
      errorStyle: textTheme.bodySmall?.copyWith(color: c.danger),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.text,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: c.background),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
    ),
  );
}

/// Every style carries its own colour. On a hero card use
/// `.copyWith(color: context.colors.onHero)`.
TextTheme _textTheme(AppColors c) {
  TextStyle heading(double size, FontWeight weight) => TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: size,
    fontWeight: weight,
    color: c.text,
    letterSpacing: -0.3,
    height: 1.2,
  );

  TextStyle body(
    double size, [
    FontWeight weight = FontWeight.w400,
    Color? color,
  ]) => TextStyle(
    fontFamily: AppFonts.body,
    fontSize: size,
    fontWeight: weight,
    color: color ?? c.text,
    letterSpacing: 0,
    height: 1.35,
  );

  return TextTheme(
    // Hero amount.
    displaySmall: heading(34, FontWeight.w800),
    // Page title.
    headlineSmall: heading(24, FontWeight.w800),
    // Sheet title.
    titleLarge: heading(18, FontWeight.w800),
    // Section title.
    titleMedium: heading(16, FontWeight.w700),
    // Name on a card.
    titleSmall: body(14, FontWeight.w700),
    bodyLarge: body(14),
    bodyMedium: body(14),
    bodySmall: body(12, FontWeight.w400, c.textMuted),
    // Buttons.
    labelLarge: body(14, FontWeight.w700),
    labelMedium: body(12, FontWeight.w700),
    // Field labels; the widgets write them in upper case.
    labelSmall: body(
      11,
      FontWeight.w700,
      c.textMuted,
    ).copyWith(letterSpacing: 0.8),
  );
}
