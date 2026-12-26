import 'package:flutter/material.dart';
import '../../models/security_model.dart';

/// Single source of truth for the Warm Mocha & Cream palette and semantic colors.
class AppColors {
  static const Color primaryWarm = Color(0xFF6D4C41); // Warm Mocha / Cocoa
  static const Color deepMocha = Color(0xFF4E342E);   // Deep Espresso
  static const Color darkEspresso = Color(0xFF3E2723);
  static const Color softBrown = Color(0xFF8D6E63);   // Soft Caramel
  static const Color accentCaramel = Color(0xFFA1887F);
  static const Color surfaceWarm = Color(0xFFFAF8F5); // Soft Warm Off-White
  static const Color warmCream = Color(0xFFF5EFEB);   // Soft Warm Cream
  static const Color cardWhite = Colors.white;
  static const Color borderWarm = Color(0xFFEAE2DC);
  static const Color outlineWarm = Color(0xFFD7CCC8);

  // Semantic 5-tier score & risk palette
  static const Color safeGreen = Color(0xFF2D6A4F);
  static const Color safeGreenBg = Color(0xFFEAF5EE);
  static const Color goodSage = Color(0xFF52796F);
  static const Color goodSageBg = Color(0xFFE0F2F1);
  static const Color fairHoney = Color(0xFFC88A2E);
  static const Color fairHoneyBg = Color(0xFFFFF8E1);
  static const Color warnAmber = Color(0xFFD97706);
  static const Color warnAmberBg = Color(0xFFFFF3E0);
  static const Color dangerRed = Color(0xFFC53030);
  static const Color dangerRedBg = Color(0xFFFDF2F2);
  static const Color criticalRed = Color(0xFF991B1B);

  static Color scoreColor(int score) {
    if (score >= 90) return safeGreen;
    if (score >= 75) return goodSage;
    if (score >= 60) return fairHoney;
    if (score >= 40) return warnAmber;
    return dangerRed;
  }

  static Color scoreBgColor(int score) {
    if (score >= 90) return const Color(0xFFE8F5E9);
    if (score >= 75) return goodSageBg;
    if (score >= 60) return fairHoneyBg;
    if (score >= 40) return warnAmberBg;
    return const Color(0xFFFFEBEE);
  }

  static Color riskColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.critical:
        return dangerRed;
      case RiskLevel.high:
        return warnAmber;
      case RiskLevel.medium:
        return fairHoney;
      case RiskLevel.low:
        return goodSage;
    }
  }

  static Color riskBgColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.critical:
        return dangerRedBg;
      case RiskLevel.high:
        return const Color(0xFFFFFBEB);
      case RiskLevel.medium:
        return const Color(0xFFFEF9EE);
      case RiskLevel.low:
        return const Color(0xFFF0FDF4);
    }
  }
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surfaceWarm,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryWarm,
        primary: AppColors.primaryWarm,
        secondary: AppColors.accentCaramel,
        surface: AppColors.cardWhite,
        brightness: Brightness.light,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceWarm,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        iconTheme: IconThemeData(color: AppColors.deepMocha),
        titleTextStyle: TextStyle(
          color: AppColors.deepMocha,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardWhite,
        indicatorColor: AppColors.warmCream,
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? AppColors.deepMocha : AppColors.softBrown,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.primaryWarm : AppColors.softBrown,
            size: 22,
          );
        }),
      ),
      cardTheme: CardTheme(
        color: AppColors.cardWhite,
        elevation: 0.8,
        shadowColor: const Color(0x146D4C41),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryWarm,
          foregroundColor: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryWarm,
          side: const BorderSide(color: AppColors.outlineWarm, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
