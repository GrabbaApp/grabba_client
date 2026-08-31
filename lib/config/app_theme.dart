import 'package:flutter/material.dart';

class AppTheme {
  // Colors — extracted from Revenue Wallet design
  static const Color primaryGreen = Color(0xFF1B6B30);
  static const Color primaryGreenDark = Color(0xFF0D3A1B);
  static const Color accentOrange = Color(0xFFE8912A);
  static const Color progressGreen = Color(0xFF4CAF50);
  static const Color creditedGreen = Color(0xFF27AE60);

  // Custom swatch so Flutter's internal widgets pick up the correct green
  static const MaterialColor primarySwatch = MaterialColor(
    0xFF1B6B30,
    <int, Color>{
      50:  Color(0xFFE8F5EC),
      100: Color(0xFFC6E6CF),
      200: Color(0xFFA3D4B1),
      300: Color(0xFF7DC294),
      400: Color(0xFF4DAE70),
      500: Color(0xFF1B6B30),
      600: Color(0xFF175F2A),
      700: Color(0xFF135024),
      800: Color(0xFF0F411D),
      900: Color(0xFF0A2D13),
    },
  );
  
  // Light Theme
  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: primaryGreen,
    primarySwatch: primarySwatch,
    scaffoldBackgroundColor: Colors.grey[50],
    
    // App Bar
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: Colors.white),
    ),
    
    // Card
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: Colors.white,
    ),
    
    // Bottom Navigation
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: primaryGreen,
      unselectedItemColor: Colors.grey[600],
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    
    // Elevated Button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    ),
    
    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryGreen, width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
    ),
    
    // Icon
    iconTheme: IconThemeData(color: Colors.grey[800]),
    
    // Text
    textTheme: TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.grey[900]),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.grey[900]),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[900]),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey[900]),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey[900]),
      bodyLarge: TextStyle(fontSize: 16, color: Colors.grey[800]),
      bodyMedium: TextStyle(fontSize: 14, color: Colors.grey[700]),
    ),
    
    // Divider
    dividerTheme: DividerThemeData(
      color: Colors.grey[300],
      thickness: 1,
    ),
    
    colorScheme: ColorScheme.light(
      primary: primaryGreen,
      primaryContainer: primaryGreenDark,
      secondary: accentOrange,
      tertiary: progressGreen,
      surface: Colors.white,
      error: Colors.red,
    ),
  );
  
  // Dark Theme
  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryGreen,
    primarySwatch: primarySwatch,
    scaffoldBackgroundColor: const Color(0xFF121212),
    
    // App Bar
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: Colors.white),
    ),
    
    // Card
    cardTheme: CardTheme(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      color: const Color(0xFF1E1E1E),
    ),
    
    // Bottom Navigation
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Color(0xFF1E1E1E),
      selectedItemColor: primaryGreen,
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    
    // Elevated Button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    ),
    
    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryGreen, width: 2),
      ),
      filled: true,
      fillColor: const Color(0xFF2C2C2C),
    ),
    
    // Icon
    iconTheme: const IconThemeData(color: Colors.white70),
    
    // Text
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white),
      bodyLarge: TextStyle(fontSize: 16, color: Colors.white70),
      bodyMedium: TextStyle(fontSize: 14, color: Colors.white60),
    ),
    
    // Divider
    dividerTheme: const DividerThemeData(
      color: Colors.grey,
      thickness: 1,
    ),
    
    colorScheme: const ColorScheme.dark(
      primary: primaryGreen,
      primaryContainer: primaryGreenDark,
      secondary: accentOrange,
      tertiary: progressGreen,
      surface: Color(0xFF1E1E1E),
      error: Colors.red,
    ),
  );
}