import 'package:flutter/material.dart';

/// Tema global do app (estilo “Eva”).
///
/// Objetivo: centralizar cores/typography/component themes para que o visual
/// se replique automaticamente em todas as páginas que usam widgets padrão
/// (AppBar, TextField, Filled/OutlinedButton, Card, Chip, etc.).
class AppTheme {
  // ===== Brand / Accent =====
  static const Color accent = Color(0xFFFF5C9A);
  static const Color accent2 = Color(0xFF7C4DFF);

  // ===== Background gradient tokens (para telas que quiserem degradê) =====
  static const Color bgTop = Color(0xFF34405B);
  static const Color bgMid = Color(0xFF27324B);
  static const Color bgBottom = Color(0xFF1E2740);

  // ===== Surfaces =====
  static const Color surface = Color(0xFF232D44);
  static const Color surface2 = Color(0xFF1B243A);
  static const Color outline = Color(0x22FFFFFF);
  static const Color outlineSoft = Color(0x18FFFFFF);

  static ThemeData dark() {
    // fromSeed garante compatibilidade entre versões do Flutter (todas as
    // propriedades do ColorScheme são preenchidas).
    final baseScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    );

    final cs = baseScheme.copyWith(
      primary: accent,
      secondary: accent2,
      background: bgBottom,
      onBackground: Colors.white,
      surface: surface,
      onSurface: Colors.white,
      surfaceVariant: surface2,
      outline: outlineSoft,
      error: const Color(0xFFEF4444),
      onError: Colors.white,
    );

    // ====== AJUSTE PRINCIPAL (CORRIGE “SÓ APPBAR”) ======
    // Não defina um TextTheme “const” do zero, porque isso perde as cores e
    // estilos base. Em vez disso, derive do ThemeData base e aplique a cor.
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: cs,
      scaffoldBackgroundColor: bgBottom,
    );

    final baseText = baseTheme.textTheme.apply(
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );

    final textTheme = baseText.copyWith(
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 0.2,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 0.3,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );

    return baseTheme.copyWith(
      textTheme: textTheme,

      appBarTheme: const AppBarTheme(
        backgroundColor: bgBottom,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),

      // Compatível com sua versão (ThemeData espera *ThemeData).
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: outline),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.08),
        thickness: 1,
        space: 24,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: outlineSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: outlineSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accent, width: 1.2),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white.withValues(alpha: 0.92),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          minimumSize: const Size(64, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: surface2,
        selectedColor: accent.withValues(alpha: 0.18),
        side: const BorderSide(color: outlineSoft),
        labelStyle: const TextStyle(color: Colors.white),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
        contentTextStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.85),
          fontSize: 14,
          height: 1.25,
        ),
      ),
    );
  }
}
