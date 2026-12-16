import 'package:material_ui/material_ui.dart';

/// Token warna semantik berbasis tema (Light & Dark Mode) sesuai panduan
/// UI/UX Pro Max: warna lembut tidak mencolok, permukaan gelap terdesaturasi,
/// serta kontras teks >= 4.5:1 (WCAG AA) di kedua mode.
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.canvas,
    required this.card,
    required this.softSurface,
    required this.ink,
    required this.mutedInk,
    required this.border,
    required this.brandTeal,
    required this.brandTealText,
    required this.hadir,
    required this.hadirText,
    required this.terlambat,
    required this.terlambatText,
    required this.sakit,
    required this.sakitText,
    required this.izin,
    required this.izinText,
    required this.alpa,
    required this.alpaText,
    required this.pulangAwal,
    required this.pulangAwalText,
  });

  final Color canvas;
  final Color card;
  final Color softSurface;
  final Color ink;
  final Color mutedInk;
  final Color border;
  final Color brandTeal;
  final Color brandTealText;

  final Color hadir;
  final Color hadirText;
  final Color terlambat;
  final Color terlambatText;
  final Color sakit;
  final Color sakitText;
  final Color izin;
  final Color izinText;
  final Color alpa;
  final Color alpaText;
  final Color pulangAwal;
  final Color pulangAwalText;

  static const AppSemanticColors light = AppSemanticColors(
    canvas: Color(0xFFF6F8FB),
    card: Color(0xFFFFFFFF),
    softSurface: Color(0xFFF1F5F9),
    ink: Color(0xFF0F172A),
    mutedInk: Color(0xFF475569),
    border: Color(0xFFE2E8F0),
    brandTeal: Color(0xFF0D9488),
    brandTealText: Color(0xFF0F766E),
    hadir: Color(0xFF16A34A),
    hadirText: Color(0xFF15803D),
    terlambat: Color(0xFFD97706),
    terlambatText: Color(0xFFB45309),
    sakit: Color(0xFFDC2626),
    sakitText: Color(0xFFB91C1C),
    izin: Color(0xFF0284C7),
    izinText: Color(0xFF0369A1),
    alpa: Color(0xFFBE123C),
    alpaText: Color(0xFF9F1239),
    pulangAwal: Color(0xFF0D9488),
    pulangAwalText: Color(0xFF0F766E),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    canvas: Color(0xFF0B1120),
    card: Color(0xFF111827),
    softSurface: Color(0xFF1E293B),
    ink: Color(0xFFF1F5F9),
    mutedInk: Color(0xFF94A3B8),
    border: Color(0xFF283548),
    brandTeal: Color(0xFF2DD4BF),
    brandTealText: Color(0xFF5EEAD4),
    hadir: Color(0xFF22C55E),
    hadirText: Color(0xFF86EFAC),
    terlambat: Color(0xFFF59E0B),
    terlambatText: Color(0xFFFCD34D),
    sakit: Color(0xFFF87171),
    sakitText: Color(0xFFFCA5A5),
    izin: Color(0xFF38BDF8),
    izinText: Color(0xFF7DD3FC),
    alpa: Color(0xFFFB7185),
    alpaText: Color(0xFFFDA4AF),
    pulangAwal: Color(0xFF2DD4BF),
    pulangAwalText: Color(0xFF5EEAD4),
  );

  static AppSemanticColors of(BuildContext context) {
    return Theme.of(context).extension<AppSemanticColors>() ?? light;
  }

  @override
  AppSemanticColors copyWith({
    Color? canvas,
    Color? card,
    Color? softSurface,
    Color? ink,
    Color? mutedInk,
    Color? border,
    Color? brandTeal,
    Color? brandTealText,
    Color? hadir,
    Color? hadirText,
    Color? terlambat,
    Color? terlambatText,
    Color? sakit,
    Color? sakitText,
    Color? izin,
    Color? izinText,
    Color? alpa,
    Color? alpaText,
    Color? pulangAwal,
    Color? pulangAwalText,
  }) {
    return AppSemanticColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      softSurface: softSurface ?? this.softSurface,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      border: border ?? this.border,
      brandTeal: brandTeal ?? this.brandTeal,
      brandTealText: brandTealText ?? this.brandTealText,
      hadir: hadir ?? this.hadir,
      hadirText: hadirText ?? this.hadirText,
      terlambat: terlambat ?? this.terlambat,
      terlambatText: terlambatText ?? this.terlambatText,
      sakit: sakit ?? this.sakit,
      sakitText: sakitText ?? this.sakitText,
      izin: izin ?? this.izin,
      izinText: izinText ?? this.izinText,
      alpa: alpa ?? this.alpa,
      alpaText: alpaText ?? this.alpaText,
      pulangAwal: pulangAwal ?? this.pulangAwal,
      pulangAwalText: pulangAwalText ?? this.pulangAwalText,
    );
  }

  @override
  AppSemanticColors lerp(covariant AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      softSurface: Color.lerp(softSurface, other.softSurface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      border: Color.lerp(border, other.border, t)!,
      brandTeal: Color.lerp(brandTeal, other.brandTeal, t)!,
      brandTealText: Color.lerp(brandTealText, other.brandTealText, t)!,
      hadir: Color.lerp(hadir, other.hadir, t)!,
      hadirText: Color.lerp(hadirText, other.hadirText, t)!,
      terlambat: Color.lerp(terlambat, other.terlambat, t)!,
      terlambatText: Color.lerp(terlambatText, other.terlambatText, t)!,
      sakit: Color.lerp(sakit, other.sakit, t)!,
      sakitText: Color.lerp(sakitText, other.sakitText, t)!,
      izin: Color.lerp(izin, other.izin, t)!,
      izinText: Color.lerp(izinText, other.izinText, t)!,
      alpa: Color.lerp(alpa, other.alpa, t)!,
      alpaText: Color.lerp(alpaText, other.alpaText, t)!,
      pulangAwal: Color.lerp(pulangAwal, other.pulangAwal, t)!,
      pulangAwalText: Color.lerp(pulangAwalText, other.pulangAwalText, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static final ThemeData light = _buildTheme(
        brightness: Brightness.light,
        tokens: AppSemanticColors.light,
      );

  static final ThemeData dark = _buildTheme(
        brightness: Brightness.dark,
        tokens: AppSemanticColors.dark,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppSemanticColors tokens,
  }) {
    final isDark = brightness == Brightness.dark;
    final primaryAction =
        isDark ? const Color(0xFF14B8A6) : tokens.brandTeal;
    final onPrimary = isDark ? const Color(0xFF042F2E) : Colors.white;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0D9488),
      brightness: brightness,
      primary: primaryAction,
      onPrimary: onPrimary,
      surface: tokens.card,
      onSurface: tokens.ink,
      outline: tokens.border,
      outlineVariant: tokens.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      extensions: [tokens],
      dividerColor: tokens.border,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.card,
        foregroundColor: tokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: tokens.border)),
      ),
      cardTheme: CardThemeData(
        color: tokens.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.border),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.65 : 0.42),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.softSurface,
        hintStyle: TextStyle(color: tokens.mutedInk, fontSize: 13),
        labelStyle: TextStyle(color: tokens.mutedInk, fontSize: 13),
        helperStyle: TextStyle(color: tokens.mutedInk, fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.brandTeal, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.brandTeal.withValues(alpha: isDark ? 0.2 : 0.14),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? tokens.brandTealText : tokens.mutedInk,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? tokens.brandTealText : tokens.mutedInk,
          );
        }),
      ),
    );
  }
}
