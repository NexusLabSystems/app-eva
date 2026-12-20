import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'ui/eva_transicao.dart';

/// Cores do visual "Lilás da campanha" (direção C).
///
/// Use estas constantes quando um widget precisar de uma cor que o tema não
/// entrega sozinho (faixa roxa do topo, selos de risco, alertas).
class EvaColors {
  // Marca
  static const Color primary = Color(0xFF3B1F5C); // roxo da faixa e botões
  static const Color primarySoft = Color(0xFFEDE3F7); // fundo de ícones/seleção
  static const Color onPrimarySoft = primary;

  // Superfícies claras
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF7F3FB); // campos, blocos
  static const Color border = Color(0xFFE7DDF2);
  static const Color text = Color(0xFF1E1530);
  static const Color textMuted = Color(0xFF5B5170);

  // Elementos sobre a faixa roxa
  static const Color onHeader = Colors.white;
  static const Color onHeaderMuted = Color(0xFFD8C9EC);
  static const Color headerControl = Color(0xFF4E2D74); // chips/segmento
  static const Color headerCard = Color(0xFF4A2A6E); // cartões
  static const Color headerBorder = Color(0xFF5A3A80);

  // Estados
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFDECEA);
  static const Color dangerText = Color(0xFF7A1C13);
  static const Color success = Color(0xFF166534);
  static const Color successSoft = Color(0xFFE7F5EC);
  static const Color warning = Color(0xFF9A3412);
  static const Color warningSoft = Color(0xFFFFF1E6);
  static const Color neutralSoft = Color(0xFFEFEBF4);
}

/// Tema global do app.
///
/// Centraliza cores, fontes e o estilo dos componentes para que o visual se
/// aplique automaticamente a todas as telas que usam widgets padrão
/// (AppBar, TextField, botões, Card, Chip, etc.).
class AppTheme {
  static const String fontBody = 'Inter';
  static const String fontHeading = 'PlusJakartaSans';

  static const double radius = 14;

  static ThemeData light() {
    final cs =
        ColorScheme.fromSeed(
          seedColor: EvaColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: EvaColors.primary,
          onPrimary: Colors.white,
          primaryContainer: EvaColors.primarySoft,
          onPrimaryContainer: EvaColors.primary,
          secondary: EvaColors.primary,
          onSecondary: Colors.white,
          secondaryContainer: EvaColors.primarySoft,
          onSecondaryContainer: EvaColors.primary,
          surface: EvaColors.background,
          onSurface: EvaColors.text,
          onSurfaceVariant: EvaColors.textMuted,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: EvaColors.surface,
          surfaceContainer: EvaColors.surface,
          surfaceContainerHigh: EvaColors.surface,
          surfaceContainerHighest: EvaColors.surface,
          outline: EvaColors.border,
          outlineVariant: EvaColors.border,
          error: EvaColors.danger,
          onError: Colors.white,
          errorContainer: EvaColors.dangerSoft,
          onErrorContainer: EvaColors.dangerText,
          surfaceTint: Colors.transparent,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: cs,
      fontFamily: fontBody,
      scaffoldBackgroundColor: EvaColors.background,
      visualDensity: VisualDensity.standard,
    );

    TextStyle? heading(
      TextStyle? s, {
      double? size,
      FontWeight w = FontWeight.w800,
    }) => s?.copyWith(
      fontFamily: fontHeading,
      fontWeight: w,
      fontSize: size,
      letterSpacing: -0.3,
      color: EvaColors.text,
    );

    final t = base.textTheme.apply(
      bodyColor: EvaColors.text,
      displayColor: EvaColors.text,
    );
    final textTheme = t.copyWith(
      headlineLarge: heading(t.headlineLarge),
      headlineMedium: heading(t.headlineMedium),
      headlineSmall: heading(t.headlineSmall, size: 24),
      titleLarge: heading(t.titleLarge, size: 20),
      titleMedium: heading(t.titleMedium, size: 16, w: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: t.bodyMedium?.copyWith(height: 1.35),
      bodySmall: t.bodySmall?.copyWith(color: EvaColors.textMuted),
    );

    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    OutlineInputBorder inputBorder(Color c, [double w = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      textTheme: textTheme,

      // Troca de tela suave (desliza e aparece) em vez do padrão.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: EvaTransicao(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),

      // Faixa roxa com cantos arredondados embaixo em todas as telas.
      appBarTheme: AppBarTheme(
        backgroundColor: EvaColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontHeading,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
      ),

      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: EvaColors.border),
        ),
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: EvaColors.primary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),

      dividerTheme: const DividerThemeData(
        color: EvaColors.border,
        thickness: 1,
        space: 24,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EvaColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          color: EvaColors.textMuted,
        ),
        hintStyle: const TextStyle(
          fontFamily: fontBody,
          color: EvaColors.textMuted,
        ),
        border: inputBorder(EvaColors.border),
        enabledBorder: inputBorder(EvaColors.border),
        focusedBorder: inputBorder(EvaColors.primary, 1.6),
        errorBorder: inputBorder(EvaColors.danger),
        focusedErrorBorder: inputBorder(EvaColors.danger, 1.6),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EvaColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EvaColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 50),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EvaColors.primary,
          side: const BorderSide(color: EvaColors.border),
          minimumSize: const Size(64, 46),
          shape: rounded,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EvaColors.primary,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: EvaColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: EvaColors.primarySoft,
        side: const BorderSide(color: EvaColors.border),
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          color: EvaColors.text,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontBody,
          color: EvaColors.primary,
        ),
        checkmarkColor: EvaColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? EvaColors.primary : null,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? EvaColors.primary : null,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? EvaColors.primary
              : EvaColors.textMuted,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: EvaColors.primarySoft,
        height: 72,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: fontBody,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? EvaColors.primary
                : EvaColors.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 23,
            color: s.contains(WidgetState.selected)
                ? EvaColors.primary
                : EvaColors.textMuted,
          ),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontFamily: fontHeading,
          color: EvaColors.text,
          fontWeight: FontWeight.w800,
          fontSize: 19,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontBody,
          color: EvaColors.textMuted,
          fontSize: 14.5,
          height: 1.35,
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: EvaColors.text,
        contentTextStyle: const TextStyle(
          fontFamily: fontBody,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: EvaColors.primary,
      ),

      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: EvaColors.onHeaderMuted,
        indicatorColor: Colors.white,
        dividerColor: Colors.transparent,
      ),
    );
  }
}
