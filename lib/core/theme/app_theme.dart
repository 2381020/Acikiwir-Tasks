import 'package:flutter/material.dart';

/// Centralized spacing scale (4dp base grid).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Centralized corner radii.
class AppRadius {
  const AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// Centralized interaction/animation durations.
class AppDurations {
  const AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
}

/// Centralized component dimensions.
class AppSizes {
  const AppSizes._();

  static const double touchTarget = 48;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double navHeight = 64;
}

/// Royal Blue & Clean Light Theme
class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Poppins';

  static ThemeData? _lightCache;
  static ThemeData? _darkCache;

  static ThemeData light() =>
      _lightCache ??= _build(_lightScheme, UrgencyColors.light);
  static ThemeData dark() =>
      _darkCache ??= _build(_darkScheme, UrgencyColors.dark);

  /// Light Mode Color Scheme - Royal Blue & Clean White
  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDBEAFE),
    onPrimaryContainer: Color(0xFF1E3A5F),
    secondary: Color(0xFF1D4ED8),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDBEAFE),
    onSecondaryContainer: Color(0xFF1E3A5F),
    tertiary: Color(0xFF64748B),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF1F5F9),
    onTertiaryContainer: Color(0xFF334155),
    error: Color(0xFFDC2626),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF7F1D1D),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0F172A),
    onSurfaceVariant: Color(0xFF64748B),
    surfaceContainerLowest: Color(0xFFF8FAFC),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFF8FAFC),
    surfaceContainerHigh: Color(0xFFF1F5F9),
    surfaceContainerHighest: Color(0xFFE2E8F0),
    outline: Color(0xFFE2E8F0),
    outlineVariant: Color(0xFFF1F5F9),
    inverseSurface: Color(0xFF0F172A),
    onInverseSurface: Color(0xFFF8FAFC),
    inversePrimary: Color(0xFF93C5FD),
    shadow: Colors.black12,
    scrim: Colors.black12,
    surfaceTint: Colors.transparent,
  );

  /// Dark Mode Color Scheme - Royal Blue & Clean Navy
  /// Background is not pure black but dark navy for comfort.
  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF60A5FA),
    onPrimary: Color(0xFF0F172A),
    primaryContainer: Color(0xFF1E3A5F),
    onPrimaryContainer: Color(0xFFDBEAFE),
    secondary: Color(0xFF93C5FD),
    onSecondary: Color(0xFF0F172A),
    secondaryContainer: Color(0xFF1E3A5F),
    onSecondaryContainer: Color(0xFFDBEAFE),
    tertiary: Color(0xFF94A3B8),
    onTertiary: Color(0xFF0F172A),
    tertiaryContainer: Color(0xFF334155),
    onTertiaryContainer: Color(0xFFE2E8F0),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF7F1D1D),
    onErrorContainer: Color(0xFFFEE2E2),
    surface: Color(0xFF1E293B),
    onSurface: Color(0xFFF8FAFC),
    onSurfaceVariant: Color(0xFF94A3B8),
    surfaceContainerLowest: Color(0xFF0F172A),
    surfaceContainerLow: Color(0xFF1E293B),
    surfaceContainer: Color(0xFF293548),
    surfaceContainerHigh: Color(0xFF334155),
    surfaceContainerHighest: Color(0xFF3E4C63),
    outline: Color(0xFF334155),
    outlineVariant: Color(0xFF293548),
    inverseSurface: Color(0xFFF8FAFC),
    onInverseSurface: Color(0xFF0F172A),
    inversePrimary: Color(0xFF2563EB),
    shadow: Colors.black26,
    scrim: Colors.black12,
    surfaceTint: Colors.transparent,
  );

  static ThemeData _build(ColorScheme scheme, UrgencyColors urgency) {
    final isLight = scheme.brightness == Brightness.light;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor:
          isLight ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
      // InkRipple is much cheaper than InkSparkle's per-tap shader, which is
      // a common source of dropped frames on lower-end phones.
      splashFactory: InkRipple.splashFactory,
    );
    final text = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    // Tuned for Poppins' wider proportions and tall x-height while keeping
    // small meta text comfortably readable on mobile and desktop.
    TextStyle? size(
      TextStyle? s,
      double px, {
      FontWeight? weight,
      double spacing = 0,
      double? height,
    }) =>
        s?.copyWith(
          fontFamily: fontFamily,
          fontSize: px,
          fontWeight: weight,
          letterSpacing: spacing,
          height: height,
        );
    final textTheme = text.copyWith(
      displaySmall: size(text.displaySmall, 34,
          weight: FontWeight.w600, spacing: -0.5, height: 1.18),
      headlineMedium: size(text.headlineMedium, 28,
          weight: FontWeight.w600, spacing: -0.4, height: 1.2),
      headlineSmall: size(text.headlineSmall, 23,
          weight: FontWeight.w600, spacing: -0.25, height: 1.25),
      titleLarge: size(text.titleLarge, 20,
          weight: FontWeight.w600, spacing: -0.15, height: 1.3),
      titleMedium: size(text.titleMedium, 16,
          weight: FontWeight.w600, spacing: 0, height: 1.35),
      titleSmall: size(text.titleSmall, 14.5,
          weight: FontWeight.w600, spacing: 0, height: 1.35),
      bodyLarge: size(text.bodyLarge, 15.5, height: 1.45),
      bodyMedium: size(text.bodyMedium, 14, height: 1.45),
      bodySmall: size(text.bodySmall, 12.5, height: 1.4),
      labelLarge:
          size(text.labelLarge, 14, weight: FontWeight.w600, spacing: 0.1),
      labelMedium:
          size(text.labelMedium, 12.5, weight: FontWeight.w500, spacing: 0.15),
      labelSmall:
          size(text.labelSmall, 11.5, weight: FontWeight.w500, spacing: 0.2),
    );

    final cardColor = scheme.surface;
    final radius = BorderRadius.circular(AppRadius.lg);
    const tabular = [FontFeature.tabularFigures()];
    final softShadow = scheme.shadow.withValues(
      alpha: scheme.brightness == Brightness.light ? 0.05 : 0.18,
    );
    final palette = isLight ? BrandPalette.light : BrandPalette.dark;

    return base.copyWith(
      textTheme: textTheme.copyWith(
        displaySmall: textTheme.displaySmall?.copyWith(fontFeatures: tabular),
        headlineMedium:
            textTheme.headlineMedium?.copyWith(fontFeatures: tabular),
        labelLarge: textTheme.labelLarge?.copyWith(fontFeatures: tabular),
        labelMedium: textTheme.labelMedium?.copyWith(fontFeatures: tabular),
      ),
      extensions: [urgency, palette],
      appBarTheme: AppBarTheme(
        backgroundColor:
            isLight ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: softShadow,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shadowColor: softShadow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline,
        thickness: 0.5,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary,
        indicatorShape: const StadiumBorder(),
        height: AppSizes.navHeight,
        elevation: 0,
        shadowColor: softShadow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 1,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        extendedTextStyle: textTheme.labelLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppSizes.touchTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, AppSizes.touchTarget),
          side: BorderSide(color: scheme.outline, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: scheme.surface,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          foregroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: scheme.outline, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle:
              textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
          visualDensity: VisualDensity.compact,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(color: scheme.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outline, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: softShadow,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: softShadow,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        constraints: const BoxConstraints(maxWidth: 560),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shadowColor: softShadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
    );
  }
}

