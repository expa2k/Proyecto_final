import 'package:flutter/material.dart';

/// Colores y estilo de la app: fondo oscuro tipo sala de cine
/// con el rojo como color principal.
class AppTheme {
  static const rojo = Color(0xFFE4002B);
  static const fondo = Color(0xFF101014);
  static const superficie = Color(0xFF1C1C22);
  static const textoSuave = Color(0xFFB4B4BE);

  static ThemeData get oscuro {
    final esquema = ColorScheme.fromSeed(
      seedColor: rojo,
      brightness: Brightness.dark,
      primary: rojo,
      surface: fondo,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      appBarTheme: const AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      tabBarTheme: const TabBarThemeData(
        indicatorColor: rojo,
        labelColor: Colors.white,
        unselectedLabelColor: textoSuave,
        dividerColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white38,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: superficie,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
