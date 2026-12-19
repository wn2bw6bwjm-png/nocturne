import 'package:flutter/material.dart';

/// Nocturne's design tokens. Monochrome dark surfaces, one lavender accent for
/// active states, progress and primary actions. Album art supplies the colour.
class AppColors {
  static const background = Color(0xFF101116);
  static const surface = Color(0xFF1B1C22);
  static const elevated = Color(0xFF25262D);
  static const divider = Color(0xFF2C2D35);
  static const text = Color(0xFFF1F0F5);
  static const textSecondary = Color(0xFF92919D);

  /// Inactive icons and hints only: too faint for text that must be read.
  static const textMuted = Color(0xFF666570);
  static const accent = Color(0xFFBDA9E8);
  static const onAccent = Color(0xFF1E1830);
  static const danger = Color(0xFFE5938B);
}

class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const page = 20.0;
  static const xl = 24.0;
}

class AppRadius {
  static const art = 6.0;
  static const control = 10.0;
  static const artLarge = 12.0;
  static const sheet = 20.0;
}

class AppSize {
  static const rowHeight = 60.0;
  static const rowArt = 44.0;
  static const shelfArt = 128.0;
  static const headerArt = 200.0;
}

class AppMotion {
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 280);
  static const sheet = Duration(milliseconds: 360);
  static const enter = Curves.easeOutCubic;

  /// Fade-through: the old content is gone before the new one appears, so two
  /// sets of text never show on top of each other.
  static const fadeThrough = Duration(milliseconds: 260);
  static const fadeIn = Interval(0.35, 1, curve: Curves.easeOut);
  static const fadeOut = Interval(0, 0.35, curve: Curves.easeIn);

  /// The same "out" window for AnimatedSwitcher, which runs it in reverse.
  static const switchOut = Interval(0.65, 1, curve: Curves.easeOut);
}

class AppType {
  static const screenTitle = TextStyle(
    fontSize: 24,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    color: AppColors.text,
  );
  static const playerTitle = TextStyle(
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: AppColors.text,
  );
  static const section = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.text,
  );
  static const rowTitle = TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
  );
  static const subtitle = TextStyle(
    fontSize: 15,
    height: 1.35,
    color: AppColors.textSecondary,
  );
  static const meta = TextStyle(
    fontSize: 13,
    height: 1.3,
    color: AppColors.textSecondary,
  );
}

class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      primaryContainer: AppColors.elevated,
      onPrimaryContainer: AppColors.text,
      secondary: AppColors.accent,
      onSecondary: AppColors.onAccent,
      secondaryContainer: AppColors.elevated,
      onSecondaryContainer: AppColors.text,
      tertiary: AppColors.accent,
      onTertiary: AppColors.onAccent,
      error: AppColors.danger,
      onError: AppColors.background,
      surface: AppColors.background,
      onSurface: AppColors.text,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.elevated,
      surfaceContainerHighest: AppColors.elevated,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.textMuted,
      outlineVariant: AppColors.divider,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide.none,
    );
    const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.divider,
      textTheme: base.textTheme
          .copyWith(
            titleLarge: AppType.playerTitle,
            titleMedium: AppType.section,
            bodyLarge: AppType.rowTitle,
          )
          .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.elevated,
        contentTextStyle: AppType.rowTitle,
        elevation: 0,
        shape: rounded,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.elevated,
        shape: rounded,
        textStyle: AppType.rowTitle,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
        dragHandleColor: AppColors.textMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        titleTextStyle: AppType.section,
        contentTextStyle: AppType.subtitle,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.elevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.l,
          vertical: AppSpace.m,
        ),
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: const BorderSide(color: AppColors.accent),
        ),
        hintStyle: AppType.subtitle,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.onAccent
              : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.elevated,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
          shape: rounded,
          textStyle: buttonText,
          overlayColor: Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
          side: const BorderSide(color: AppColors.divider),
          shape: rounded,
          textStyle: buttonText,
          overlayColor: Colors.transparent,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          shape: rounded,
          textStyle: buttonText,
          overlayColor: Colors.transparent,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.text,
          overlayColor: Colors.transparent,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.text,
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpace.page),
        subtitleTextStyle: AppType.meta,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.divider,
      ),
    );
  }
}
