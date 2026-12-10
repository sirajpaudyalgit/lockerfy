// Theme setup and the text-style helper used by every screen.

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

export 'palette.dart';

/// Short access to the palette: context.pal.primary, context.pal.muted, ...
extension PaletteContext on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

/// Builds an Inter text style so the typography stays consistent in the whole app.
/// [tabular] makes all digits the same width (used by the countdown timer).
TextStyle ts(
  BuildContext context,
  double size, {
  FontWeight w = FontWeight.w400,
  Color? color,
  double? height,
  double? ls,
  bool tabular = false,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: w,
    color: color ?? context.pal.ink,
    height: height,
    letterSpacing: ls,
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  );
}

class AppTheme {
  /// Creates a Material 3 theme from a palette (light or dark).
  static ThemeData build(Palette p, Brightness b) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: p.primary, brightness: b)
          .copyWith(primary: p.primary, surface: p.surface),
      scaffoldBackgroundColor: p.bg,
      extensions: [p], // makes the palette available through context.pal
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.navy,
        contentTextStyle: GoogleFonts.inter(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: p.border,
    );
  }
}