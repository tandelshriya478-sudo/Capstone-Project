import 'package:material_ui/material_ui.dart';

/// Centralized Google Stitch design system tokens and Material 3 themes
/// for Society Connect (light and dark modes).
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // Typography Families
  // ---------------------------------------------------------------------------
  static const String fontHeading = 'Mulish';
  static const String fontBody = 'Instrument Sans';
  static const String fontMono = 'Spline Sans Mono';
  static const List<String> _bodyFallback = ['Inter', 'Roboto', 'sans-serif'];
  static const List<String> _monoFallback = ['Roboto Mono', 'monospace'];

  // ---------------------------------------------------------------------------
  // Primary Brand Colors (Google Stitch Palette)
  // ---------------------------------------------------------------------------
  static const Color primaryNavy = Color(0xFF00236F);
  static const Color navyBlue = Color(0xFF1E3A8A);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color accentSubtle = Color(0xFFDBEAFE);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color lightBackground = Color(0xFFF8FAFC);

  // Backwards-compatible brand aliases used across existing screens
  static const Color navyPrimary = primaryNavy;
  static const Color navyDark = Color(0xFF00184D);
  static const Color navyLight = navyBlue;
  static const Color skySecondary = accentBlue;
  static const Color skyLight = Color(0xFFB6C4FF);
  static const Color skySoft = accentSubtle;

  // ---------------------------------------------------------------------------
  // Light Theme Surface & Text Tokens
  // ---------------------------------------------------------------------------
  static const Color scaffoldBg = lightBackground; // #F8FAFC
  static const Color surfaceLight = Color(0xFFFAF8FF);
  static const Color cardWhite = pureWhite; // #FFFFFF (Surface Bright)
  static const Color surfaceContainerLow = Color(0xFFF4F3FA);
  static const Color surfaceContainer = Color(0xFFEEEDF4);
  static const Color surfaceContainerHigh = Color(0xFFE9E7EF);
  static const Color textPrimary = Color(0xFF1A1B21);
  static const Color textSecondary = Color(0xFF444651);
  static const Color textMuted = Color(0xFF757682); // Outline
  static const Color borderLight = Color(0xFFC5C5D3); // Outline Variant

  // ---------------------------------------------------------------------------
  // Dark Theme Surface & Text Tokens
  // ---------------------------------------------------------------------------
  static const Color darkPrimary = Color(0xFFB6C4FF);
  static const Color darkScaffoldBg = Color(0xFF0F1219); // Dark Background
  static const Color darkSurface = Color(0xFF121318);
  static const Color darkCard = Color(0xFF1A1B21); // Surface Container Low
  static const Color darkElevated = Color(0xFF1E1F25); // Surface Container
  static const Color darkSurfaceHigh = Color(0xFF292A2F); // Surface Container High
  static const Color darkSurfaceBright = Color(0xFF38393F);
  static const Color darkTextPrimary = Color(0xFFE3E1E9);
  static const Color darkTextSecondary = Color(0xFFC5C5D3);
  static const Color darkTextMuted = Color(0xFF8F909D); // Dark Outline
  static const Color darkBorder = Color(0xFF444651); // Dark Outline Variant

  // ---------------------------------------------------------------------------
  // Semantic Colors
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFBA1A1A);
  static const Color dangerSoft = Color(0xFFFFDAD6);
  static const Color info = accentBlue;
  static const Color infoSoft = accentSubtle;

  // Dark semantic containers & readable dark foregrounds
  static const Color darkSkySoft = Color(0xFF172B5E);
  static const Color darkSuccessSoft = Color(0xFF0E2C1B);
  static const Color darkWarningSoft = Color(0xFF332006);
  static const Color darkDangerSoft = Color(0xFF3A1214);
  static const Color darkInfoSoft = Color(0xFF172554);
  static const Color darkSuccessText = Color(0xFF4ADE80);
  static const Color darkWarningText = Color(0xFFFBBF24);
  static const Color darkDangerText = Color(0xFFFCA5A5);

  // ---------------------------------------------------------------------------
  // Spacing Tokens (4px / 8px grid)
  // ---------------------------------------------------------------------------
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;
  static const double spaceSection = 48.0;
  static const double pageMargin = 24.0;

  // ---------------------------------------------------------------------------
  // Border Radius Tokens
  // ---------------------------------------------------------------------------
  static const double radiusSm = 6.0;
  static const double radiusDefault = 10.0;
  static const double radiusControl = 12.0;
  static const double radiusCard = 16.0;
  static const double radiusLarge = 24.0;
  static const double radiusPill = 9999.0;

  // ---------------------------------------------------------------------------
  // Motion Tokens
  // ---------------------------------------------------------------------------
  static const Duration durationState = Duration(milliseconds: 120);
  static const Duration durationEnter = Duration(milliseconds: 220);
  static const Duration durationExit = Duration(milliseconds: 150);
  static const Curve curveState = Curves.easeOut;
  static const Curve curveEnter = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve curveExit = Cubic(0.3, 0.0, 1.0, 1.0);

  // ---------------------------------------------------------------------------
  // Brand Hero Gradient (reserved strictly for brand hero & focal highlights)
  // ---------------------------------------------------------------------------
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryNavy, navyBlue],
  );

  static const LinearGradient brandLogoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryNavy, navyBlue, accentBlue],
  );

  // ---------------------------------------------------------------------------
  // Theme-Aware Color Helpers
  // ---------------------------------------------------------------------------
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color cardColor(BuildContext context) =>
      isDark(context) ? darkCard : cardWhite;

  static Color elevatedColor(BuildContext context) =>
      isDark(context) ? darkElevated : surfaceContainerLow;

  static Color surfaceContainerColor(BuildContext context) =>
      isDark(context) ? darkElevated : surfaceContainer;

  static Color surfaceContainerHighColor(BuildContext context) =>
      isDark(context) ? darkSurfaceHigh : surfaceContainerHigh;

  static Color scaffoldColor(BuildContext context) =>
      isDark(context) ? darkScaffoldBg : scaffoldBg;

  static Color borderColor(BuildContext context) => isDark(context)
      ? darkBorder.withValues(alpha: 0.72)
      : borderLight.withValues(alpha: 0.72);

  static Color textPrimaryColor(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color textSecondaryColor(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textSecondary;

  static Color textMutedColor(BuildContext context) =>
      isDark(context) ? darkTextMuted : textMuted;

  static Color headingColor(BuildContext context) =>
      isDark(context) ? darkTextPrimary : primaryNavy;

  static Color accentColor(BuildContext context) =>
      isDark(context) ? darkPrimary : accentBlue;

  static Color primaryActionColor(BuildContext context) =>
      isDark(context) ? navyBlue : primaryNavy;

  static Color softSkyColor(BuildContext context) =>
      isDark(context) ? darkSkySoft : accentSubtle;

  static Color softSuccessColor(BuildContext context) =>
      isDark(context) ? darkSuccessSoft : successSoft;

  static Color softWarningColor(BuildContext context) =>
      isDark(context) ? darkWarningSoft : warningSoft;

  static Color softDangerColor(BuildContext context) =>
      isDark(context) ? darkDangerSoft : dangerSoft;

  static Color softInfoColor(BuildContext context) =>
      isDark(context) ? darkInfoSoft : infoSoft;

  static Color successTextColor(BuildContext context) =>
      isDark(context) ? darkSuccessText : success;

  static Color warningTextColor(BuildContext context) =>
      isDark(context) ? darkWarningText : warning;

  static Color dangerTextColor(BuildContext context) =>
      isDark(context) ? darkDangerText : danger;

  static Color infoTextColor(BuildContext context) =>
      isDark(context) ? darkPrimary : info;

  static List<BoxShadow> ambientShadow(BuildContext context) => isDark(context)
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0A00236F),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ];

  // ---------------------------------------------------------------------------
  // Typography Helpers
  // ---------------------------------------------------------------------------
  static TextStyle headingStyle(
    BuildContext context, {
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: fontHeading,
      fontFamilyFallback: _bodyFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? headingColor(context),
      height: height,
      letterSpacing: letterSpacing ?? -0.2,
    );
  }

  static TextStyle monoStyle(
    BuildContext context, {
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double letterSpacing = 0.8,
  }) {
    return TextStyle(
      fontFamily: fontMono,
      fontFamilyFallback: _monoFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.5,
      letterSpacing: letterSpacing,
      color: color ?? headingColor(context),
    );
  }

  static TextTheme _buildTextTheme({required bool dark}) {
    final main = dark ? darkTextPrimary : textPrimary;
    final secondary = dark ? darkTextSecondary : textSecondary;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontHeading,
        fontFamilyFallback: _bodyFallback,
        fontSize: 40,
        fontWeight: FontWeight.w700,
        height: 48 / 40,
        color: main,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontHeading,
        fontFamilyFallback: _bodyFallback,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 40 / 32,
        color: main,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontHeading,
        fontFamilyFallback: _bodyFallback,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 32 / 24,
        color: main,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontHeading,
        fontFamilyFallback: _bodyFallback,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 28 / 20,
        color: main,
      ),
      titleLarge: TextStyle(
        fontFamily: fontHeading,
        fontFamilyFallback: _bodyFallback,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 26 / 18,
        color: main,
      ),
      titleMedium: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 24 / 16,
        color: main,
      ),
      titleSmall: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: main,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: main,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 20 / 14,
        color: main,
      ),
      bodySmall: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        color: main,
      ),
      labelMedium: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        color: secondary,
      ),
      labelSmall: TextStyle(
        fontFamily: fontBody,
        fontFamilyFallback: _bodyFallback,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 16 / 11,
        color: secondary,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Light Theme
  // ---------------------------------------------------------------------------
  static ThemeData get lightTheme {
    final colorScheme = const ColorScheme.light(
      primary: primaryNavy,
      onPrimary: pureWhite,
      primaryContainer: navyBlue,
      onPrimaryContainer: pureWhite,
      secondary: accentBlue,
      onSecondary: pureWhite,
      secondaryContainer: accentSubtle,
      onSecondaryContainer: primaryNavy,
      surface: surfaceLight,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      surfaceContainerLowest: pureWhite,
      surfaceContainerLow: surfaceContainerLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      outline: textMuted,
      outlineVariant: borderLight,
      error: danger,
      onError: pureWhite,
      errorContainer: dangerSoft,
      onErrorContainer: danger,
    );

    final subtleOutline = borderLight.withValues(alpha: 0.72);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontBody,
      fontFamilyFallback: _bodyFallback,
      textTheme: _buildTextTheme(dark: false),
      colorScheme: colorScheme,
      scaffoldBackgroundColor: lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryNavy,
        foregroundColor: pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontHeading,
          fontFamilyFallback: _bodyFallback,
          color: pureWhite,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: pureWhite),
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: subtleOutline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: subtleOutline, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusLarge)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return surfaceContainerHigh;
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused)) {
              return accentBlue;
            }
            return primaryNavy;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return textMuted;
            return pureWhite;
          }),
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(Size(double.infinity, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return accentBlue;
            }
            return primaryNavy;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered)) {
              return accentSubtle.withValues(alpha: 0.45);
            }
            return Colors.transparent;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return const BorderSide(color: accentBlue, width: 1.3);
            }
            return BorderSide(color: borderLight, width: 1.2);
          }),
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return accentBlue;
            }
            return primaryNavy;
          }),
          foregroundColor: const WidgetStatePropertyAll(pureWhite),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontFamilyFallback: _bodyFallback,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(
          fontFamily: fontBody,
          color: textMuted,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          color: textSecondary,
          fontSize: 14,
        ),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: subtleOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: subtleOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: accentBlue, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: danger, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: danger, width: 1.8),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: borderLight.withValues(alpha: 0.45)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceContainerLow,
        selectedColor: accentSubtle,
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        side: BorderSide(color: subtleOutline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0x1400236F),
        indicatorColor: accentSubtle,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontBody,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primaryNavy : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primaryNavy : textSecondary,
            size: 22,
          );
        }),
      ),
      dividerTheme: DividerThemeData(
        color: subtleOutline,
        thickness: 1,
        space: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryNavy;
          return Colors.transparent;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pureWhite;
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentBlue;
          return surfaceContainerHigh;
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryNavy,
        foregroundColor: pureWhite,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primaryNavy,
        contentTextStyle: const TextStyle(
          fontFamily: fontBody,
          color: pureWhite,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dark Theme
  // ---------------------------------------------------------------------------
  static ThemeData get darkTheme {
    final colorScheme = const ColorScheme.dark(
      primary: darkPrimary,
      onPrimary: primaryNavy,
      primaryContainer: navyBlue,
      onPrimaryContainer: pureWhite,
      secondary: accentBlue,
      onSecondary: pureWhite,
      secondaryContainer: darkSkySoft,
      onSecondaryContainer: darkPrimary,
      surface: darkSurface,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      surfaceContainerLow: darkCard,
      surfaceContainer: darkElevated,
      surfaceContainerHigh: darkSurfaceHigh,
      surfaceBright: darkSurfaceBright,
      outline: darkTextMuted,
      outlineVariant: darkBorder,
      error: darkDangerText,
      onError: Color(0xFF690005),
      errorContainer: darkDangerSoft,
      onErrorContainer: darkDangerText,
    );

    final subtleOutline = darkBorder.withValues(alpha: 0.72);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontBody,
      fontFamilyFallback: _bodyFallback,
      textTheme: _buildTextTheme(dark: true),
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkScaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          fontFamily: fontHeading,
          fontFamilyFallback: _bodyFallback,
          color: darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: const IconThemeData(color: darkTextPrimary),
        shape: Border(bottom: BorderSide(color: subtleOutline)),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: subtleOutline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: subtleOutline, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusLarge)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return darkSurfaceHigh;
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused)) {
              return accentBlue;
            }
            return navyBlue;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return darkTextMuted;
            return pureWhite;
          }),
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(Size(double.infinity, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return pureWhite;
            }
            return darkPrimary;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered)) {
              return darkSkySoft.withValues(alpha: 0.65);
            }
            return Colors.transparent;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return const BorderSide(color: darkPrimary, width: 1.3);
            }
            return BorderSide(color: darkBorder, width: 1.2);
          }),
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          animationDuration: durationState,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return accentBlue;
            }
            return navyBlue;
          }),
          foregroundColor: const WidgetStatePropertyAll(pureWhite),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: fontBody,
              fontFamilyFallback: _bodyFallback,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: darkPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontFamilyFallback: _bodyFallback,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(
          fontFamily: fontBody,
          color: darkTextMuted,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          color: darkTextSecondary,
          fontSize: 14,
        ),
        prefixIconColor: darkTextSecondary,
        suffixIconColor: darkTextSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: subtleOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: subtleOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: darkPrimary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: darkDangerText, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: const BorderSide(color: darkDangerText, width: 1.8),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: darkBorder.withValues(alpha: 0.4)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkElevated,
        selectedColor: darkSkySoft,
        labelStyle: const TextStyle(
          fontFamily: fontBody,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: darkTextPrimary,
        ),
        side: BorderSide(color: subtleOutline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: darkSkySoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontBody,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? darkPrimary : darkTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? darkPrimary : darkTextSecondary,
            size: 22,
          );
        }),
      ),
      dividerTheme: DividerThemeData(
        color: subtleOutline,
        thickness: 1,
        space: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentBlue;
          return Colors.transparent;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return pureWhite;
          return darkTextMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentBlue;
          return darkSurfaceHigh;
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentBlue,
        foregroundColor: pureWhite,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkSurfaceHigh,
        contentTextStyle: const TextStyle(
          fontFamily: fontBody,
          color: darkTextPrimary,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          side: BorderSide(color: subtleOutline),
        ),
      ),
    );
  }
}
