import 'package:flutter/material.dart';

/// MotoCall renkleri ve yazı stilleri (tasarımdaki "asfalt & yol boyası").
class MC {
  MC._();

  static const yellow = Color(0xFFFFD23F); // şerit sarısı
  static const asphalt = Color(0xFF17181A); // asfalt
  static const night = Color(0xFF0F1011);
  static const card = Color(0xFF222326);
  static const road = Color(0xFF2A2B2E);
  static const line = Color(0xFF3A3B3F);
  static const white = Color(0xFFF2F0EA); // çizgi beyazı
  static const grey = Color(0xFFA3A199);
  static const green = Color(0xFFB5E36B);
  static const greenBg = Color(0xFF1E2A12);
  static const orange = Color(0xFFFFB15C);
  static const red = Color(0xFFC42B2B);
  static const redDark = Color(0xFF8E1717);
  static const redSoft = Color(0xFFFFE0DE);

  static const _condensed = 'BarlowCondensed';
  static const _body = 'Barlow';

  /// Büyük, dar, kalın başlık yazısı (tabela tarzı).
  static TextStyle display(double size,
          {Color color = white, double spacing = 1, double height = 1}) =>
      TextStyle(
        fontFamily: _condensed,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: spacing,
        height: height,
      );

  /// Küçük, aralıklı etiket yazısı ("YENİ KONVOY" gibi).
  static TextStyle label(double size, {Color color = grey, double spacing = 3}) =>
      TextStyle(
        fontFamily: _condensed,
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: spacing,
      );

  static TextStyle body(double size,
          {Color color = white, FontWeight weight = FontWeight.w400, double height = 1.35}) =>
      TextStyle(
        fontFamily: _body,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static ThemeData theme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: _body,
      scaffoldBackgroundColor: asphalt,
      colorScheme: const ColorScheme.dark(
        primary: yellow,
        onPrimary: asphalt,
        secondary: yellow,
        surface: card,
        onSurface: white,
        error: red,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: white,
        contentTextStyle: TextStyle(fontFamily: _body, color: asphalt, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Türkçeye uygun büyük harf ("Filiz" → "FİLİZ").
String trUpper(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
