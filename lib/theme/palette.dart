import 'package:material_ui/material_ui.dart';

@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.hint,
    required this.border,
    required this.outline,
    required this.primary,
    required this.primaryTint,
    required this.primaryTintText,
    required this.slate,
    required this.slateText,
    required this.green,
    required this.greenBg,
    required this.freeBorder,
    required this.amber,
    required this.amberBg,
    required this.red,
    required this.redBg,
    required this.navy,
    required this.warnBg,
    required this.warnBorder,
    required this.warnText,
    required this.mapBg,
    required this.mapRoad,
  });

  final Color bg, surface, ink, muted, hint, border, outline;
  final Color primary, primaryTint, primaryTintText, slate, slateText;
  final Color green, greenBg, freeBorder, amber, amberBg, red, redBg;
  final Color navy, warnBg, warnBorder, warnText, mapBg, mapRoad;

  static const light = Palette(
    bg: Color(0xFFF7F8FA),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF0F172A),
    muted: Color(0xFF475569),
    hint: Color(0xFF6B7280),
    border: Color(0xFFE2E8F0),
    outline: Color(0xFFCBD5E1),
    primary: Color(0xFF2563EB),
    primaryTint: Color(0xFFEFF6FF),
    primaryTintText: Color(0xFF1E3A8A),
    slate: Color(0xFFE2E8F0),
    slateText: Color(0xFF475569),
    green: Color(0xFF166534),
    greenBg: Color(0xFFDCFCE7),
    freeBorder: Color(0xFF15803D),
    amber: Color(0xFF92400E),
    amberBg: Color(0xFFFEF3C7),
    red: Color(0xFFB91C1C),
    redBg: Color(0xFFFEE2E2),
    navy: Color(0xFF0F172A),
    warnBg: Color(0xFFFFF4EA),
    warnBorder: Color(0xFFFDBA74),
    warnText: Color(0xFF9A3412),
    mapBg: Color(0xFFE9EEF6),
    mapRoad: Color(0xFFFFFFFF),
  );

  static const dark = Palette(
    bg: Color(0xFF0B1220),
    surface: Color(0xFF111A2B),
    ink: Color(0xFFF1F5F9),
    muted: Color(0xFF94A3B8),
    hint: Color(0xFF94A3B8),
    border: Color(0xFF243247),
    outline: Color(0xFF33425A),
    primary: Color(0xFF3B82F6),
    primaryTint: Color(0xFF14233F),
    primaryTintText: Color(0xFFBFDBFE),
    slate: Color(0xFF1E293B),
    slateText: Color(0xFFCBD5E1),
    green: Color(0xFF86EFAC),
    greenBg: Color(0xFF0F3320),
    freeBorder: Color(0xFF22C55E),
    amber: Color(0xFFFCD34D),
    amberBg: Color(0xFF3A2E0C),
    red: Color(0xFFF87171),
    redBg: Color(0xFF3B1515),
    navy: Color(0xFF020617),
    warnBg: Color(0xFF2A1B0F),
    warnBorder: Color(0xFF9A5B1A),
    warnText: Color(0xFFFDBA74),
    mapBg: Color(0xFF16233A),
    mapRoad: Color(0xFF0B1220),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) =>
      other is Palette ? (t < 0.5 ? this : other) : this;
}