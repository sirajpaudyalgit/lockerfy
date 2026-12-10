// Step 3 of the reservation: the customer reviews the booking, accepts the
// cash-payment terms and confirms.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/screens/location_details_screen.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _accepted = true; // the terms checkbox is ticked by default (as in the design)
  bool _termsError = false;
  bool _busy = false; // true while the reservation is being saved

  /// Checks everything, then creates the booking.
  /// Three results: success, "compartment just taken", or an error message.
  Future<void> _confirm() async {
    if (_busy) return; // ignore double taps
    if (!_accepted) {
      setState(() => _termsError = true);
      return;
    }
    final auth = context.read<AuthProvider>();
    if (!auth.isSignedIn) {
      await showGuestDialog(context);
      return;
    }
    if (!mounted) return;
    if (!context.read<ConnectivityProvider>().online) {
      toast(context, 'You are offline. New reservations need internet.');
      return;
    }
    // Read everything from the context BEFORE the first await below.
    final bookings = context.read<BookingProvider>();
    final lockers = context.read<LockerProvider>();
    final name = auth.displayName;
    setState(() => _busy = true);
    // Short pause so the loading spinner is visible.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    final res = await bookings.confirm(lockers, name);
    if (!mounted) return;
    setState(() => _busy = false);
    final nav = Navigator.of(context);
    if (res.booking != null) {
      // pushReplacement removes the review screen, so Back does not return to it.
      nav.pushReplacementNamed(Routes.confirmation, arguments: res.booking!.id);
    } else if (res.taken) {
      nav.pushNamed(Routes.taken);
    } else {
      toast(context, res.error ?? 'Something went wrong. Please choose a locker again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = context.watch<BookingProvider>();
    final comp = b.draftCompartment;
    final loc = b.draftLocation;

    // Safety net: this screen needs a finished draft from the previous steps.
    if (comp == null || loc == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Review reservation')),
              Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Nothing to review',
                    message: 'Start by choosing a locker.',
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
                    const BackHeader(title: 'Review reservation'),
                    const SizedBox(height: 18),
                    const StepIndicator(step: 3),
                    const SizedBox(height: 26),
                    Text('Almost there', style: ts(context, 28, w: FontWeight.w800)),
                    const SizedBox(height: 16),
                    RowsCard(rows: [
                      KV('Location', loc.name),
                      KV('Locker', '${comp.id} · ${comp.size.label}'),
                      KV('Time', fmtRangeFull(b.draftStart, b.draftEnd)),
                      KV('Duration', fmtDuration(b.draftHours)),
                    ]),
                    const SizedBox(height: 14),
                    // Orange box that explains that cash is the only payment method.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.warnBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.warnBorder, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ONLY PAYMENT METHOD',
                              style: ts(context, 14, w: FontWeight.w800, color: p.warnText, ls: 0.6)),
                          const SizedBox(height: 4),
                          Text('Pay cash at the locker', style: ts(context, 20, w: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text('Staff confirm your payment when you arrive. This booking is not paid until then.',
                              style: ts(context, 15, color: p.warnText, height: 1.4)),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text('Estimated cash', style: ts(context, 16, color: p.warnText)),
                              ),
                              Text('NPR ${b.draftTotal}', style: ts(context, 34, w: FontWeight.w800)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Terms checkbox, drawn by hand to match the design.
                    Semantics(
                      checked: _accepted,
                      label: 'I accept the cash payment and cancellation terms',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() {
                          _accepted = !_accepted;
                          _termsError = false;
                        }),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: _accepted ? p.primary : p.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _accepted ? p.primary : p.outline, width: 2),
                                ),
                                child: _accepted
                                    ? const Icon(Icons.check, size: 18, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text('I accept the cash payment and cancellation terms',
                                    style: ts(context, 16, height: 1.3)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_termsError)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, left: 42),
                        child: Text('Please accept the terms to continue.',
                            style: ts(context, 14, color: p.red, w: FontWeight.w600)),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: PrimaryButton(label: 'Confirm reservation', loading: _busy, onPressed: _confirm),
            ),
          ],
        ),
      ),
    );
  }
}