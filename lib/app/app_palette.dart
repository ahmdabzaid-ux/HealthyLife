import 'package:flutter/material.dart';

/// Every colour the app draws with, in one place.
///
/// [light] holds the values the app shipped with, so the light look stays as it
/// was. [dark] is the optional dark look. Widgets read the palette through
/// `context.palette`; the section colour constants that older screens still
/// use (AppColors, WorkoutColors, nutrition*) forward to [current], which the
/// root app keeps in step with the theme that is actually on screen.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.elevated,
    required this.fieldFill,
    required this.text,
    required this.muted,
    required this.border,
    required this.accent,
    required this.navActive,
    required this.primary,
    required this.primaryDark,
    required this.onPrimary,
    required this.tintBlue,
    required this.tintPurple,
    required this.orange,
    required this.purple,
    required this.waterBlue,
    required this.green,
    required this.red,
    required this.warning,
    required this.track,
    required this.chevron,
    required this.shadow,
    required this.hero,
  });

  /// Page background behind every section.
  final Color background;

  /// Cards and sheets that sit on [background].
  final Color surface;

  /// Raised surfaces: fields, chips and the bottom bar.
  final Color elevated;

  /// Fill for text fields.
  final Color fieldFill;

  final Color text;
  final Color muted;
  final Color border;

  /// Blue used for text and icons.
  final Color accent;

  /// The colour of the active tab in the bottom bar. On a dark background the
  /// pale accent reads as grey, so it gets its own stronger blue.
  final Color navActive;

  /// Blue used for filled buttons and highlights.
  final Color primary;
  final Color primaryDark;
  final Color onPrimary;

  /// Pale blue used behind icons and selected rows.
  final Color tintBlue;
  final Color tintPurple;

  final Color orange;
  final Color purple;
  final Color waterBlue;
  final Color green;
  final Color red;

  /// Amber for a warning, such as cardio at a hard intensity.
  final Color warning;

  /// The colours by meaning, so a screen reads what it means.
  Color get success => green;
  Color get error => red;

  /// Empty part of a progress bar.
  final Color track;

  /// Small chevrons and secondary icons.
  final Color chevron;

  final Color shadow;

  /// The translucent card the greeting and the AI card sit on.
  final Color hero;

  final bool isDark;

  static const AppPalette light = AppPalette(
    isDark: false,
    background: Color(0xFFF7F9FC),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFFFFFFF),
    fieldFill: Color(0xFFEDF3FF),
    text: Color(0xFF172033),
    muted: Color(0xFF5F6B82),
    border: Color(0xFFE4EBF7),
    accent: Color(0xFF245BFF),
    navActive: Color(0xFF245BFF),
    primary: Color(0xFF245BFF),
    primaryDark: Color(0xFF1748D8),
    onPrimary: Color(0xFFFFFFFF),
    tintBlue: Color(0xFFEAF1FF),
    tintPurple: Color(0xFFF1EDFF),
    orange: Color(0xFFFF9D45),
    purple: Color(0xFF7C5CFF),
    waterBlue: Color(0xFF3288FF),
    green: Color(0xFF28A86B),
    red: Color(0xFFD93636),
    warning: Color(0xFFB36B00),
    track: Color(0xFFE7ECF5),
    chevron: Color(0xFF52678D),
    shadow: Color(0x140E2B5C),
    hero: Color(0xD1FFFFFF),
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    background: Color(0xFF0B111C),
    surface: Color(0xFF1A2334),
    elevated: Color(0xFF202B40),
    fieldFill: Color(0xFF182031),
    text: Color(0xFFE8EDF7),
    muted: Color(0xFF93A0B8),
    border: Color(0xFF33415E),
    accent: Color(0xFF7A9BFF),
    navActive: Color(0xFF4C82FF),
    primary: Color(0xFF2F62FF),
    primaryDark: Color(0xFF2F62FF),
    onPrimary: Color(0xFFFFFFFF),
    tintBlue: Color(0x267A9BFF),
    tintPurple: Color(0x26A98BFF),
    orange: Color(0xFFFFA25C),
    purple: Color(0xFFA98BFF),
    waterBlue: Color(0xFF4FA8FF),
    green: Color(0xFF3DD68C),
    red: Color(0xFFFF6B6B),
    warning: Color(0xFFFFC46B),
    track: Color(0xFF1E2638),
    chevron: Color(0xFF93A0B8),
    shadow: Color(0x59000000),
    hero: Color(0xE61A2334),
  );

  /// The palette of the theme on screen.
  ///
  /// The root app sets this whenever it builds a frame, so plain colour
  /// constants (and the helpers that hold them) follow the chosen theme.
  /// It stays [light] until a theme says otherwise, which keeps widget tests
  /// and the first frame on the light values.
  static AppPalette current = light;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? light;

  /// A pale background for an icon or chip drawn in [color].
  Color tint(Color color) =>
      isDark ? color.withValues(alpha: 0.15) : color.withValues(alpha: 0.10);

  /// [tintBlue] laid over [surface], so a card that ends its gradient here
  /// stays opaque instead of letting a pale parent show through in dark.
  Color get tintBlueSolid => Color.alphaBlend(tintBlue, surface);

  Color get tintPurpleSolid => Color.alphaBlend(tintPurple, surface);

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? elevated,
    Color? fieldFill,
    Color? text,
    Color? muted,
    Color? border,
    Color? accent,
    Color? navActive,
    Color? primary,
    Color? primaryDark,
    Color? onPrimary,
    Color? tintBlue,
    Color? tintPurple,
    Color? orange,
    Color? purple,
    Color? waterBlue,
    Color? green,
    Color? red,
    Color? warning,
    Color? track,
    Color? chevron,
    Color? shadow,
    Color? hero,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      fieldFill: fieldFill ?? this.fieldFill,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      navActive: navActive ?? this.navActive,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      onPrimary: onPrimary ?? this.onPrimary,
      tintBlue: tintBlue ?? this.tintBlue,
      tintPurple: tintPurple ?? this.tintPurple,
      orange: orange ?? this.orange,
      purple: purple ?? this.purple,
      waterBlue: waterBlue ?? this.waterBlue,
      green: green ?? this.green,
      red: red ?? this.red,
      warning: warning ?? this.warning,
      track: track ?? this.track,
      chevron: chevron ?? this.chevron,
      shadow: shadow ?? this.shadow,
      hero: hero ?? this.hero,
    );
  }

  /// Themes switch instantly (the app turns the theme animation off), so the
  /// nearest palette is the right answer for any blend between the two.
  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppPaletteContext on BuildContext {
  /// The colours of the theme on screen.
  AppPalette get palette => AppPalette.of(this);
}

/// The palette of the theme on screen, for code that has no [BuildContext].
AppPalette get appPalette => AppPalette.current;

/// Asks the theme for the palette so this screen is rebuilt when the theme
/// changes.
///
/// The colour constants (AppColors, WorkoutColors, the section colours) read
/// [AppPalette.current] while a screen builds, and that is a plain value, not
/// an InheritedWidget. Calling this once at the top of a screen's build
/// registers the theme dependency, so switching light/dark repaints the screen
/// that is already open instead of waiting for the next navigation.
void watchAppPalette(BuildContext context) => AppPalette.of(context);
