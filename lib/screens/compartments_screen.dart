import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/compartment_tile.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class CompartmentsScreen extends StatefulWidget {
  const CompartmentsScreen({super.key});

  @override
  State<CompartmentsScreen> createState() => _CompartmentsScreenState();
}

class _CompartmentsScreenState extends State<CompartmentsScreen> {
  bool _showError = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final booking = context.watch<BookingProvider>();
    final loc = booking.draftLocation;

    if (loc == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Select a locker')),
              Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.window_outlined,
                    title: 'No location chosen',
                    message: 'Pick a locker point first.',
                    actionLabel: 'Back to locations',
                    onAction: () => Navigator.of(context).popUntil((r) => r.settings.name == Routes.home),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Only a free compartment can be shown as selected.
    final draft = booking.draftCompartment;
    final selected = (draft != null && draft.status == CompartmentStatus.free) ? draft : null;

    Widget legendItem(Widget swatch, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            swatch,
            const SizedBox(width: 6),
            Text(text, style: ts(context, 14, color: p.muted)),
          ],
        );

    Widget box({Color? fill, Border? border}) => Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(color: fill, border: border, borderRadius: BorderRadius.circular(5)),
        );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BackHeader(title: 'Select a locker'),
                    const SizedBox(height: 18),
                    const StepIndicator(step: 1),
                    const SizedBox(height: 26),
                    Text('Choose a compartment', style: ts(context, 28, w: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('${loc.name} · Row A small, B medium, C large',
                        style: ts(context, 15, color: p.muted, height: 1.3)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        legendItem(box(border: Border.all(color: p.freeBorder, width: 2)), 'Free'),
                        legendItem(box(fill: p.primary), 'Selected'),
                        legendItem(box(fill: p.slate), 'Booked'),
                        legendItem(
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CustomPaint(
                              painter: DashedHatchPainter(color: p.muted, radius: 5, hatch: false),
                            ),
                          ),
                          'Out of service',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.05,
                      children: [
                        for (final c in loc.compartments)
                          CompartmentTile(
                            compartment: c,
                            selected: selected?.id == c.id,
                            onTap: () {
                              if (c.status == CompartmentStatus.free) {
                                setState(() => _showError = false);
                                context.read<BookingProvider>().selectCompartment(c);
                              } else if (c.status == CompartmentStatus.booked) {
                                toast(context, '${c.id} is already booked.');
                              } else {
                                toast(context, '${c.id} is out of service.');
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: p.border),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Your selection', style: ts(context, 15, color: p.muted)),
                                Text(
                                  selected == null ? 'None yet' : '${selected.id} · ${selected.size.label}',
                                  style: ts(context, 21, w: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                          if (selected != null) PricePair(price: selected.size.rate, size: 20),
                        ],
                      ),
                      if (_showError)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('Choose a free compartment to continue.',
                              style: ts(context, 14, color: p.red, w: FontWeight.w600)),
                        ),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: 'Continue',
                        onPressed: () {
                          if (selected == null) {
                            setState(() => _showError = true);
                            return;
                          }
                          Navigator.of(context).pushNamed(Routes.duration);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}