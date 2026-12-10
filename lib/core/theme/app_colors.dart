import 'package:flutter/material.dart';

/// Design tokens – colour palette for BagiRasa (spec v3, "clean").
///
/// One accent (logo green) on an Apple-style neutral base. Amber is kept only
/// for urgency ("Segera Habis") and red only for errors / destructive actions.
///
/// Older token names (teal, indigo, brown, cream, cyan...) are kept so existing
/// screens still compile, but they now resolve to the accent family or to
/// neutrals. New code should prefer: primary*, background, surface, border,
/// textPrimary, textSecondary, slate, amber*, danger*.
abstract class AppColors {
  // ── Accent (logo green) ───────────────────────────────────────────────────
  static const Color primary     = Color(0xFF3FA535); // fills: buttons, active
  static const Color primaryDark = Color(0xFF2F8227); // chunky 3D bottom edge
  static const Color primaryDeep = Color(0xFF1F6B1B); // green text on white
  static const Color primarySoft = Color(0xFFEAF6E8); // tinted surfaces

  // ── Legacy "teal" → accent family ─────────────────────────────────────────
  static const Color teal     = primary;
  static const Color tealDark = primaryDark;
  static const Color tealDeep = primaryDeep;

  // ── Legacy "indigo" → ink (secondary actions are neutral, not a 2nd hue) ──
  static const Color indigo     = Color(0xFF1D1D1F);
  static const Color indigoDark = Color(0xFF000000);

  // ── Urgency ───────────────────────────────────────────────────────────────
  static const Color amber  = Color(0xFFFF9F0A);
  static const Color reward = Color(0xFFFFCC00);

  // ── Status ────────────────────────────────────────────────────────────────
  static const Color danger     = Color(0xFFE5484D);
  static const Color dangerDark = Color(0xFFB93338);

  // ── Neutral ───────────────────────────────────────────────────────────────
  static const Color slate = Color(0xFF8E8E93);

  // ── Backgrounds & surfaces ────────────────────────────────────────────────
  static const Color background = Color(0xFFF5F5F7);
  static const Color surface    = Color(0xFFFFFFFF);
  static const Color border     = Color(0xFFE5E5EA);

  // ── Typography ───────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1D1D1F);
  static const Color textSecondary = Color(0xFF6E6E73);

  // ── Utility ───────────────────────────────────────────────────────────────
  static const Color neutralButton  = Color(0xFFF2F2F7);
  static const Color warningSoft    = Color(0xFFFFF5E5);
  static const Color warningBorder  = Color(0xFFFFE0A3);
  static const Color warningText    = Color(0xFF7A4B00);
  static const Color overlay        = Color(0x661D1D1F);

  // ── Pickup-point screen & form ────────────────────────────────────────────
  static const Color indigoSoft        = Color(0xFFF2F2F7);
  static const Color indigoSoftShadow  = Color(0xFFE5E5EA);
  static const Color dangerSoft        = Color(0xFFFDECEC);
  static const Color dangerSoftShadow  = Color(0xFFF7C9CA);
  static const Color slateShadow       = Color(0xFF636366);
  static const Color primarySoftShadow = Color(0xFFCDE9C9);
  static const Color toggleInactive    = Color(0xFFE5E5EA);
  static const Color surfaceWarm       = Color(0xFFF2F2F7);
  static const Color brownDeep         = Color(0xFF1D1D1F);
  static const Color brownMid          = Color(0xFF6E6E73);
  static const Color error             = Color(0xFFD93036);
  static const Color primarySoftDeep   = Color(0xFFD6D6DB);
  static const Color verifiedBadge     = Color(0xFFEAF6E8);
  static const Color pinShadow         = Color(0x4D1D1D1F);

  // ── Delete bottom sheet ───────────────────────────────────────────────────
  static const Color brownDark   = Color(0xFF1D1D1F);
  static const Color sheetShadow = Color(0x241D1D1F);

  // ── Peta Utama ────────────────────────────────────────────────────────────
  static const Color tealSoft     = primarySoft;
  static const Color amberDark    = Color(0xFFB86E00);
  static const Color amberSoft    = Color(0xFFFFF5E5);
  static const Color handle       = Color(0xFFD1D1D6);
  static const Color gpsHaloOuter = Color(0x333FA535);

  // ── Countdown & Pengingat ─────────────────────────────────────────────────
  static const Color creamSoft       = Color(0xFFF5F5F7);
  static const Color bannerShadow    = Color(0xFFE5E5EA);
  static const Color pillNeutral     = Color(0xFFF2F2F7);
  static const Color warningTextDark = Color(0xFF3A3A3C);

  // ── Form Klaim ────────────────────────────────────────────────────────────
  static const Color amberBorder     = Color(0xFFFFE0A3);
  static const Color amberSoftBg     = Color(0x26FF9F0A);
  static const Color cyanBadge       = Color(0xFFDDF1DA);
  static const Color cyanBadgeText   = primaryDeep;
  static const Color rescueBadgeBg   = primarySoft;
  static const Color dragHandle      = Color(0xFFE5E5EA);
  static const Color amberDarkShadow = Color(0xFFB86E00);
  static const Color tealDarkText    = primaryDeep;

  // ── Izin Lokasi & GPS ─────────────────────────────────────────────────────
  static const Color backgroundWarm = background;
  static const Color cyanBright     = Color(0xFFDDF1DA);
  static const Color cyanDeepText   = primaryDeep;
  static const Color indigoDeepText = Color(0xFF1D1D1F);
}
