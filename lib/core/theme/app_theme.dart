import 'package:flutter/material.dart';

/// The kinds of thing the assistant can file. Each owns a slip colour so the
/// kind reads at a glance without repeating its name.
enum ItemKind { event, task, expense, memory, document, note }

ItemKind kindForAction(String action) {
  final a = action.toLowerCase();
  if (a.contains('calendar') || a.contains('event')) return ItemKind.event;
  if (a.contains('task') || a.contains('plan')) return ItemKind.task;
  if (a.contains('expense')) return ItemKind.expense;
  if (a.contains('memory') || a.contains('remember') || a.contains('forget')) {
    return ItemKind.memory;
  }
  if (a.contains('doc')) return ItemKind.document;
  return ItemKind.note;
}

extension ItemKindLabel on ItemKind {
  String get label => switch (this) {
    ItemKind.event => 'Event',
    ItemKind.task => 'Task',
    ItemKind.expense => 'Expense',
    ItemKind.memory => 'Memory',
    ItemKind.document => 'Document',
    ItemKind.note => 'Note',
  };

  IconData get icon => switch (this) {
    ItemKind.event => Icons.event_outlined,
    ItemKind.task => Icons.check_box_outlined,
    ItemKind.expense => Icons.receipt_long_outlined,
    ItemKind.memory => Icons.bookmark_border_rounded,
    ItemKind.document => Icons.description_outlined,
    ItemKind.note => Icons.notes_rounded,
  };
}

/// Colours and type that belong to the specimen-label system and have no
/// Material colour role of their own.
@immutable
class Specimen extends ThemeExtension<Specimen> {
  const Specimen({
    required this.event,
    required this.task,
    required this.expense,
    required this.memory,
    required this.document,
    required this.note,
    required this.stamp,
    required this.label,
    required this.pending,
    required this.critical,
    required this.warning,
    required this.calm,
  });

  final Color event;
  final Color task;
  final Color expense;
  final Color memory;
  final Color document;
  final Color note;

  /// Filing stamp red.
  final Color stamp;

  /// The label surface (white on the board).
  final Color label;

  /// Dashed outline of a label still waiting for the user.
  final Color pending;

  /// Priority/state colours, used only where they carry meaning.
  final Color critical;
  final Color warning;
  final Color calm;

  Color kind(ItemKind k) => switch (k) {
    ItemKind.event => event,
    ItemKind.task => task,
    ItemKind.expense => expense,
    ItemKind.memory => memory,
    ItemKind.document => document,
    ItemKind.note => note,
  };

  static Specimen of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<Specimen>() ??
        (theme.brightness == Brightness.dark
            ? AppTheme._darkSpecimen
            : AppTheme._lightSpecimen);
  }

  @override
  Specimen copyWith() => this;

  @override
  Specimen lerp(Specimen? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Specimen(
      event: l(event, other.event),
      task: l(task, other.task),
      expense: l(expense, other.expense),
      memory: l(memory, other.memory),
      document: l(document, other.document),
      note: l(note, other.note),
      stamp: l(stamp, other.stamp),
      label: l(label, other.label),
      pending: l(pending, other.pending),
      critical: l(critical, other.critical),
      warning: l(warning, other.warning),
      calm: l(calm, other.calm),
    );
  }
}

/// Central design system: herbarium specimen labels on archival board.
class AppTheme {
  AppTheme._();

  static const String sans = 'Atkinson';
  static const String typed = 'CourierPrime';

  // ── Geometry (8 dp grid) ─────────────────────────────────────────────────
  static const double radiusS = 6;
  static const double radiusM = 12;
  static const double radiusL = 16;
  static const double radiusXL = 28;
  static const double radiusPill = 999;

  // ── Palettes ─────────────────────────────────────────────────────────────
  static const _lightSpecimen = Specimen(
    event: Color(0xFF3F6383),
    task: Color(0xFF4A6B35),
    expense: Color(0xFF8A6238),
    memory: Color(0xFF7A4A6C),
    document: Color(0xFF34706A),
    note: Color(0xFF66664A),
    stamp: Color(0xFFB0352A),
    label: Color(0xFFFFFFFF),
    pending: Color(0xFF8A948C),
    critical: Color(0xFFB3261E),
    warning: Color(0xFF9A6A00),
    calm: Color(0xFF4A6B35),
  );

