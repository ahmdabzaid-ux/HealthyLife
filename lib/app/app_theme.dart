import 'package:flutter/material.dart';

import 'app_palette.dart';

/// The colours every screen asks for by name.
///
/// They forward to the palette, so a screen written against AppColors follows
/// the theme like the ones written against AppPalette.
class AppColors {
  AppColors._();

  static Color get primary => appPalette.primary;
  static Color get primaryDark => appPalette.primaryDark;
  static Color get fieldFill => appPalette.fieldFill;
  static Color get pageBackground => appPalette.background;
  static Color get text => appPalette.text;
  static Color get mutedText => appPalette.muted;
  static Color get border => appPalette.border;
  static Color get error => appPalette.error;
  static Color get success => appPalette.success;
  static Color get warning => appPalette.warning;
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => of(AppPalette.light);

  static ThemeData get dark => of(AppPalette.dark);

  /// The one theme builder.
  ///
  /// Both themes come from the same palette fields, so a screen only has to be
  /// written once to look right in either. The shell keeps the plain white
  /// background and field fill it shipped with in light, because the screens
  /// that have not moved to the palette yet draw their own white pages.
  static ThemeData of(AppPalette palette) {
    final bool isDark = palette.isDark;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: isDark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          surface: palette.surface,
          onSurface: palette.text,
          error: palette.red,
          outline: palette.border,
        );

    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: width == 0
              ? BorderSide.none
              : BorderSide(color: color, width: width),
        );

    final ThemeData theme = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? palette.background : appPalette.surface,
      canvasColor: isDark ? palette.background : appPalette.surface,
      cardColor: palette.surface,
      dividerColor: palette.border,
      fontFamily: 'Cairo',
      extensions: <ThemeExtension<dynamic>>[palette],
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: palette.text,
          fontSize: 25,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: palette.text,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(color: palette.text, fontSize: 14),
      ),
      iconTheme: IconThemeData(color: palette.text),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: palette.text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        iconTheme: IconThemeData(color: palette.accent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? palette.fieldFill : AppColors.fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        hintStyle: TextStyle(
          color: isDark ? palette.muted : const Color(0xFF8B9AC0),
          fontSize: 14,
        ),
        border: outline(palette.border, 0),
        enabledBorder: outline(palette.border, 0),
        focusedBorder: outline(palette.primary, 1.4),
        errorBorder: outline(palette.red),
        focusedErrorBorder: outline(palette.red, 1.4),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      // Every button keeps a 48x48 touch target even when its text is short.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.accent,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: palette.text,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(color: palette.muted, fontSize: 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? palette.elevated : null,
        contentTextStyle: isDark ? TextStyle(color: palette.text) : null,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.track,
      ),
    );
    // Cairo needs a taller line than Roboto so Arabic letters with their marks
    // never touch the line above or below.
    return theme.copyWith(textTheme: _arabicLineHeights(theme.textTheme));
  }

  /// Line heights tuned for Arabic: 1.5 for running text, a little tighter for
  /// the very large headings.
  static TextTheme _arabicLineHeights(TextTheme text) {
    TextStyle? at(TextStyle? style, double height) =>
        style?.copyWith(height: height);
    return TextTheme(
      displayLarge: at(text.displayLarge, 1.25),
      displayMedium: at(text.displayMedium, 1.25),
      displaySmall: at(text.displaySmall, 1.3),
      headlineLarge: at(text.headlineLarge, 1.3),
      headlineMedium: at(text.headlineMedium, 1.35),
      headlineSmall: at(text.headlineSmall, 1.35),
      titleLarge: at(text.titleLarge, 1.4),
      titleMedium: at(text.titleMedium, 1.45),
      titleSmall: at(text.titleSmall, 1.5),
      bodyLarge: at(text.bodyLarge, 1.5),
      bodyMedium: at(text.bodyMedium, 1.5),
      bodySmall: at(text.bodySmall, 1.5),
      labelLarge: at(text.labelLarge, 1.35),
      labelMedium: at(text.labelMedium, 1.35),
      labelSmall: at(text.labelSmall, 1.35),
    );
  }
}
