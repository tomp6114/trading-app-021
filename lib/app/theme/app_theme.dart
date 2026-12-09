import 'package:flutter/material.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Semantic color extension providing dark-terminal market colors through [ThemeData].
@immutable
class AppTerminalColors extends ThemeExtension<AppTerminalColors> {
  const AppTerminalColors({
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.onSurface,
    required this.surfaceElevated,
    required this.onSurfaceElevated,
    required this.divider,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.gain,
    required this.onGain,
    required this.gainContainer,
    required this.onGainContainer,
    required this.loss,
    required this.onLoss,
    required this.lossContainer,
    required this.onLossContainer,
  });

  static const AppTerminalColors dark = AppTerminalColors(
    background: AppColors.background,
    onBackground: AppColors.onBackground,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    surfaceElevated: AppColors.surfaceElevated,
    onSurfaceElevated: AppColors.onSurfaceElevated,
    divider: AppColors.divider,
    textSecondary: AppColors.textSecondary,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    gain: AppColors.gain,
    onGain: AppColors.onGain,
    gainContainer: AppColors.gainContainer,
    onGainContainer: AppColors.onGainContainer,
    loss: AppColors.loss,
    onLoss: AppColors.onLoss,
    lossContainer: AppColors.lossContainer,
    onLossContainer: AppColors.onLossContainer,
  );

  final Color background;
  final Color onBackground;
  final Color surface;
  final Color onSurface;
  final Color surfaceElevated;
  final Color onSurfaceElevated;
  final Color divider;
  final Color textSecondary;
  final Color primary;
  final Color onPrimary;
  final Color gain;
  final Color onGain;
  final Color gainContainer;
  final Color onGainContainer;
  final Color loss;
  final Color onLoss;
  final Color lossContainer;
  final Color onLossContainer;

  @override
  AppTerminalColors copyWith({
    Color? background,
    Color? onBackground,
    Color? surface,
    Color? onSurface,
    Color? surfaceElevated,
    Color? onSurfaceElevated,
    Color? divider,
    Color? textSecondary,
    Color? primary,
    Color? onPrimary,
    Color? gain,
    Color? onGain,
    Color? gainContainer,
    Color? onGainContainer,
    Color? loss,
    Color? onLoss,
    Color? lossContainer,
    Color? onLossContainer,
  }) {
    return AppTerminalColors(
      background: background ?? this.background,
      onBackground: onBackground ?? this.onBackground,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      onSurfaceElevated: onSurfaceElevated ?? this.onSurfaceElevated,
      divider: divider ?? this.divider,
      textSecondary: textSecondary ?? this.textSecondary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      gain: gain ?? this.gain,
      onGain: onGain ?? this.onGain,
      gainContainer: gainContainer ?? this.gainContainer,
      onGainContainer: onGainContainer ?? this.onGainContainer,
      loss: loss ?? this.loss,
      onLoss: onLoss ?? this.onLoss,
      lossContainer: lossContainer ?? this.lossContainer,
      onLossContainer: onLossContainer ?? this.onLossContainer,
    );
  }

  @override
  AppTerminalColors lerp(covariant ThemeExtension<AppTerminalColors>? other, double t) {
    if (other is! AppTerminalColors) {
      return this;
    }
    return AppTerminalColors(
      background: Color.lerp(background, other.background, t)!,
      onBackground: Color.lerp(onBackground, other.onBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      onSurfaceElevated: Color.lerp(onSurfaceElevated, other.onSurfaceElevated, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      gain: Color.lerp(gain, other.gain, t)!,
      onGain: Color.lerp(onGain, other.onGain, t)!,
      gainContainer: Color.lerp(gainContainer, other.gainContainer, t)!,
      onGainContainer: Color.lerp(onGainContainer, other.onGainContainer, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      onLoss: Color.lerp(onLoss, other.onLoss, t)!,
      lossContainer: Color.lerp(lossContainer, other.lossContainer, t)!,
      onLossContainer: Color.lerp(onLossContainer, other.onLossContainer, t)!,
    );
  }
}

/// Application dark theme built strictly from DESIGN.md tokens with zero elevation shadows.
abstract final class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.gain,
      onSecondary: AppColors.onGain,
      error: AppColors.loss,
      onError: AppColors.onLoss,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      surfaceContainerHighest: AppColors.surfaceElevated,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.divider,
      outlineVariant: AppColors.divider,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.divider,
      textTheme: const TextTheme(
        headlineLarge: AppTypography.headlineLg,
        headlineMedium: AppTypography.headlineMd,
        titleMedium: AppTypography.titleMd,
        bodyMedium: AppTypography.bodyMd,
        bodyLarge: AppTypography.bodyMdStrong,
        labelLarge: AppTypography.labelMd,
        labelSmall: AppTypography.labelSm,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: AppTypography.headlineMd,
        shape: Border(
          bottom: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
          side: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      extensions: const [AppTerminalColors.dark],
    );
  }
}

/// Convenience getters for theme tokens inside widgets.
extension AppThemeContext on BuildContext {
  AppTerminalColors get terminalColors =>
      Theme.of(this).extension<AppTerminalColors>() ?? AppTerminalColors.dark;

  TextTheme get appTextTheme => Theme.of(this).textTheme;
}
