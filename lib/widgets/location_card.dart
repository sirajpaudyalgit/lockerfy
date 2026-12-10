// Card for one locker point in the Home, Explore and Saved lists.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';

class LocationCard extends StatelessWidget {
  const LocationCard({
    super.key,
    required this.location,
    required this.onTap,
    this.showIcon = true,
    this.size,
  });

  final LockerLocation location;
  final VoidCallback onTap;

  /// Home shows a small locker icon; Explore does not.
  final bool showIcon;

  /// When a size filter is active, the price and free count refer to that size only.
  final SizeKind? size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final free = location.freeCount(size);
    final rate = size?.rate ?? location.minRate;
    // One clear sentence for screen readers instead of many separate texts.
    return Semantics(
      button: true,
      label:
          '${location.name}, ${location.distanceLabel}, ${location.openLine}, NPR $rate per hour, $free free',
      child: AppCard(
        onTap: onTap,
        padding: EdgeInsets.symmetric(horizontal: showIcon ? 14 : 16, vertical: showIcon ? 14 : 12),
        child: ExcludeSemantics(
          child: Row(
            children: [
              if (showIcon) ...[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: p.primaryTint, borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.window_outlined, color: p.primary, size: 26),
                ),
                const SizedBox(width: 14),
              ],
              // Name and details take the remaining width; long names wrap or end with "...".
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(location.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(context, 16, w: FontWeight.w700, height: 1.2)),
                    const SizedBox(height: 2),
                    Text('${location.distanceLabel} · ${location.openLine}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(context, 13, color: p.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PricePair(price: rate),
                  const SizedBox(height: 4),
                  StatusPill(
                    text: free == 0 ? 'Full' : '$free free',
                    bg: free == 0 ? p.redBg : p.greenBg,
                    fg: free == 0 ? p.red : p.green,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}