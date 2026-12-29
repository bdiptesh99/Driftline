import 'package:material_ui/material_ui.dart';

import '../domain/edge.dart';
import '../domain/thought.dart';

/// Calm, low-glare palette for a quiet mindspace.
abstract final class DriftColors {
  static const Color ink = Color(0xFF0A1115);
  static const Color surface = Color(0xFF111A20);
  static const Color surfaceRaised = Color(0xFF17242B);
  static const Color outline = Color(0xFF263740);
  static const Color textPrimary = Color(0xFFE8F0F1);
  static const Color textSecondary = Color(0xFFA4B5BB);
  static const Color textMuted = Color(0xFF73868D);
  static const Color accent = Color(0xFF8FC7B0);
  static const Color accentDeep = Color(0xFF3F6F64);
  static const Color anchor = Color(0xFF7FB5D6);
  static const Color decision = Color(0xFFE3C57B);
  static const Color tension = Color(0xFFE0A17A);
  static const Color spark = Color(0xFFA99AD6);
  static const Color warm = Color(0xFFD8B07C);
  static const Color danger = Color(0xFFC97D7D);
}

Color stateColor(ThoughtState state) {
  switch (state) {
    case ThoughtState.spark:
      return DriftColors.spark;
    case ThoughtState.tension:
      return DriftColors.tension;
    case ThoughtState.anchor:
      return DriftColors.anchor;
    case ThoughtState.decision:
      return DriftColors.decision;
  }
}

Color edgeColor(EdgeKind kind) {
  switch (kind) {
    case EdgeKind.echoes:
      return DriftColors.spark;
    case EdgeKind.pullsToward:
      return DriftColors.decision;
    case EdgeKind.rubsAgainst:
      return DriftColors.tension;
    case EdgeKind.steadies:
      return DriftColors.accent;
  }
}

Color temperatureColor(double value) {
  if (value <= 2.5) return DriftColors.tension;
  if (value >= 3.5) return DriftColors.accent;
  return DriftColors.textSecondary;
}

ThemeData buildDriftlineTheme() {
  const scheme = ColorScheme.dark(
    brightness: Brightness.dark,
    primary: DriftColors.accent,
    onPrimary: Color(0xFF07110E),
    secondary: DriftColors.anchor,
    onSecondary: Color(0xFF061017),
    tertiary: DriftColors.decision,
    onTertiary: Color(0xFF1B1505),
    error: DriftColors.danger,
    onError: Color(0xFF1B0808),
    surface: DriftColors.surface,
    onSurface: DriftColors.textPrimary,
    surfaceContainerHighest: DriftColors.surfaceRaised,
    outline: DriftColors.outline,
    outlineVariant: Color(0xFF1D2C34),
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: DriftColors.ink,
    canvasColor: DriftColors.ink,
    visualDensity: VisualDensity.standard,
  );

  final textTheme = base.textTheme
      .apply(
        bodyColor: DriftColors.textPrimary,
        displayColor: DriftColors.textPrimary,
      )
      .copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: DriftColors.textPrimary,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: DriftColors.textPrimary,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: DriftColors.textPrimary,
        ),
        titleSmall: base.textTheme.titleSmall?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: DriftColors.textPrimary,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
          fontSize: 15.5,
          height: 1.45,
          color: DriftColors.textPrimary,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.45,
          color: DriftColors.textPrimary,
        ),
        bodySmall: base.textTheme.bodySmall?.copyWith(
          fontSize: 12.5,
          height: 1.4,
          color: DriftColors.textSecondary,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        labelSmall: base.textTheme.labelSmall?.copyWith(
          fontSize: 11.5,
          letterSpacing: 0.3,
          color: DriftColors.textMuted,
        ),
      );

  final roundedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: DriftColors.outline),
  );

  return base.copyWith(
    textTheme: textTheme,
    dividerTheme: const DividerThemeData(
      color: Color(0xFF1D2C34),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: const Color(0xFF0C151A),
      hintStyle: const TextStyle(color: DriftColors.textMuted),
      labelStyle: const TextStyle(color: DriftColors.textSecondary),
      contentPadding: const EdgeInsets.all(16),
      border: roundedBorder,
      enabledBorder: roundedBorder,
      focusedBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: DriftColors.accent, width: 1.3),
      ),
      errorBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: DriftColors.danger),
      ),
      focusedErrorBorder: roundedBorder.copyWith(
        borderSide: const BorderSide(color: DriftColors.danger, width: 1.3),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DriftColors.accent,
        foregroundColor: const Color(0xFF07110E),
        disabledBackgroundColor: DriftColors.outline,
        disabledForegroundColor: DriftColors.textMuted,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DriftColors.textPrimary,
        side: const BorderSide(color: DriftColors.outline),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: DriftColors.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: DriftColors.surfaceRaised,
      selectedColor: DriftColors.accent.withValues(alpha: 0.18),
      disabledColor: DriftColors.surface,
      side: const BorderSide(color: DriftColors.outline),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        color: DriftColors.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: const TextStyle(
        color: DriftColors.accent,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      checkmarkColor: DriftColors.accent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? DriftColors.accent
            : DriftColors.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? DriftColors.accentDeep.withValues(alpha: 0.7)
            : DriftColors.surfaceRaised,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(DriftColors.outline),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: DriftColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: DriftColors.outline),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: DriftColors.surface,
      modalBackgroundColor: DriftColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: DriftColors.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: DriftColors.surfaceRaised,
      contentTextStyle: const TextStyle(color: DriftColors.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: DriftColors.outline),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: DriftColors.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DriftColors.outline),
      ),
      textStyle: const TextStyle(color: DriftColors.textPrimary, fontSize: 12),
    ),
  );
}
