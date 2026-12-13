import 'package:flutter/material.dart';

/// Semantic color helper — always read colors from here, never hardcode.
/// Every method derives its value from the active [ThemeData] so dark mode
/// works automatically across the whole app.
class AppColors {
  AppColors._();

  // ── Backgrounds ───────────────────────────────────────────────────
  /// Main page/scaffold background
  static Color bg(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;

  /// Card / surface background
  static Color card(BuildContext context) =>
      Theme.of(context).cardColor;

  /// Elevated card (slightly lighter than card in dark)
  static Color cardElevated(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF252525) : Colors.white;
  }

  /// Input field fill
  static Color inputFill(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF2A2A2A) : const Color(0xFFFAF7F5);
  }

  /// Warm tinted surface (used for inner sections)
  static Color surface(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF1E1E1E) : const Color(0xFFF5EFE6);
  }

  // ── Text ──────────────────────────────────────────────────────────
  /// Primary heading text
  static Color heading(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFFF0E6DF) : const Color(0xFF3E2723);
  }

  /// Body / subtitle text
  static Color body(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFFB0A09A) : const Color(0xFF8D6E63);
  }

  /// Primary text on cards
  static Color text(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  // ── Brand ─────────────────────────────────────────────────────────
  /// Primary brown accent
  static Color primary(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF8D6E63) : const Color(0xFF5D4037);
  }

  /// Deep brown for buttons
  static Color button(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF6D4C41) : const Color(0xFF4E342E);
  }

  // ── Borders / dividers ────────────────────────────────────────────
  static Color border(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF3A3A3A) : const Color(0xFFE0D5CF);
  }

  static Color divider(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF2E2E2E) : const Color(0xFFF0EAE6);
  }

  // ── Top bar ───────────────────────────────────────────────────────
  static Color topBar(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFF1A1A1A) : Colors.white;
  }

  static Color topBarText(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? const Color(0xFFE0D0C8) : const Color(0xFF5D4037);
  }

  // ── Convenience ───────────────────────────────────────────────────
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}
