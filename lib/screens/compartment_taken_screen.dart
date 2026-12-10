// Shown when someone else reserved the chosen compartment first.
// Offers up to three free compartments as alternatives.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class CompartmentTakenScreen extends StatelessWidget {
  const CompartmentTakenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = context.watch<BookingProvider>();
    final loc = b.draftLocation;
    final taken = b.draftCompartment;

    // Build the list of alternatives: free compartments, same size first.
    final alternatives = <Compartment>[];
    if (loc != null) {
      final free = loc.compartments
          .where((c) => c.status == CompartmentStatus.free && c.id != taken?.id)
          .toList();
      free.sort((a, c) {
        final sameA = a.size == taken?.size ? 0 : 1;
        final sameC = c.size == taken?.size ? 0 : 1;
        return sameA != sameC ? sameA.compareTo(sameC) : a.id.compareTo(c.id);
      });
      alternatives.addAll(free.take(3));
    }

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
                    const SizedBox(height: 26),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(color: p.amberBg, shape: BoxShape.circle),
                        child: Icon(Icons.error_outline, size: 38, color: p.amber),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text('Compartment just taken',
                          textAlign: TextAlign.center, style: ts(context, 28, w: FontWeight.w800)),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        '${taken?.id ?? 'That compartment'} was reserved by someone else while you were choosing. Nothing was charged.',
                        textAlign: TextAlign.center,
                        style: ts(context, 17, color: p.muted, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('Available instead', style: ts(context, 20, w: FontWeight.w800)),
                    const SizedBox(height: 12),
                    if (alternatives.isEmpty)
                      Text('No other compartments are free right now.', style: ts(context, 15, color: p.muted))
                    else
                      for (final c in alternatives)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            onTap: () {
                              // Select the alternative and go straight to the duration step.
                              // The stack is cleared back to the compartments screen.
                              context.read<BookingProvider>().selectCompartment(c);
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                Routes.duration,
                                (r) => r.settings.name == Routes.compartments,
                              );
                            },
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('${c.id} · ${c.size.label}',
                                      style: ts(context, 17, w: FontWeight.w800)),
                                ),
                                PricePair(price: c.size.rate, size: 17),
                              ],
                            ),
                          ),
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
                    label: 'Choose another compartment',
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.settings.name == Routes.compartments),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'Back to locations',
                    onPressed: () => Navigator.of(context).popUntil((r) => r.settings.name == Routes.home),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}