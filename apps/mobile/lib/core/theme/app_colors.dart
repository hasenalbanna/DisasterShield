import 'package:flutter/material.dart';

@immutable
class DisasterShieldColors extends ThemeExtension<DisasterShieldColors> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  final Color danger;
  final Color dangerTint;
  final Color warning;
  final Color warningTint;
  final Color success;
  final Color successTint;
  final Color info;
  final Color infoTint;
  final Color navy;

  // Feature tint pairs
  final Color radarColor;
  final Color radarTint;
  final Color reportColor;
  final Color reportTint;
  final Color sosColor;
  final Color sosTint;
  final Color trackerColor;
  final Color trackerTint;
  final Color safetyColor;
  final Color safetyTint;
  final Color weatherColor;
  final Color weatherTint;
  final Color routesColor;
  final Color routesTint;
  final Color falconColor;
  final Color falconTint;

  const DisasterShieldColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.danger,
    required this.dangerTint,
    required this.warning,
    required this.warningTint,
    required this.success,
    required this.successTint,
    required this.info,
    required this.infoTint,
    required this.navy,
    required this.radarColor,
    required this.radarTint,
    required this.reportColor,
    required this.reportTint,
    required this.sosColor,
    required this.sosTint,
    required this.trackerColor,
    required this.trackerTint,
    required this.safetyColor,
    required this.safetyTint,
    required this.weatherColor,
    required this.weatherTint,
    required this.routesColor,
    required this.routesTint,
    required this.falconColor,
    required this.falconTint,
  });

  static const light = DisasterShieldColors(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F5F9),
    border: Color(0x140F172A), // ~8% slate 1px border
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
    danger: Color(0xFFDC2626),
    dangerTint: Color(0x1ADC2626),
    warning: Color(0xFFD97706),
    warningTint: Color(0x1AD97706),
    success: Color(0xFF059669),
    successTint: Color(0x1A059669),
    info: Color(0xFF2563EB),
    infoTint: Color(0x1A2563EB),
    navy: Color(0xFF0F172A),
    radarColor: Color(0xFF2563EB),
    radarTint: Color(0x1A2563EB),
    reportColor: Color(0xFF7C3AED),
    reportTint: Color(0x1A7C3AED),
    sosColor: Color(0xFFDC2626),
    sosTint: Color(0x1ADC2626),
    trackerColor: Color(0xFFEA580C),
    trackerTint: Color(0x1AEA580C),
    safetyColor: Color(0xFF059669),
    safetyTint: Color(0x1A059669),
    weatherColor: Color(0xFF0284C7),
    weatherTint: Color(0x1A0284C7),
    routesColor: Color(0xFF0D9488),
    routesTint: Color(0x1A0D9488),
    falconColor: Color(0xFFDB2777),
    falconTint: Color(0x1ADB2777),
  );

  static const dark = DisasterShieldColors(
    background: Color(0xFF090B10),
    surface: Color(0xFF12151E),
    surfaceAlt: Color(0xFF1B202C),
    border: Color(0x1FFFFFFF), // ~12% white 1px border
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    danger: Color(0xFFEF4444),
    dangerTint: Color(0x26EF4444),
    warning: Color(0xFFF59E0B),
    warningTint: Color(0x26F59E0B),
    success: Color(0xFF10B981),
    successTint: Color(0x2610B981),
    info: Color(0xFF3B82F6),
    infoTint: Color(0x263B82F6),
    navy: Color(0xFF0F172A),
    radarColor: Color(0xFF60A5FA),
    radarTint: Color(0x263B82F6),
    reportColor: Color(0xFFA78BFA),
    reportTint: Color(0x267C3AED),
    sosColor: Color(0xFFF87171),
    sosTint: Color(0x26EF4444),
    trackerColor: Color(0xFFFB923C),
    trackerTint: Color(0x26EA580C),
    safetyColor: Color(0xFF34D399),
    safetyTint: Color(0x2610B981),
    weatherColor: Color(0xFF38BDF8),
    weatherTint: Color(0x260284C7),
    routesColor: Color(0xFF2DD4BF),
    routesTint: Color(0x260D9488),
    falconColor: Color(0xFFF472B6),
    falconTint: Color(0x26DB2777),
  );

  @override
  DisasterShieldColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? danger,
    Color? dangerTint,
    Color? warning,
    Color? warningTint,
    Color? success,
    Color? successTint,
    Color? info,
    Color? infoTint,
    Color? navy,
    Color? radarColor,
    Color? radarTint,
    Color? reportColor,
    Color? reportTint,
    Color? sosColor,
    Color? sosTint,
    Color? trackerColor,
    Color? trackerTint,
    Color? safetyColor,
    Color? safetyTint,
    Color? weatherColor,
    Color? weatherTint,
    Color? routesColor,
    Color? routesTint,
    Color? falconColor,
    Color? falconTint,
  }) {
    return DisasterShieldColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      danger: danger ?? this.danger,
      dangerTint: dangerTint ?? this.dangerTint,
      warning: warning ?? this.warning,
      warningTint: warningTint ?? this.warningTint,
      success: success ?? this.success,
      successTint: successTint ?? this.successTint,
      info: info ?? this.info,
      infoTint: infoTint ?? this.infoTint,
      navy: navy ?? this.navy,
      radarColor: radarColor ?? this.radarColor,
      radarTint: radarTint ?? this.radarTint,
      reportColor: reportColor ?? this.reportColor,
      reportTint: reportTint ?? this.reportTint,
      sosColor: sosColor ?? this.sosColor,
      sosTint: sosTint ?? this.sosTint,
      trackerColor: trackerColor ?? this.trackerColor,
      trackerTint: trackerTint ?? this.trackerTint,
      safetyColor: safetyColor ?? this.safetyColor,
      safetyTint: safetyTint ?? this.safetyTint,
      weatherColor: weatherColor ?? this.weatherColor,
      weatherTint: weatherTint ?? this.weatherTint,
      routesColor: routesColor ?? this.routesColor,
      routesTint: routesTint ?? this.routesTint,
      falconColor: falconColor ?? this.falconColor,
      falconTint: falconTint ?? this.falconTint,
    );
  }

  @override
  DisasterShieldColors lerp(ThemeExtension<DisasterShieldColors>? other, double t) {
    if (other is! DisasterShieldColors) return this;
    return DisasterShieldColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerTint: Color.lerp(dangerTint, other.dangerTint, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      success: Color.lerp(success, other.success, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoTint: Color.lerp(infoTint, other.infoTint, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      radarColor: Color.lerp(radarColor, other.radarColor, t)!,
      radarTint: Color.lerp(radarTint, other.radarTint, t)!,
      reportColor: Color.lerp(reportColor, other.reportColor, t)!,
      reportTint: Color.lerp(reportTint, other.reportTint, t)!,
      sosColor: Color.lerp(sosColor, other.sosColor, t)!,
      sosTint: Color.lerp(sosTint, other.sosTint, t)!,
      trackerColor: Color.lerp(trackerColor, other.trackerColor, t)!,
      trackerTint: Color.lerp(trackerTint, other.trackerTint, t)!,
      safetyColor: Color.lerp(safetyColor, other.safetyColor, t)!,
      safetyTint: Color.lerp(safetyTint, other.safetyTint, t)!,
      weatherColor: Color.lerp(weatherColor, other.weatherColor, t)!,
      weatherTint: Color.lerp(weatherTint, other.weatherTint, t)!,
      routesColor: Color.lerp(routesColor, other.routesColor, t)!,
      routesTint: Color.lerp(routesTint, other.routesTint, t)!,
      falconColor: Color.lerp(falconColor, other.falconColor, t)!,
      falconTint: Color.lerp(falconTint, other.falconTint, t)!,
    );
  }
}

extension DisasterShieldThemeContext on BuildContext {
  DisasterShieldColors get dsColors =>
      Theme.of(this).extension<DisasterShieldColors>() ?? DisasterShieldColors.light;
}
