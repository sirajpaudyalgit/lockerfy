import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

export 'palette.dart';

extension PaletteContext on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

/// Inter text style helper used everywhere so typography stays consistent.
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
  static ThemeData build(Palette p, Brightness b) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: p.primary, brightness: b)
          .copyWith(primary: p.primary, surface: p.surface),
      scaffoldBackgroundColor: p.bg,
      extensions: [p],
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