// The Lockerfy logo: a 2 x 2 grid of lockers with a map pin on one tile.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';

/// [boxed] draws the logo on a blue rounded square (splash screen).
/// Otherwise the tiles are drawn directly on the background.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 88, this.boxed = true});
  final double size;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const navy = Color(0xFF0F172A);
    // All measurements scale with [size], so the logo looks the same at any size.
    final pad = boxed ? size * 0.19 : 0.0;
    final gap = size * 0.07;
    final radius = size * (boxed ? 0.09 : 0.14);
    final tile = boxed ? Colors.white : p.primary;

    Widget box(Color c, {Widget? child}) => Expanded(
          child: Container(
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(radius)),
            child: child,
          ),
        );

    final pin = Center(child: Icon(Icons.location_on, color: Colors.white, size: size * (boxed ? 0.26 : 0.3)));

    // The logo is decoration only, so screen readers skip it.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(pad),
        decoration: boxed
            ? BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(size * 0.27))
            : null,
        child: Column(
          children: [
            Expanded(child: Row(children: [box(tile), SizedBox(width: gap), box(tile)])),
            SizedBox(height: gap),
            Expanded(child: Row(children: [box(tile), SizedBox(width: gap), box(navy, child: pin)])),
          ],
        ),
      ),
    );
  }
}