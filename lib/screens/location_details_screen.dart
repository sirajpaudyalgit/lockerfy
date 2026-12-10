// Details of one locker point: address, opening time, directions, support and prices.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

/// Asks the user to sign in before reserving. Used by this screen and the review screen.
Future<void> showGuestDialog(BuildContext context) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.pal.surface,
      title: Text('Account needed', style: ts(ctx, 20, w: FontWeight.w800)),
      content: Text('Sign in or create an account to reserve a locker.', style: ts(ctx, 15, height: 1.4)),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Not now')),
        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Sign in')),
      ],
    ),
  );
  if (go == true && context.mounted) {
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false);
  }
}

class LocationDetailsScreen extends StatelessWidget {
  const LocationDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // The location id is passed as the route argument.
    final id = routeArg(context);
    final lockers = context.watch<LockerProvider>();
    final loc = id == null ? null : lockers.byId(id);

    // The locker point may have been deleted by the admin while this screen was open.
    if (loc == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Location')),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.location_off_outlined,
                    title: 'Location not found',
                    message: 'This locker point is no longer available.',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final saved = lockers.isSaved(loc.id);

    /// Starts the reservation flow after checking the account, connection and free space.
    Future<void> select() async {
      final auth = context.read<AuthProvider>();
      if (!auth.isSignedIn) {
        await showGuestDialog(context);
        return;
      }
      if (!context.read<ConnectivityProvider>().online) {
        toast(context, 'You are offline. New reservations need internet.');
        return;
      }
      if (loc.freeCount() == 0) {
        toast(context, 'No compartments are free at this location right now.');
        return;
      }
      context.read<BookingProvider>().startDraft(loc);
      Navigator.of(context).pushNamed(Routes.compartments);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // The scrolling content takes all space above the fixed bottom bar.
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  Row(
                    children: [
                      const BackSquare(),
                      const Spacer(),
                      // Bookmark button: saves or removes this locker point.
                      Tooltip(
                        message: saved ? 'Remove from saved locations' : 'Save location',
                        child: Material(
                          color: p.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: p.border),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              final now = context.read<LockerProvider>().toggleSaved(loc.id);
                              toast(context, now ? 'Saved to your locations' : 'Removed from saved locations');
                            },
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(saved ? Icons.bookmark : Icons.bookmark_border,
                                  color: saved ? p.primary : p.ink),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(loc.name, style: ts(context, 28, w: FontWeight.w800, height: 1.15)),
                  const SizedBox(height: 6),
                  Text('${loc.address} · ${loc.distanceLabel}', style: ts(context, 15, color: p.muted)),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusPill(text: loc.openLine, bg: p.greenBg, fg: p.green, size: 14),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                            label: 'Directions', height: 48, onPressed: () => showDirectionsSheet(context, loc)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SecondaryButton(
                            label: 'Support', height: 48, onPressed: () => showSupportSheet(context, loc)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text('Sizes and prices', style: ts(context, 20, w: FontWeight.w800)),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Column(
                      children: [
                        // One row per size, with a divider between the rows.
                        for (var i = 0; i < SizeKind.values.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: p.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${SizeKind.values[i].label} · ${SizeKind.values[i].examples}',
                                    style: ts(context, 16, color: p.muted),
                                  ),
                                ),
                                Text('NPR ${SizeKind.values[i].rate}/hr',
                                    style: ts(context, 16, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Fixed bottom bar with the starting price and the main action.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('From', style: ts(context, 14, color: p.muted)),
                      PricePair(price: loc.minRate, size: 20),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: PrimaryButton(label: 'Select locker', onPressed: select)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}