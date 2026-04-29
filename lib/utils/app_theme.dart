import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  App-wide colour constants
// ─────────────────────────────────────────────
const Color kPrimaryDefault    = Color(0xFF0D5399);
const Color kSecondaryDefault  = Color(0xFFad9064);
const Color kBackgroundColor   = Color(0xFFF7F8FA);
const Color kTextDark          = Color(0xFF1A1A2E);
const Color kTextMuted         = Color(0xFF777777);
const Color kCardBackground    = Colors.white;
const Color kBorderColor       = Color(0xFFE5E5EA);

class AppColors {
  static const primary    = kPrimaryDefault;
  static const secondary  = kSecondaryDefault;
  static const background = kBackgroundColor;
  static const textDark   = kTextDark;
  static const textMuted  = kTextMuted;
  static const card       = kCardBackground;
  static const border     = kBorderColor;
}

// ─────────────────────────────────────────────
//  Dynamic branding (set per hotel/group)
// ─────────────────────────────────────────────
class BrandingColors {
  static Color? _primary;
  static Color? _secondary;

  static Color get primary   => _primary   ?? kPrimaryDefault;
  static Color get secondary => _secondary ?? kSecondaryDefault;

  static void load({String? primary, String? secondary}) {
    _primary   = _parse(primary,   kPrimaryDefault);
    _secondary = _parse(secondary, kSecondaryDefault);
  }

  static void reset() {
    _primary   = null;
    _secondary = null;
  }

  static Color _parse(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return fallback;
    }
  }
}

// ─────────────────────────────────────────────
//  Utility
// ─────────────────────────────────────────────
Color parseColor(dynamic hex, Color fallback) {
  if (hex == null) return fallback;
  try {
    return Color(int.parse(hex.toString().replaceFirst('#', '0xFF')));
  } catch (_) {
    return fallback;
  }
}
