import 'package:flutter/material.dart';

import '../presentation/casting/casting_tokens.dart';

abstract final class GuayanTheme {
  static ThemeData get light {
    final colors = ColorScheme.fromSeed(seedColor: CastingTokens.accent)
        .copyWith(
          primary: CastingTokens.accent,
          onPrimary: CastingTokens.surface,
          secondary: CastingTokens.pillarTeal,
          surface: CastingTokens.surface,
          onSurface: CastingTokens.textPrimary,
          onSurfaceVariant: CastingTokens.textSecondary,
          outline: CastingTokens.border,
          outlineVariant: CastingTokens.divider,
        );
    final title = const TextStyle(
      color: CastingTokens.textPrimary,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colors,
      scaffoldBackgroundColor: CastingTokens.page,
      textTheme: TextTheme(
        titleLarge: title.copyWith(fontSize: 18),
        titleMedium: title.copyWith(fontSize: 16),
        titleSmall: title.copyWith(fontSize: 14),
        bodyLarge: TextStyle(fontSize: 14, color: CastingTokens.textBody),
        bodyMedium: TextStyle(fontSize: 14, color: CastingTokens.textBody),
        bodySmall: TextStyle(fontSize: 12, color: CastingTokens.textSecondary),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: CastingTokens.textPrimary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: CastingTokens.surface,
        foregroundColor: CastingTokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: title.copyWith(fontSize: 18),
        iconTheme: const IconThemeData(color: CastingTokens.textBody),
      ),
      cardTheme: CardThemeData(
        color: CastingTokens.surface,
        elevation: 0.5,
        shadowColor: Color(0x14243744),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CastingTokens.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CastingTokens.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: const TextStyle(
          fontSize: 12,
          color: CastingTokens.textSecondary,
        ),
        hintStyle: const TextStyle(
          fontSize: 14,
          color: CastingTokens.textSecondary,
        ),
        border: _inputBorder(CastingTokens.border),
        enabledBorder: _inputBorder(CastingTokens.border),
        focusedBorder: _inputBorder(CastingTokens.accentBorder, width: 1.5),
        errorBorder: _inputBorder(CastingTokens.relationRedBorder),
        focusedErrorBorder: _inputBorder(
          CastingTokens.relationRedBorder,
          width: 1.5,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CastingTokens.accent,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: buttonText,
          side: const BorderSide(color: CastingTokens.accentBorder),
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: CastingTokens.surface,
          backgroundColor: CastingTokens.accent,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CastingTokens.accent,
          textStyle: buttonText,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(CastingTokens.surface),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? CastingTokens.accent
              : CastingTokens.lockedSurface,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(CastingTokens.border),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CastingTokens.accentSurface,
        foregroundColor: CastingTokens.accent,
        elevation: 1,
      ),
      dividerTheme: const DividerThemeData(
        color: CastingTokens.divider,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CastingTokens.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: title.copyWith(fontSize: 18),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
}
