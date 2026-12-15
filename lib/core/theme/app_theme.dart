import 'package:flutter/material.dart';

/// Shared corner radii across the Nordic Pine & Warm Candlelight design system.
class AppRadius {
  AppRadius._();

  static const double card = 22;
  static const double control = 14;
  static const double badge = 12;
}

/// Nordic Pine & Warm Candlelight theme:
/// Warm ivory winter-linen canvas (#FAF7F0), Deep Scandinavian Pine (#143628),
/// Brushed Champagne Gold (#D4AF37), and Mulled Holly Berry (#B93838) accents.
class AppTheme {
  AppTheme._();

  static ThemeData build({
    required Color seed,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

    final primary = isDark ? const Color(0xFFE5C466) : seed;

    final scheme = isDark
        ? generated.copyWith(
            primary: primary,
            onPrimary: const Color(0xFF102219),
            primaryContainer: const Color(0xFF1A3A2B),
            onPrimaryContainer: const Color(0xFFF3E4B5),
            secondary: const Color(0xFF52B788),
            tertiary: const Color(0xFFE5C466),
            surface: const Color(0xFF0B1510),
            onSurface: const Color(0xFFF6F2E9),
            onSurfaceVariant: const Color(0xFFA2AE9F),
            surfaceContainerLowest: const Color(0xFF08100C),
            surfaceContainerLow: const Color(0xFF12211A),
            surfaceContainer: const Color(0xFF172A21),
            surfaceContainerHigh: const Color(0xFF1E352A),
            surfaceContainerHighest: const Color(0xFF274235),
            outline: const Color(0xFF395446),
            outlineVariant: const Color(0xFF23382D),
            error: const Color(0xFFE57373),
            errorContainer: const Color(0xFF471B1E),
            onErrorContainer: const Color(0xFFFFD8DB),
          )
        : generated.copyWith(
            primary: primary,
            onPrimary: const Color(0xFFFAF7F0),
            primaryContainer: const Color(0xFFEDE6D6),
            onPrimaryContainer: const Color(0xFF143628),
            secondary: const Color(0xFFC8A035),
            tertiary: const Color(0xFF2D6A4F),
            surface: const Color(0xFFFAF7F0),
            onSurface: const Color(0xFF16241D),
            onSurfaceVariant: const Color(0xFF706B60),
            surfaceContainerLowest: const Color(0xFFFFFDF9),
            surfaceContainerLow: const Color(0xFFFFFDF9),
            surfaceContainer: const Color(0xFFF3EDE1),
            surfaceContainerHigh: const Color(0xFFECE4D5),
            surfaceContainerHighest: const Color(0xFFE3DAC8),
            outline: const Color(0xFFD1C7B5),
            outlineVariant: const Color(0xFFE8E1D3),
            error: const Color(0xFFB93838),
            errorContainer: const Color(0xFFFCE8E8),
            onErrorContainer: const Color(0xFF8A2222),
          );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );

    final textTheme = base.textTheme.copyWith(
      displayLarge: base.textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -1.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: base.textTheme.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.35),
    );

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );

    final sheetSurface = isDark
        ? const Color(0xFF13221B)
        : const Color(0xFFFFFDF9);
    final dialogSurface = isDark
        ? const Color(0xFF15261E)
        : const Color(0xFFFFFDF9);

    return base.copyWith(
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          fontSize: 22,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: const Color(0xFF0E1F17).withValues(
          alpha: isDark ? 0.68 : 0.44,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dialogSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: dialogSurface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: const Color(0xFF143628),
        headerForegroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: dialogSurface,
        dialBackgroundColor: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: sheetSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0xFF143628).withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(sheetSurface),
          elevation: const WidgetStatePropertyAll(6),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.outlineVariant),
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF182C22) : const Color(0xFFF3EDE1),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? scheme.primary : const Color(0xFF143628);
            }
            return isDark ? const Color(0xFF172A21) : const Color(0xFFFFFDF9);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? const Color(0xFF102219) : const Color(0xFFFAF7F0);
            }
            return scheme.onSurface;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? scheme.primary : const Color(0xFF143628),
          foregroundColor: isDark
              ? const Color(0xFF102219)
              : const Color(0xFFFAF7F0),
          minimumSize: const Size(0, 50),
          elevation: 0,
          shape: controlShape,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: -0.1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? scheme.primary : const Color(0xFF143628),
          foregroundColor: isDark
              ? const Color(0xFF102219)
              : const Color(0xFFFAF7F0),
          minimumSize: const Size(0, 50),
          elevation: 0,
          shape: controlShape,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 50),
          shape: controlShape,
          side: BorderSide(color: scheme.outlineVariant, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark ? scheme.primary : const Color(0xFF143628),
        foregroundColor: isDark
            ? const Color(0xFF102219)
            : const Color(0xFFFAF7F0),
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF143628),
        contentTextStyle: const TextStyle(
          color: Color(0xFFFAF7F0),
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.45),
          ),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }
}