/// Calm brand surfaces used for page headers and the lock screen.
class BrandPalette extends ThemeExtension<BrandPalette> {
  const BrandPalette({
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.soft,
  });

  final Color hero;
  final Color onHero;
  final Color onHeroMuted;
  final Color soft;

  static BrandPalette on(BuildContext context) =>
      Theme.of(context).extension<BrandPalette>()!;

  static const light = BrandPalette(
    hero: Color(0xFFDBEAFE),
    onHero: Color(0xFF1E3A5F),
    onHeroMuted: Color(0xB31E3A5F),
    soft: Color(0xFFF8FAFC),
  );

  static const dark = BrandPalette(
    hero: Color(0xFF1E3A5F),
    onHero: Color(0xFFDBEAFE),
    onHeroMuted: Color(0xB3DBEAFE),
    soft: Color(0xFF0F172A),
  );

  @override
  BrandPalette copyWith({
    Color? hero,
    Color? onHero,
    Color? onHeroMuted,
    Color? soft,
  }) =>
      BrandPalette(
        hero: hero ?? this.hero,
        onHero: onHero ?? this.onHero,
        onHeroMuted: onHeroMuted ?? this.onHeroMuted,
        soft: soft ?? this.soft,
      );

  @override
  BrandPalette lerp(BrandPalette? other, double t) {
    if (other == null) return this;
    return BrandPalette(
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
    );
  }
}

