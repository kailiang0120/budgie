import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../domain/entities/category.dart';
import 'app_constants.dart';
import 'category_manager.dart';

/// Semantic color tokens exposed via `Theme.of(context).extension<AppColorTokens>()`
/// (or `context.appColors`) so widgets never hardcode light-only or dark-only colors.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  final Color textSecondary;
  final Color textMuted;

  final Color borderSubtle;
  final Color progressTrack;
  final Color skeletonBase;
  final Color disabledFill;

  final Color navBarBackground;
  final Color splashBackground;
  final Color onSplash;
  final Color logSurface;
  final Color logText;
  final Color shadow;

  const AppColorTokens({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.textSecondary,
    required this.textMuted,
    required this.borderSubtle,
    required this.progressTrack,
    required this.skeletonBase,
    required this.disabledFill,
    required this.navBarBackground,
    required this.splashBackground,
    required this.onSplash,
    required this.logSurface,
    required this.logText,
    required this.shadow,
  });

  static const AppColorTokens light = AppColorTokens(
    success: Color(0xFF4CAF50),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFE8F5E9),
    onSuccessContainer: Color(0xFF1B5E20),
    warning: Color(0xFFFF9800),
    onWarning: Color(0xFF1A1A19),
    warningContainer: Color(0xFFFFF8E1),
    onWarningContainer: Color(0xFF8D5600),
    info: Color(0xFF2196F3),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFE3F2FD),
    onInfoContainer: Color(0xFF0D47A1),
    textSecondary: Color(0xFF607D8B),
    textMuted: Color(0xFF9E9E9E),
    borderSubtle: Color(0xFFE0E0E0),
    progressTrack: Color(0xFFE0E0E0),
    skeletonBase: Color(0xFFEEEEEE),
    disabledFill: Color(0xFFF5F5F5),
    navBarBackground: Color(0xFFFAFAFA),
    splashBackground: Color(0xFF333333),
    onSplash: Color(0xB3FFFFFF),
    logSurface: Color(0xFFFAFAFA),
    logText: Color(0xFF2E7D32),
    shadow: Color(0xFF000000),
  );

  static const AppColorTokens dark = AppColorTokens(
    success: Color(0xFF81C784),
    onSuccess: Color(0xFF0E2911),
    successContainer: Color(0xFF1B3A20),
    onSuccessContainer: Color(0xFFA5D6A7),
    warning: Color(0xFFFFD54F),
    onWarning: Color(0xFF261D00),
    warningContainer: Color(0xFF3D2E00),
    onWarningContainer: Color(0xFFFFE082),
    info: Color(0xFF64B5F6),
    onInfo: Color(0xFF0A2540),
    infoContainer: Color(0xFF15324D),
    onInfoContainer: Color(0xFF90CAF9),
    textSecondary: Color(0xFFB0BEC5),
    textMuted: Color(0xFF78909C),
    borderSubtle: Color(0xFF424242),
    progressTrack: Color(0xFF2C2C2C),
    skeletonBase: Color(0xFF2A2A2A),
    disabledFill: Color(0xFF262626),
    navBarBackground: Color(0xFF1E1E1E),
    splashBackground: Color(0xFF333333),
    onSplash: Color(0xB3FFFFFF),
    logSurface: Color(0xFF181818),
    logText: Color(0xFFA5D6A7),
    shadow: Color(0xFF000000),
  );

  @override
  AppColorTokens copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? textSecondary,
    Color? textMuted,
    Color? borderSubtle,
    Color? progressTrack,
    Color? skeletonBase,
    Color? disabledFill,
    Color? navBarBackground,
    Color? splashBackground,
    Color? onSplash,
    Color? logSurface,
    Color? logText,
    Color? shadow,
  }) {
    return AppColorTokens(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      progressTrack: progressTrack ?? this.progressTrack,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      disabledFill: disabledFill ?? this.disabledFill,
      navBarBackground: navBarBackground ?? this.navBarBackground,
      splashBackground: splashBackground ?? this.splashBackground,
      onSplash: onSplash ?? this.onSplash,
      logSurface: logSurface ?? this.logSurface,
      logText: logText ?? this.logText,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      disabledFill: Color.lerp(disabledFill, other.disabledFill, t)!,
      navBarBackground:
          Color.lerp(navBarBackground, other.navBarBackground, t)!,
      splashBackground:
          Color.lerp(splashBackground, other.splashBackground, t)!,
      onSplash: Color.lerp(onSplash, other.onSplash, t)!,
      logSurface: Color.lerp(logSurface, other.logSurface, t)!,
      logText: Color.lerp(logText, other.logText, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColorTokens get appColors {
    final theme = Theme.of(this);
    return theme.extension<AppColorTokens>() ??
        (theme.brightness == Brightness.dark
            ? AppColorTokens.dark
            : AppColorTokens.light);
  }
}

/// Centralized application theme and base color palette.
class AppTheme {
  /// Light theme base palette
  static const Color primaryColor = Color(0xFFF57C00);
  static const Color secondaryColor = Color(0xFF2196F3);
  static const Color errorColor = Color(0xFFE91E63);
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color darkBackgroundLight = Color(0xFF333333);
  static const Color cardBackgroundLight = Color(0xFFFAFAFA);
  static const Color surfaceVariantLight = Color(0xFFEEEEEE);
  static const Color lightTextLight = Color(0xFFFBFCF8);
  static const Color darkTextLight = Color(0xFF1A1A19);
  static const Color greyTextLight = Color(0xFF607D8B);
  static const Color dividerLight = Color(0xFFE0E0E0);
  static const Color inputFillLight = Color(0xFFFFFFFF);
  static const Color secondaryContainerLight = Color(0xFFE3F2FD);
  static const Color onSecondaryContainerLight = Color(0xFF0D47A1);
  static const Color errorContainerLight = Color(0xFFFCE4EC);
  static const Color onErrorContainerLight = Color(0xFF880E4F);
  static const Color switchThumbOffLight = Color(0xFFBDBDBD);
  static const Color switchTrackOffLight = Color(0xFFE0E0E0);
  static const Color profileBackgroundLight = Color(0xFF1A1A19);
  static const Color appBarBackgroundLight = Color.fromARGB(255, 255, 249, 249);
  static const Color appBarForegroundLight = Color(0xFF333333);

  /// Dark theme base palette
  static const Color primaryColorDark = Color(0xFFF57C00);
  static const Color secondaryColorDark = Color(0xFF64B5F6);
  static const Color errorColorDark = Color(0xFFF06292);
  static const Color successColorDark = Color(0xFF81C784);
  static const Color warningColorDark = Color(0xFFFFD54F);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color cardBackgroundDark = Color(0xFF1E1E1E);
  static const Color surfaceVariantDark = Color(0xFF2A2A2A);
  static const Color lightTextDark = Color(0xFFFFFFFF);
  static const Color darkTextDark = Color(0xFFE0E0E0);
  static const Color greyTextDark = Color(0xFFB0BEC5);
  static const Color dividerDark = Color(0xFF424242);
  static const Color secondaryContainerDark = Color(0xFF15324D);
  static const Color onSecondaryContainerDark = Color(0xFF90CAF9);
  static const Color errorContainerDark = Color(0xFF4A1025);
  static const Color onErrorContainerDark = Color(0xFFF8BBD0);
  static const Color switchThumbOffDark = Color(0xFF757575);
  static const Color switchTrackOffDark = Color(0xFF616161);
  static const Color profileBackgroundDark = Color(0xFF121212);
  static const Color appBarBackgroundDark = Color(0xFF1D1D1D);
  static const Color appBarForegroundDark = Color.fromARGB(255, 196, 196, 196);

  /// Font family
  static const String fontFamily = 'Lexend';

  /// Tabular numerals feature for aligned financial numbers and counters.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Helper to apply tabular numerals to a [TextStyle].
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: tabularFigures);

  /// Get category color
  static Color getCategoryColor(Category category) {
    return CategoryManager.getColor(category);
  }

  /// Get the application's light theme with responsive text sizes
  static ThemeData getLightTheme(BuildContext context) =>
      _buildTheme(brightness: Brightness.light, responsive: true);

  /// Get the application's dark theme with responsive text sizes
  static ThemeData getDarkTheme(BuildContext context) =>
      _buildTheme(brightness: Brightness.dark, responsive: true);

  /// Light theme fallback without BuildContext / ScreenUtil scaling
  static ThemeData get lightTheme =>
      _buildTheme(brightness: Brightness.light, responsive: false);

  /// Dark theme fallback without BuildContext / ScreenUtil scaling
  static ThemeData get darkTheme =>
      _buildTheme(brightness: Brightness.dark, responsive: false);

  static ThemeData _buildTheme({
    required Brightness brightness,
    required bool responsive,
  }) {
    final isDark = brightness == Brightness.dark;
    final tokens = isDark ? AppColorTokens.dark : AppColorTokens.light;

    final primary = isDark ? primaryColorDark : primaryColor;
    final secondary = isDark ? secondaryColorDark : secondaryColor;
    final error = isDark ? errorColorDark : errorColor;
    final scaffoldBg = isDark ? backgroundDark : backgroundLight;
    final cardBg = isDark ? cardBackgroundDark : cardBackgroundLight;
    final surfaceVariant = isDark ? surfaceVariantDark : surfaceVariantLight;
    final divider = isDark ? dividerDark : dividerLight;
    final onPrimary = isDark ? lightTextDark : lightTextLight;
    final textPrimary = isDark ? lightTextDark : darkTextLight;
    final onSurface = isDark ? darkTextDark : darkTextLight;
    final greyText = isDark ? greyTextDark : greyTextLight;
    final appBarBg = isDark ? appBarBackgroundDark : appBarBackgroundLight;
    final appBarFg = isDark ? appBarForegroundDark : appBarForegroundLight;
    final inputFill = isDark ? cardBackgroundDark : inputFillLight;
    final secondaryContainer =
        isDark ? secondaryContainerDark : secondaryContainerLight;
    final onSecondaryContainer =
        isDark ? onSecondaryContainerDark : onSecondaryContainerLight;
    final errorContainer = isDark ? errorContainerDark : errorContainerLight;
    final onErrorContainer =
        isDark ? onErrorContainerDark : onErrorContainerLight;
    final switchThumbOff = isDark ? switchThumbOffDark : switchThumbOffLight;
    final switchTrackOff = isDark ? switchTrackOffDark : switchTrackOffLight;

    double sp(double value) => responsive ? value.sp : value;
    double r(double value) => responsive ? value.r : value;
    double h(double value) => responsive ? value.h : value;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: onPrimary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      error: error,
      onError: onPrimary,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      surface: cardBg,
      onSurface: onSurface,
      onSurfaceVariant: greyText,
      surfaceContainerHighest: surfaceVariant,
      outline: divider,
      shadow: tokens.shadow,
    );

    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();

    return baseTheme.copyWith(
      brightness: brightness,
      primaryColor: primary,
      scaffoldBackgroundColor: scaffoldBg,
      canvasColor: scaffoldBg,
      cardColor: cardBg,
      dividerColor: divider,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: appBarFg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        iconTheme: IconThemeData(color: appBarFg),
        actionsIconTheme: IconThemeData(color: appBarFg),
        titleTextStyle: TextStyle(
          fontSize: sp(AppConstants.textSizeXLarge),
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: appBarFg,
          fontFamily: fontFamily,
        ),
      ),
      textTheme: baseTheme.textTheme.copyWith(
        displayLarge: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeGiant),
          fontWeight: FontWeight.bold,
        ),
        displayMedium: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeHuge),
          fontWeight: FontWeight.bold,
        ),
        displaySmall: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeXXLarge),
          fontWeight: FontWeight.w600,
        ),
        headlineLarge: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeXXLarge),
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeXLarge),
          fontWeight: FontWeight.w600,
        ),
        headlineSmall: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeLarge),
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeLarge),
          fontWeight: FontWeight.w500,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
          fontWeight: FontWeight.w500,
        ),
        titleSmall: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeSmall),
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
        ),
        bodyMedium: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
        ),
        bodySmall: TextStyle(
          color: greyText,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeSmall),
        ),
        labelLarge: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
          fontWeight: FontWeight.w500,
        ),
        labelMedium: TextStyle(
          color: greyText,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeSmall),
          fontWeight: FontWeight.w500,
        ),
        labelSmall: TextStyle(
          color: greyText,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeXSmall),
          fontWeight: FontWeight.w500,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r(14)),
          ),
          padding: EdgeInsets.symmetric(vertical: h(AppConstants.spacingMedium)),
          textStyle: TextStyle(
            fontSize: sp(AppConstants.textSizeMedium),
            fontWeight: FontWeight.w600,
            fontFamily: fontFamily,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r(14)),
          ),
          textStyle: TextStyle(
            fontSize: sp(AppConstants.textSizeMedium),
            fontWeight: FontWeight.w600,
            fontFamily: fontFamily,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: TextStyle(
            fontSize: sp(AppConstants.textSizeMedium),
            fontWeight: FontWeight.w600,
            fontFamily: fontFamily,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r(14)),
          borderSide: BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r(14)),
          borderSide: BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r(14)),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r(14)),
          borderSide: BorderSide(color: error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r(14)),
          borderSide: BorderSide(color: error, width: 1.5),
        ),
        filled: true,
        fillColor: inputFill,
        labelStyle: TextStyle(
          color: greyText,
          fontSize: sp(AppConstants.textSizeSmall),
          fontFamily: fontFamily,
        ),
        hintStyle: TextStyle(
          color: greyText.withAlpha((255 * 0.7).toInt()),
          fontSize: sp(AppConstants.textSizeSmall),
          fontFamily: fontFamily,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r(AppConstants.borderRadiusLarge)),
          side: BorderSide(color: divider, width: 1),
        ),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r(20)),
          side: BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeLarge),
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: TextStyle(
          color: onSurface,
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeSmall),
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: divider,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(r(AppConstants.borderRadiusXLarge)),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r(14)),
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeSmall),
          fontWeight: FontWeight.w500,
          color: onPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 0.75,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: tokens.progressTrack,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: greyText,
        indicatorColor: primary,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: sp(AppConstants.textSizeMedium),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return switchThumbOff;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return primary.withAlpha((255 * 0.5).toInt());
          }
          return switchTrackOff;
        }),
      ),
      iconTheme: IconThemeData(
        color: greyText,
        size: sp(AppConstants.iconSizeMedium),
      ),
      primaryIconTheme: IconThemeData(
        color: primary,
        size: sp(AppConstants.iconSizeMedium),
      ),
    );
  }
}
