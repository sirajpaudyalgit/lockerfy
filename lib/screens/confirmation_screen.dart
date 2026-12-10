import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key});

  void _goHome(BuildContext context) {
    context.read<NavProvider>().setTab(0);
    Navigator.of(context).popUntil((r) => r.settings.name == Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final id = routeArg(context);
    final b = id == null ? null : context.watch<BookingProvider>().byId(id);

    if (b == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: EmptyState(
              icon: Icons.error_outline,
              title: 'Booking not found',
              message: 'We could not find this reservation.',
              actionLabel: 'Go home',
              onAction: () => _goHome(context),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    children: [
                      BackHeader(
                        title: 'Reservation',
                        onBack: () => _goHome(context),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: p.greenBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check,
                          size: 36,
                          color: p.freeBorder,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Locker reserved',
                        style: ts(context, 30, w: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      StatusPill(
                        text: 'Payment pending · pay cash on arrival',
                        bg: p.amberBg,
                        fg: p.amber,
                      ),
                      const SizedBox(height: 22),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              Text(
                                'Booking reference',
                                style: ts(context, 16, color: p.muted),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  b.ref,
                                  style: ts(
                                    context,
                                    34,
                                    w: FontWeight.w800,
                                    ls: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Show this to staff. It is a reference, not a receipt.',
                                textAlign: TextAlign.center,
                                style: ts(context, 15, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      RowsCard(
                        rows: [
                          KV('Locker', b.lockerLabel),
                          KV('Time', fmtRangeCompact(b.start, b.end)),
                          KV('Cash to pay', 'NPR ${b.total}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    PrimaryButton(
                      label: 'View booking',
                      onPressed: () {
                        final nav = Navigator.of(context);
                        final navProvider = context.read<NavProvider>();
                        nav.popUntil(
                          (r) => r.settings.name == Routes.home,
                        );
                        navProvider.setTab(2);
                        nav.pushNamed(
                          Routes.booking,
                          arguments: b.id,
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    SecondaryButton(
                      label: 'Get directions',
                      onPressed: () {
                        final loc = context
                            .read<LockerProvider>()
                            .byId(b.locationId);
                        if (loc != null) {
                          showDirectionsSheet(context, loc);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
