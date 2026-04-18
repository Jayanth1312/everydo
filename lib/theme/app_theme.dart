import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // WeekStack-inspired premium color palette
  static const Color accent = Color(0xFFFF5A00); // Orange-red from the image
  static const Color background = Color(0xFFE5E5E4); // Neutral light gray
  static const Color surface1 = Color(0xFFD4D4D3); // Slightly darker
  static const Color surface2 = Color(0xFFC4C4C3); // Darker again
  static const Color textBody = Color(
    0xFF333333,
  ); // Dark gray/near black for text
  static const Color textMuted = Color(0xFF999999); // Muted for placeholders
  static const Color textDone = Color(0xFFAAAAAA); // Strikethrough color

  /// 6 color palettes, each with 7 shades (lightest → darkest for Mon→Sun).
  static const List<List<Color>> palettes = [
    // 0: Muted
    [
      Color(0xFFE5E5E4),
      Color(0xFFD4D4D3),
      Color(0xFFC4C4C3),
      Color(0xFFB4B4B3),
      Color(0xFFA5A5A4),
      Color(0xFF969695),
      Color(0xFF888887),
    ],
    // 1: Azure
    [
      Color(0xFFE3F2FD),
      Color(0xFFBBDEFB),
      Color(0xFF90CAF9),
      Color(0xFF64B5F6),
      Color(0xFF42A5F5),
      Color(0xFF2196F3),
      Color(0xFF1E88E5),
    ],
    // 2: Teal
    [
      Color(0xFFE0F2F1),
      Color(0xFFB2DFDB),
      Color(0xFF80CBC4),
      Color(0xFF4DB6AC),
      Color(0xFF26A69A),
      Color(0xFF009688),
      Color(0xFF00897B),
    ],
    // 3: Sakura
    [
      Color(0xFFFCE4EC),
      Color(0xFFF8BBD0),
      Color(0xFFF48FB1),
      Color(0xFFF06292),
      Color(0xFFEC407A),
      Color(0xFFE91E63),
      Color(0xFFD81B60),
    ],
    // 4: Stone
    [
      Color(0xFF707070), // Mon
      Color(0xFF616161), // Tue
      Color(0xFF535353), // Wed
      Color(0xFF424242), // Thu
      Color(0xFF3A3A3A), // Fri
      Color(0xFF323232), // Sat
      Color(0xFF2A2A2A), // Sun
    ],
    // 5: Peach
    [
      Color(0xFFFFF3E0),
      Color(0xFFFFE0B2),
      Color(0xFFFFCC80),
      Color(0xFFFFB74D),
      Color(0xFFFFA726),
      Color(0xFFFF9800),
      Color(0xFFFB8C00),
    ],
  ];

  /// Get the 7 surface shades for a given palette index.
  static List<Color> getSurfaceShades(int paletteIndex) {
    return palettes[paletteIndex.clamp(0, palettes.length - 1)];
  }

  static Color getPrimaryTextColor(int themeIndex, bool isDark) {
    if (isDark) return Colors.white;
    const colors = [
      Color(0xFF222222), // Muted
      Color(0xFF032B5E), // Azure
      Color(0xFF01362D), // Teal
      Color(0xFF4A001C), // Sakura
      Color(0xFFFFFFFF), // Stone
      Color(0xFF542000), // Peach (Dark text on light orange)
    ];
    return colors[themeIndex.clamp(0, colors.length - 1)];
  }

  static Color getSecondaryTextColor(int themeIndex, bool isDark) {
    if (isDark) return Colors.white.withOpacity(0.75);
    const colors = [
      Color(0xFF666666), // Muted
      Color(0xFF326294), // Azure
      Color(0xFF2C6E63), // Teal
      Color(0xFF8B264A), // Sakura
      Color(0xFFB0B0B0), // Stone
      Color(0xFF8F4C17), // Peach
    ];
    return colors[themeIndex.clamp(0, colors.length - 1)];
  }

  static Color getPlaceholderColor(int themeIndex, bool isDark) {
    if (isDark) return Colors.white.withOpacity(0.4);
    const colors = [
      Color(0xFFAAAAAA), // Muted
      Color(0xFF80A9D6), // Azure
      Color(0xFF7DB3AB), // Teal
      Color(0xFFD47496), // Sakura
      Color(0xFF777777), // Stone
      Color(0xFFD4915F), // Peach
    ];
    return colors[themeIndex.clamp(0, colors.length - 1)];
  }

  static Color getAccentColor(int themeIndex, bool isDark) {
    final i = themeIndex.clamp(0, 6);
    // Dark Stone
    if (i == 4) return palettes[4][6]; // Dark Stone Sunday color for accents
    if (i == 5) return palettes[5][6]; // Dark Peach Sunday color for accents
    if (i == 3) return palettes[3][6]; // Dark Sakura Sunday color for accents

    if (isDark) return Colors.white.withOpacity(0.9);
    if (i == 0) return const Color(0xFFFF5A00); // Muted → Orange accent
    if (i == 1) return palettes[1][6]; // Azure Sunday color
    if (i == 2) return palettes[2][6]; // Teal Sunday color
    return const Color(0xFFFF5A00);
  }

  static Color getDoneTextColor(int themeIndex, bool isDark) {
    if (isDark) return Colors.white.withOpacity(0.5);
    final i = themeIndex.clamp(0, 6);
    // More distinct colors for each theme's 'strikethrough' text state
    if (i == 0) return const Color(0xFFFF5A00); // Muted → Orange
    if (i == 1) return palettes[1][6]; // Azure Sunday color
    if (i == 2) return palettes[2][6]; // Teal Sunday color
    if (i == 3) return const Color(0xFF862243); // Sakura
    if (i == 4) return const Color(0xFF777777); // Dark Stone
    if (i == 5) return const Color(0xFF8F3900); // Peach
    return const Color(0xFF777777);
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        surface: background,
        onSurface: textBody,
      ),
      scaffoldBackgroundColor: background,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'FjallaOne',
          fontSize: 110,
          letterSpacing: -1,
          height: 0.9,
          color: textBody,
        ),
        displayMedium: TextStyle(
          fontFamily: 'FjallaOne',
          fontSize: 84,
          letterSpacing: -0.5,
          height: 0.9,
          color: textBody,
        ),
        displaySmall: TextStyle(
          fontFamily: 'FjallaOne',
          fontSize: 48,
          letterSpacing: 0,
          color: textBody,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Rajdhani',
          fontWeight: FontWeight.w700,
          fontSize: 22,
          color: textBody,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Rajdhani',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textBody,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Rajdhani',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textBody,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF121212),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'FjallaOne', color: Colors.white),
        displayMedium: TextStyle(fontFamily: 'FjallaOne', color: Colors.white),
        displaySmall: TextStyle(fontFamily: 'FjallaOne', color: Colors.white),
        titleLarge: TextStyle(
          fontFamily: 'Rajdhani',
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Rajdhani',
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Rajdhani',
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Rajdhani',
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
    );
  }
}
