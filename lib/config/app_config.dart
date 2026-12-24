import 'package:flutter/material.dart';

class BackgroundImage {
  final String id;
  final String path;
  
  const BackgroundImage({required this.id, required this.path}); // 👈 THÊM const
}

class AppColors {
  // Primary Colors
  static const Color primary = Color(0xFF2196F3);
  static const Color primaryDark = Color(0xFF1976D2);
  
  // Background Colors
  static const Color lightBackground = Color(0xFFFAFAFA);
  static const Color darkBackground = Color(0xFF121212);
  
  // Event Colors
  static const List<Color> eventColors = [
    Color(0xFF2196F3), // Blue
    Color(0xFF4CAF50), // Green
    Color(0xFFFF9800), // Orange
    Color(0xFFF44336), // Red
    Color(0xFF9C27B0), // Purple
    Color(0xFF00BCD4), // Cyan
    Color(0xFFFFEB3B), // Yellow
    Color(0xFF795548), // Brown
    Color(0xFFE91E63), // Pink
    Color(0xFF607D8B), // Blue Grey
  ];


  // Background Images 👈 THÊM
  static const List<BackgroundImage> backgroundImages = [
    BackgroundImage(id: 'bg_1', path: 'assets/backgrounds/bg_1.jpg'),
    BackgroundImage(id: 'bg_2', path: 'assets/backgrounds/bg_2.jpg'),
    BackgroundImage(id: 'bg_3', path: 'assets/backgrounds/bg_3.jpg'),
    BackgroundImage(id: 'bg_4', path: 'assets/backgrounds/bg_4.jpg'),
    BackgroundImage(id: 'bg_5', path: 'assets/backgrounds/bg_5.jpg'),
  ];


  // Theme Colors
  static const Color nightStarsBackground = Color(0xFF0D1B2A);
  static const Color nightStarsPrimary = Color(0xFF1F6FEB);

  static String getBackgroundPath(String id) {
  try {
    return backgroundImages
        .firstWhere((bg) => bg.id == id)
        .path;
  } catch (e) {
    return backgroundImages.first.path; // fallback
  }
}
static Color getUniformBg(BuildContext context) {
    final theme = Theme.of(context);
    return Color.alphaBlend(
      theme.colorScheme.surfaceContainer.withValues(alpha: 0.3),
      theme.colorScheme.surface,
    );
  }

   // THÊM DÒNG NÀY: Một cái "Widget mẫu" chứa sẵn Gradient
  static Widget get appBarGradient => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color.fromARGB(255, 99, 206, 230), Color.fromARGB(255, 42, 39, 210)], // Màu xanh và tím
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
      ),
    ),
  );
}

class AppTheme {
  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.lightBackground,
      appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent, // Bắt buộc phải trong suốt
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      foregroundColor: Colors.white, // Màu chữ/icon trắng
    ),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: AppColors.darkBackground,
  
    );
  }

  static ThemeData nightStarsTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.nightStarsPrimary,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: AppColors.nightStarsBackground,
    );
  }
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppRadii {
  static const double sm = 4.0;
  static const double md = 8.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
}
