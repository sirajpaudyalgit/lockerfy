// Reusable surfaces: cards, rows of details, status pills, prices and banners.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';

/// White rounded card with a thin border. Becomes tappable when [onTap] is given.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Material(
      color: color ?? p.surface,
      clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the rounded corners
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// One label/value pair for [RowsCard]. [big] shows the value in a large size (prices).
class KV {
  const KV(this.label, this.value, {this.big = false});
  final String label;
  final String value;
  final bool big;
}

/// A card that lists label/value rows separated by thin lines.
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.rows});
  final List<KV> rows;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(rows[i].label, style: ts(context, 16, color: p.muted)),
                  const SizedBox(width: 12),
                  // Expanded + ellipsis stops long values from overflowing.
                  Expanded(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: rows[i].big
                          ? ts(context, 26, w: FontWeight.w800)
                          : ts(context, 16, w: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small rounded label such as "6 free" or "Payment pending".
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text, required this.bg, required this.fg, this.size = 13});
  final String text;
  final Color bg;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: ts(context, size, w: FontWeight.w700, color: fg)),
    );
  }
}

/// Price in the form "NPR 40/hr" (a bold amount and a lighter unit).
class PricePair extends StatelessWidget {
  const PricePair({super.key, required this.price, this.size = 17, this.unit = '/hr'});
  final int price;
  final double size;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'NPR $price', style: ts(context, size, w: FontWeight.w800)),
        TextSpan(text: unit, style: ts(context, size - 3, w: FontWeight.w500, color: context.pal.muted)),
      ]),
    );
  }
}

/// Light blue information box. The [bold] part is shown in bold, followed by [rest].
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.bold, required this.rest});
  final String bold;
  final String rest;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: p.primaryTint, borderRadius: BorderRadius.circular(20)),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: bold, style: ts(context, 15, w: FontWeight.w800, color: p.primaryTintText, height: 1.35)),
          TextSpan(text: rest, style: ts(context, 15, color: p.primaryTintText, height: 1.35)),
        ]),
      ),
    );
  }
}

/// Shows a short message at the bottom of the screen and replaces any message already shown.
void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}