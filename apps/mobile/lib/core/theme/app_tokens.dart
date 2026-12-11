import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 8pt spacing grid and layout constants.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double screenPadding = lg;
  static const double sectionGap = xl;
  static const double gridGap = sm;
  static const double bottomScrollPadding = 128.0;
  static const double minTouchTarget = 48.0;
}

/// Consistent border radii across the app.
class AppRadii {
  AppRadii._();

  static const double iconBox = 12.0;
  static const double tile = 16.0;
  static const double card = 20.0;
  static const double hero = 24.0;
  static const double nav = 28.0;
  static const double chip = 999.0;
}

/// Consistent elevation helper (soft shadow only; never pair with a 1px border).
class AppElevation {
  AppElevation._();

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
}

/// Typography system: Google Fonts Outfit for headings, Inter for body.
class AppTypography {
  AppTypography._();

  static TextStyle title(Color color) => GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.2,
      );

  static TextStyle heroHeadline(Color color) => GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.3,
        height: 1.15,
      );

  static TextStyle sectionLabel(Color color) => GoogleFonts.outfit(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: color,
      );

  static TextStyle cardTitle(Color color) => GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle tileLabel(Color color) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.2,
      );

  static TextStyle caption(Color color) => GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle body(Color color) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: color,
        height: 1.4,
      );

  static TextStyle bodySmall(Color color) => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: color,
        height: 1.35,
      );
}
