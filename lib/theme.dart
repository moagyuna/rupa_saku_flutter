import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warna ekstra di luar ColorScheme Material. Nilainya disalin dari variabel
/// CSS di file HTML (:root dan mode gelap).
@immutable
class RsColors extends ThemeExtension<RsColors> {
  const RsColors({
    required this.surface2,
    required this.line,
    required this.muted,
    required this.mint,
    required this.mintSoft,
    required this.green,
    required this.greenInk,
    required this.purpleInk,
    required this.purpleSoft,
    required this.wa,
    required this.danger,
    required this.dangerSoft,
    required this.hero1,
    required this.hero2,
    required this.hero3,
  });

  final Color surface2, line, muted, mint, mintSoft, green, greenInk;
  final Color purpleInk, purpleSoft, wa, danger, dangerSoft;
  final Color hero1, hero2, hero3;

  static const light = RsColors(
    surface2: Color(0xFFF4F1FA),
    line: Color(0xFFE8E3F2),
    muted: Color(0xFF6F6890),
    mint: Color(0xFFBDF3DA),
    mintSoft: Color(0xFFE4FAF0),
    green: Color(0xFF3FB68B),
    greenInk: Color(0xFF1E7A5D),
    purpleInk: Color(0xFF6B49B8),
    purpleSoft: Color(0xFFEEE6FB),
    wa: Color(0xFF1FA855),
    danger: Color(0xFFC93B5E),
    dangerSoft: Color(0xFFFBE4EA),
    hero1: Color(0xFFBDF3DA),
    hero2: Color(0xFFD5ECF0),
    hero3: Color(0xFFDCCBF7),
  );

  static const dark = RsColors(
    surface2: Color(0xFF282345),
    line: Color(0xFF382F62),
    muted: Color(0xFFAAA4CC),
    mint: Color(0xFF2A5E50),
    mintSoft: Color(0xFF1B3A38),
    green: Color(0xFF5FD3A8),
    greenInk: Color(0xFF8BE8C4),
    purpleInk: Color(0xFFC9B4F5),
    purpleSoft: Color(0xFF2C2552),
    wa: Color(0xFF3DD27C),
    danger: Color(0xFFFF8FAA),
    dangerSoft: Color(0xFF43202D),
    hero1: Color(0xFF1F4A44),
    hero2: Color(0xFF2A3A5E),
    hero3: Color(0xFF41306E),
  );

  @override
  RsColors copyWith() => this;
  @override
  RsColors lerp(ThemeExtension<RsColors>? other, double t) {
    if (other is! RsColors) return this;
    return RsColors(
      surface2: Color.lerp(surface2, other.surface2, t)!,
      line: Color.lerp(line, other.line, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenInk: Color.lerp(greenInk, other.greenInk, t)!,
      purpleInk: Color.lerp(purpleInk, other.purpleInk, t)!,
      purpleSoft: Color.lerp(purpleSoft, other.purpleSoft, t)!,
      wa: Color.lerp(wa, other.wa, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      hero1: Color.lerp(hero1, other.hero1, t)!,
      hero2: Color.lerp(hero2, other.hero2, t)!,
      hero3: Color.lerp(hero3, other.hero3, t)!,
    );
  }
}

extension RsTheme on BuildContext {
  RsColors get rs => Theme.of(this).extension<RsColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: dark ? const Color(0xFFA98AE8) : const Color(0xFF9F7BDD),
    onPrimary: dark ? const Color(0xFF1B1236) : Colors.white,
    secondary: dark ? const Color(0xFF5FD3A8) : const Color(0xFF3FB68B),
    onSecondary: const Color(0xFF10382C),
    error: dark ? const Color(0xFFFF8FAA) : const Color(0xFFC93B5E),
    onError: Colors.white,
    surface: dark ? const Color(0xFF1F1B38) : Colors.white,
    onSurface: dark ? const Color(0xFFF2EFFC) : const Color(0xFF2B2350),
  );

  // Judul pakai Fredoka, isi pakai Nunito (sama seperti di HTML).
  final base = GoogleFonts.nunitoTextTheme();
  final text = base
      .copyWith(
        displayLarge: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        displayMedium: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        displaySmall: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        headlineLarge: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        headlineMedium: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        headlineSmall: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        titleLarge: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
        titleMedium: GoogleFonts.fredoka(fontWeight: FontWeight.w500),
      )
      .apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        dark ? const Color(0xFF15122A) : const Color(0xFFFBFAF6),
    textTheme: text,
    extensions: [dark ? RsColors.dark : RsColors.light],
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
            color: dark ? const Color(0xFF382F62) : const Color(0xFFE8E3F2)),
      ),
    ),
    // Tombol pil seperti .btn di HTML
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        side: BorderSide(
            width: 2,
            color: dark ? const Color(0xFF382F62) : const Color(0xFFE8E3F2)),
        textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
            color: dark ? const Color(0xFF382F62) : const Color(0xFFE8E3F2)),
      ),
    ),
  );
}
