// One compartment tile of the locker grid, and the painter for out-of-service tiles.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/theme/app_theme.dart';

/// Draws a dashed rounded border, with optional diagonal lines inside.
/// Used for "Out of service" tiles and for the legend symbol.
class DashedHatchPainter extends CustomPainter {
  DashedHatchPainter({required this.color, required this.radius, this.hatch = true});
  final Color color;
  final double radius;
  final bool hatch;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    if (hatch) {
      // Diagonal lines, clipped to the rounded rectangle.
      canvas.save();
      canvas.clipRRect(rrect);
      final hatchPaint = Paint()
        ..color = color.withValues(alpha: 0.3)
        ..strokeWidth = 1.2;
      for (double x = -size.height; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), hatchPaint);
      }
      canvas.restore();
    }
    // Dashed border: draw the outline in short pieces (6 px line, 4 px gap).
    final borderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..addRRect(rrect.deflate(1));
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), borderPaint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedHatchPainter old) =>
      old.color != color || old.radius != radius || old.hatch != hatch;
}

/// Shows the id and state of a compartment: Free, Selected, Booked or Out.
class CompartmentTile extends StatelessWidget {
  const CompartmentTile({
    super.key,
    required this.compartment,
    required this.selected,
    required this.onTap,
  });

  final Compartment compartment;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Color bg;
    Color fg;
    Border? border;
    String sub;
    var out = false;

    // The selected tile is blue; otherwise the look depends on the status.
    if (selected) {
      bg = p.primary;
      fg = Colors.white;
      sub = 'Selected';
    } else {
      switch (compartment.status) {
        case CompartmentStatus.free:
          bg = p.surface;
          fg = p.ink;
          border = Border.all(color: p.freeBorder, width: 2);
          sub = 'Free';
        case CompartmentStatus.booked:
          bg = p.slate;
          fg = p.slateText;
          sub = 'Booked';
        case CompartmentStatus.out:
          bg = Colors.transparent;
          fg = p.slateText;
          sub = 'Out';
          out = true;
      }
    }

    Widget tile = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18), border: border),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(compartment.id, style: ts(context, 19, w: FontWeight.w800, color: fg)),
            const SizedBox(height: 2),
            Text(sub, style: ts(context, 14, w: FontWeight.w500, color: fg)),
          ],
        ),
      ),
    );

    if (out) {
      tile = CustomPaint(
        painter: DashedHatchPainter(color: p.muted, radius: 18),
        child: tile,
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '${compartment.id}, ${compartment.size.label}, $sub',
      child: ExcludeSemantics(
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: tile),
      ),
    );
  }
}