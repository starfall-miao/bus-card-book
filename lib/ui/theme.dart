import 'package:flutter/material.dart';

/// 9.5 主题色
const Color kPrimary = Color(0xFF6366F1);
const Color kStockColor = Color(0xFF10B981);
const Color kAdColor = Color(0xFFF59E0B);
const Color kRetakeColor = Color(0xFFEF4444);
const Color kGrayTag = Color(0xFF94A3B8);

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: kPrimary, brightness: brightness);
  final scheme = base.copyWith(
    primary: isDark ? const Color(0xFF818CF8) : kPrimary,
    surface: isDark ? const Color(0xFF111827) : Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        isDark ? const Color(0xFF0B1220) : const Color(0xFFF8FAFC),
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? const Color(0xFF0B1220) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: isDark ? const Color(0xFF111827) : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF1F2937) : const Color(0xFFF1F5F9),
      hintStyle: TextStyle(
        color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
        fontSize: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      isDense: true,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: DividerThemeData(
      color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0),
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? const Color(0xFF111827) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBackgroundColor: isDark ? const Color(0xFF111827) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}

Color statusColorOf(String status, ColorScheme scheme) {
  switch (status) {
    case '已拍原色':
      return kStockColor;
    case '已拍广告':
      return kAdColor;
    case '待重拍':
      return kRetakeColor;
    default:
      return scheme.brightness == Brightness.dark
          ? const Color(0xFF64748B)
          : kGrayTag;
  }
}

/// 状态对应的浅底色（卡片背景）
Color statusTintOf(String status, ColorScheme scheme) {
  if (status == '未拍') {
    return scheme.brightness == Brightness.dark
        ? const Color(0xFF111827)
        : Colors.white;
  }
  return statusColorOf(status, scheme).withValues(alpha: 0.09);
}

/// 状态对应边框色
Color statusBorderOf(String status, ColorScheme scheme) {
  if (status == '未拍') {
    return scheme.brightness == Brightness.dark
        ? const Color(0xFF1F2937)
        : const Color(0xFFE2E8F0);
  }
  return statusColorOf(status, scheme).withValues(alpha: 0.45);
}

void showAppSnack(
  BuildContext context,
  String message, {
  bool error = false,
  bool success = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error
          ? kRetakeColor
          : success
              ? kStockColor
              : null,
    ));
}