  static const _darkSpecimen = Specimen(
    event: Color(0xFF93B4D2),
    task: Color(0xFFA3C28C),
    expense: Color(0xFFD5AE7E),
    memory: Color(0xFFD1A2C3),
    document: Color(0xFF8CC4BC),
    note: Color(0xFFBDBD95),
    stamp: Color(0xFFF2927F),
    label: Color(0xFF1C211E),
    pending: Color(0xFF768078),
    critical: Color(0xFFF2B8B5),
    warning: Color(0xFFE8C26B),
    calm: Color(0xFFA3C28C),
  );

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2E4A25),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD3DDC8),
    onPrimaryContainer: Color(0xFF15240F),
    secondary: Color(0xFF8A6238),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF0E2D0),
    onSecondaryContainer: Color(0xFF3A2610),
    tertiary: Color(0xFFB0352A),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFADAD4),
    onTertiaryContainer: Color(0xFF410702),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: Color(0xFFF4F5F0),
    onSurface: Color(0xFF1F2A24),
    onSurfaceVariant: Color(0xFF545E57),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEEF0E9),
    surfaceContainer: Color(0xFFE9ECE4),
    surfaceContainerHigh: Color(0xFFE3E7DE),
    surfaceContainerHighest: Color(0xFFDDE2D7),
    outline: Color(0xFF8A948C),
    outlineVariant: Color(0xFFD6DBD1),
    inverseSurface: Color(0xFF2C3530),
    onInverseSurface: Color(0xFFEFF2EC),
    inversePrimary: Color(0xFFA3C28C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    surfaceTint: Colors.transparent,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFB2CF9C),
    onPrimary: Color(0xFF1B3010),
    primaryContainer: Color(0xFF314727),
    onPrimaryContainer: Color(0xFFD3E9C2),
    secondary: Color(0xFFD5AE7E),
    onSecondary: Color(0xFF3F2A0F),
    secondaryContainer: Color(0xFF5A4223),
    onSecondaryContainer: Color(0xFFF7DEC0),
    tertiary: Color(0xFFF2927F),
    onTertiary: Color(0xFF5B140B),
    tertiaryContainer: Color(0xFF7A2A20),
    onTertiaryContainer: Color(0xFFFFDAD3),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Color(0xFF121614),
    onSurface: Color(0xFFE2E7E0),
    onSurfaceVariant: Color(0xFFA9B3AB),
    surfaceContainerLowest: Color(0xFF0D100E),
    surfaceContainerLow: Color(0xFF171B19),
    surfaceContainer: Color(0xFF1B201D),
    surfaceContainerHigh: Color(0xFF232926),
    surfaceContainerHighest: Color(0xFF2B322E),
    outline: Color(0xFF768078),
    outlineVariant: Color(0xFF353D38),
    inverseSurface: Color(0xFFE2E7E0),
    onInverseSurface: Color(0xFF2C3530),
    inversePrimary: Color(0xFF2E4A25),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    surfaceTint: Colors.transparent,
  );

  static ThemeData get light => _build(_lightScheme, _lightSpecimen);
  static ThemeData get dark => _build(_darkScheme, _darkSpecimen);

  /// Typed field keys on a label: WHAT, WHEN, AMOUNT.
  static TextStyle typedKey(BuildContext context) => TextStyle(
    fontFamily: typed,
    fontWeight: FontWeight.w700,
    fontSize: 11.5,
    letterSpacing: 0.9,
    height: 1.6,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  /// Figures (times, amounts) in tabular form.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextTheme _textTheme(Color ink, Color muted) {
    TextStyle s(double size, FontWeight w, {Color? c, double? h, double? ls}) =>
        TextStyle(
          fontFamily: sans,
          fontSize: size,
          fontWeight: w,
          color: c ?? ink,
          height: h,
          letterSpacing: ls,
        );
    return TextTheme(
      displaySmall: s(36, FontWeight.w700, h: 1.15, ls: -0.6),
      headlineLarge: s(32, FontWeight.w700, h: 1.2, ls: -0.5),
      headlineMedium: s(28, FontWeight.w700, h: 1.2, ls: -0.4),
      headlineSmall: s(24, FontWeight.w700, h: 1.25, ls: -0.2),
      titleLarge: s(22, FontWeight.w700, h: 1.3),
      titleMedium: s(16, FontWeight.w700, h: 1.4),
      titleSmall: s(14, FontWeight.w700, h: 1.4),
      bodyLarge: s(16, FontWeight.w400, h: 1.5),
      bodyMedium: s(14, FontWeight.w400, h: 1.45, c: muted),
      bodySmall: s(12, FontWeight.w400, h: 1.4, c: muted),
      labelLarge: s(14, FontWeight.w700, h: 1.3),
      labelMedium: s(12, FontWeight.w600, h: 1.3),
      labelSmall: s(11, FontWeight.w600, h: 1.3, c: muted),
    );
  }

  static ThemeData _build(ColorScheme cs, Specimen sp) {
    final text = _textTheme(cs.onSurface, cs.onSurfaceVariant);
    final shapeM = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusM),
    );
    const pill = StadiumBorder();
    const btnPad = EdgeInsets.symmetric(horizontal: 20, vertical: 12);
    final btnText = text.labelLarge;

    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      fontFamily: sans,
      textTheme: text,
      extensions: [sp],
      scaffoldBackgroundColor: cs.surface,
      canvasColor: cs.surface,
      cardColor: sp.label,
      disabledColor: cs.onSurfaceVariant.withValues(alpha: 0.6),
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: cs.onSurfaceVariant),
      ),
      iconTheme: IconThemeData(color: cs.onSurfaceVariant, size: 22),
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: sp.label,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusM),
          side: BorderSide(color: cs.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: cs.onSurfaceVariant,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 12,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surfaceContainerLow,
        indicatorColor: cs.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium!.copyWith(
            color: s.contains(WidgetState.selected)
                ? cs.onSurface
                : cs.onSurfaceVariant,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected)
                ? cs.onPrimaryContainer
                : cs.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cs.surfaceContainerLow,
        indicatorColor: cs.primaryContainer,
        elevation: 0,
        selectedIconTheme: IconThemeData(
          size: 24,
          color: cs.onPrimaryContainer,
        ),
        unselectedIconTheme: IconThemeData(
          size: 24,
          color: cs.onSurfaceVariant,
        ),
        selectedLabelTextStyle: text.labelMedium!.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: text.labelMedium!.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: sp.label,
        hintStyle: text.bodyLarge!.copyWith(color: cs.onSurfaceVariant),
        labelStyle: text.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: BorderSide(color: cs.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pill,
          padding: btnPad,
          minimumSize: const Size(48, 48),
          textStyle: btnText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          elevation: 0,
          shape: pill,
          padding: btnPad,
          minimumSize: const Size(48, 48),
          textStyle: btnText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurface,
          side: BorderSide(color: cs.outline),
          shape: pill,
          padding: btnPad,
          minimumSize: const Size(48, 48),
          textStyle: btnText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          shape: pill,
          minimumSize: const Size(48, 48),
          textStyle: btnText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusL),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: sp.label,
        selectedColor: cs.primaryContainer,
        side: BorderSide(color: cs.outlineVariant),
        labelStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: cs.primaryContainer,
          selectedForegroundColor: cs.onPrimaryContainer,
          textStyle: text.labelLarge,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
        ),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXL),
        ),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: sp.label,
        surfaceTintColor: Colors.transparent,
        shape: shapeM,
        textStyle: text.bodyLarge,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cs.inverseSurface,
        contentTextStyle: text.bodyMedium!.copyWith(
          color: cs.onInverseSurface,
        ),
        actionTextColor: cs.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusS),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: cs.surfaceContainerHighest,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? null : cs.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? cs.onSurface
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(cs.surface),
        side: BorderSide(color: cs.onSurface, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }

  // ── Priority helpers ──────────────────────────────────────────────────────
  static Color priorityColor(BuildContext context, dynamic priority) {
    final sp = Specimen.of(context);
    final cs = Theme.of(context).colorScheme;
    final name = priority.toString().split('.').last.toLowerCase();
    switch (name) {
      case 'low':
        return cs.onSurfaceVariant;
      case 'high':
        return sp.warning;
      case 'critical':
        return sp.critical;
      default:
        return sp.calm;
    }
  }
}