/// Deadline urgency levels, shared by personal and group tasks.
enum Urgency { overdue, today, soon, later, none, done }

class UrgencyStyle {
  const UrgencyStyle({
    required this.stripe,
    required this.background,
    required this.foreground,
  });

  /// Left-edge stripe on a task card.
  final Color stripe;

  /// Pill background.
  final Color background;

  /// Pill text / countdown text.
  final Color foreground;
}

class UrgencyColors extends ThemeExtension<UrgencyColors> {
  const UrgencyColors(this.styles);

  final Map<Urgency, UrgencyStyle> styles;

  UrgencyStyle of(Urgency u) => styles[u]!;

  static UrgencyColors on(BuildContext context) =>
      Theme.of(context).extension<UrgencyColors>()!;

  static const light = UrgencyColors({
    Urgency.overdue: UrgencyStyle(
      stripe: Color(0xFFDC2626),
      background: Color(0xFFFEE2E2),
      foreground: Color(0xFF991B1B),
    ),
    Urgency.today: UrgencyStyle(
      stripe: Color(0xFFEA580C),
      background: Color(0xFFFFEDD5),
      foreground: Color(0xFF9A3412),
    ),
    Urgency.soon: UrgencyStyle(
      stripe: Color(0xFFD97706),
      background: Color(0xFFFEF3C7),
      foreground: Color(0xFF92400E),
    ),
    Urgency.later: UrgencyStyle(
      stripe: Color(0xFF60A5FA),
      background: Color(0xFFDBEAFE),
      foreground: Color(0xFF1D4ED8),
    ),
    Urgency.none: UrgencyStyle(
      stripe: Color(0xFFCBD5E1),
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF64748B),
    ),
    Urgency.done: UrgencyStyle(
      stripe: Color(0xFFCBD5E1),
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF94A3B8),
    ),
  });

  static const dark = UrgencyColors({
    Urgency.overdue: UrgencyStyle(
      stripe: Color(0xFFF87171),
      background: Color(0xFF3F1D1D),
      foreground: Color(0xFFFCA5A5),
    ),
    Urgency.today: UrgencyStyle(
      stripe: Color(0xFFFB923C),
      background: Color(0xFF431407),
      foreground: Color(0xFFFDBA74),
    ),
    Urgency.soon: UrgencyStyle(
      stripe: Color(0xFFFBBF24),
      background: Color(0xFF451A03),
      foreground: Color(0xFFFCD34D),
    ),
    Urgency.later: UrgencyStyle(
      stripe: Color(0xFF60A5FA),
      background: Color(0xFF1E3A5F),
      foreground: Color(0xFF93C5FD),
    ),
    Urgency.none: UrgencyStyle(
      stripe: Color(0xFF475569),
      background: Color(0xFF1E293B),
      foreground: Color(0xFF94A3B8),
    ),
    Urgency.done: UrgencyStyle(
      stripe: Color(0xFF334155),
      background: Color(0xFF1E293B),
      foreground: Color(0xFF64748B),
    ),
  });

  @override
  UrgencyColors copyWith({Map<Urgency, UrgencyStyle>? styles}) =>
      UrgencyColors(styles ?? this.styles);

  @override
  UrgencyColors lerp(UrgencyColors? other, double t) {
    if (other == null) return this;
    return UrgencyColors({
      for (final u in Urgency.values)
        u: UrgencyStyle(
          stripe: Color.lerp(of(u).stripe, other.of(u).stripe, t)!,
          background: Color.lerp(of(u).background, other.of(u).background, t)!,
          foreground: Color.lerp(of(u).foreground, other.of(u).foreground, t)!,
        ),
    });
  }
}
