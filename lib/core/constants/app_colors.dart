import 'package:flutter/material.dart';

/// Centralized Design System Palette & Tokens for ANHIRE.
/// Clean, modern, premium placement preparation theme tokens with green primary accents,
/// warm light surfaces, crisp typography, and category-specific hues.
class AppColors {
  // Brand Palette - New Green Primary & Accents
  static const primary = Color(0xFF087F5B);
  static const primaryHover = Color(0xFF066649);
  static const softGreen = Color(0xFFE2F3EB);
  static const bgLightRoot = Color(0xFFFAF9F5);
  static const bgLightCard = Color(0xFFFFFFFF);
  static const textLightPrimary = Color(0xFF10213A);
  static const textLightSecondary = Color(0xFF526581);
  static const textLightMuted = Color(0xFF8290A5);
  static const borderLight = Color(0xFFE9E8E1);

  // Category Colors
  static const coding = Color(0xFFF28C28);
  static const aptitude = Color(0xFF2997F3);
  static const interviews = Color(0xFF8B5CF6);
  static const resume = Color(0xFF10A37F);
  static const roadmap = Color(0xFFF47777);

  // Semantic
  static const secondary = Color(0xFF2997F3);
  static const accent = Color(0xFF10A37F);
  static const success = Color(0xFF10A37F);
  static const warning = Color(0xFFF28C28);
  static const error = Color(0xFFEF4444);
  static const info = Color(0xFF2997F3);

  // Dark Theme Tokens (Sleek slate / dark navy tuned to pair with green & category accents)
  static const bgDarkRoot = Color(0xFF0C131F);
  static const bgDarkSurface = Color(0xFF151F32);
  static const bgDarkSurfaceAlt = Color(0xFF1D2A42);
  static const textDarkPrimary = Color(0xFFF8FAFC);
  static const textDarkSecondary = Color(0xFF94A3B8);
  static const textDarkMuted = Color(0xFF64748B);
  static const borderDark = Color(0xFF25334D);

  // Backward-compatible static references
  static const bgRoot = bgDarkRoot;
  static const bgDark = Color(0xFF0E1624);
  static const bgSurface = bgDarkSurface;
  static const bgSurfaceAlt = bgDarkSurfaceAlt;
  static const bgCard = bgDarkSurface;
  static const bgInput = bgDarkSurfaceAlt;
  static const bgPurple = primary;
  static const bgLavender = softGreen;
  static const textPrimary = textDarkPrimary;
  static const textSecondary = textDarkSecondary;
  static const textMuted = textDarkMuted;
  static const textOnPurple = Colors.white;
  static const textOnLavender = textLightPrimary;
  static const textAccent = Color(0xFF2DD4BF);
  static const textDarkOnMedal = textLightPrimary;

  static const accentPurple = interviews;
  static const accentPurpleLight = Color(0xFFA78BFA);
  static const borderSubtle = borderDark;
  static const chipBorder = borderDark;
  static const darkBorder = borderDark;
  static const lightBorder = borderLight;
  static const darkSurfaceSecondary = bgDarkSurfaceAlt;
  static const lightSurfaceSecondary = Color(0xFFF4F3ED);

  // Chips
  static const chipInactiveBg = Color(0xFFF1F0EA);
  static const chipInactiveText = Color(0xFF526581);
  static const chipActiveBg = primary;
  static const chipActiveText = Colors.white;

  // Medal Tiers (Balanced for placement milestones)
  static const bronze = Color(0xFFCD7F32);
  static const silver = Color(0xFF94A3B8);
  static const gold = Color(0xFFF59E0B);
  static const platinum = Color(0xFF10A37F);
  static const diamond = Color(0xFF2997F3);

  // Additional Semantic & Code Colors
  static const orange = coding;
  static const green = primary;
  static const successGreen = resume;
  static const warningOrange = coding;
  static const errorRed = error;
  static const errorBorder = error;
  static const codeBg = Color(0xFF0C131F);
  static const codeBgDark = Color(0xFF090D17);
  static const codeHeader = Color(0xFF151F32);
  static const codeString = Color(0xFFCE9178);
  static const codeType = Color(0xFF4EC9B0);
  static const codeText = Color(0xFFD4D4D4);
  static const codePurpleBg = Color(0xFF1A263D);
  static const codePurpleBorder = Color(0xFF087F5B);

  // ===========================================================================
  // DYNAMIC THEME-AWARE HELPERS
  // ===========================================================================
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color rootBg(BuildContext context) =>
      isDark(context) ? bgDarkRoot : bgLightRoot;

  static Color sidebarBg(BuildContext context) =>
      isDark(context) ? bgDarkSurface : bgLightCard;

  static Color surface(BuildContext context) =>
      isDark(context) ? bgDarkSurface : bgLightCard;

  static Color surfaceAlt(BuildContext context) =>
      isDark(context) ? bgDarkSurfaceAlt : Color(0xFFF4F3ED);

  static Color card(BuildContext context) =>
      isDark(context) ? bgDarkSurface : bgLightCard;

  static Color border(BuildContext context) =>
      isDark(context) ? borderDark : borderLight;

  static Color primaryText(BuildContext context) =>
      isDark(context) ? textDarkPrimary : textLightPrimary;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? textDarkSecondary : textLightSecondary;

  static Color mutedText(BuildContext context) =>
      isDark(context) ? textDarkMuted : textLightMuted;

  static Color inputBg(BuildContext context) =>
      isDark(context) ? bgDarkSurfaceAlt : Colors.white;
}

/// Ergonomic BuildContext extensions for theme colors
extension AppThemeContextExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get appRootBg => AppColors.rootBg(this);
  Color get appSidebarBg => AppColors.sidebarBg(this);
  Color get appSurface => AppColors.surface(this);
  Color get appSurfaceAlt => AppColors.surfaceAlt(this);
  Color get appCard => AppColors.card(this);
  Color get appBorder => AppColors.border(this);
  Color get appTextPrimary => AppColors.primaryText(this);
  Color get appTextSecondary => AppColors.secondaryText(this);
  Color get appTextMuted => AppColors.mutedText(this);
  Color get appInputBg => AppColors.inputBg(this);
}
