// Step 2 of the reservation: choose how long the locker is needed.
// Shows the start and end time and the estimated cash total.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class DurationScreen extends StatelessWidget {
  const DurationScreen({super.key});

  /// The quick duration choices in hours. "Custom" opens a dialog.
  static const _options = [1, 2, 4, 8];

  /// Asks for a custom number of hours (1 to 24).
  Future<void> _custom(BuildContext context) async {
    final provider = context.read<BookingProvider>();
    final hours = await showDialog<int>(
      context: context,
      builder: (_) => _CustomHoursDialog(initial: provider.draftHours),
    );
    if (hours == null || !context.mounted) return;
    provider.setHours(hours, custom: true);
  }

  /// Lets the customer change the start time. A time in the past moves to tomorrow.
  Future<void> _pickStart(BuildContext context) async {
    final provider = context.read<BookingProvider>();
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(provider.draftStart),
    );
    if (t == null || !context.mounted) return;
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    if (d.isBefore(now.subtract(const Duration(minutes: 1)))) {
      d = d.add(const Duration(days: 1));
      toast(context, 'That time has passed, so your start is set for tomorrow.');
    }
    provider.setStart(d);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = context.watch<BookingProvider>();
    final comp = b.draftCompartment;
    final loc = b.draftLocation;

    // Safety net: this screen needs a compartment chosen on the previous screen.
    if (comp == null || loc == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Storage duration')),
              Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.schedule,
                    title: 'No locker selected',
                    message: 'Choose a compartment first.',
                    actionLabel: 'Back',
                    onAction: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hours = b.draftHours;
    // "Custom" is highlighted when the hours are not one of the quick choices.
    final isCustom = b.customHours || !_options.contains(hours);

    // One duration chip. Expanded gives all five chips the same width.
    Widget chip(String label, bool selected, VoidCallback onTap) => Expanded(
          child: Semantics(
            button: true,
            selected: selected,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? p.primary : p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? p.primary : p.outline, width: 1.5),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: ts(context, 17, w: FontWeight.w700, color: selected ? Colors.white : p.ink)),
                ),
              ),
            ),
          ),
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
                    const BackHeader(title: 'Storage duration'),
                    const SizedBox(height: 18),
                    const StepIndicator(step: 2),
                    const SizedBox(height: 26),
                    Text('How long do you need it?', style: ts(context, 28, w: FontWeight.w800, height: 1.15)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        for (final h in _options) ...[
                          chip('$h h', !isCustom && hours == h,
                              () => context.read<BookingProvider>().setHours(h)),
                          const SizedBox(width: 8),
                        ],
                        chip('Custom', isCustom, () => _custom(context)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Start and end time. Tapping the card opens the time picker.
                    AppCard(
                      onTap: () => _pickStart(context),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Start', style: ts(context, 15, color: p.muted)),
                                Text(fmtTime(b.draftStart), style: ts(context, 22, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_forward, size: 20, color: p.muted),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('End', style: ts(context, 15, color: p.muted)),
                                Text(fmtTime(b.draftEnd), style: ts(context, 22, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text('Tap the card to change the start time (${dayLabel(b.draftStart)}).',
                          style: ts(context, 13, color: p.muted)),
                    ),
                    const SizedBox(height: 12),
                    // Cost breakdown: rate x hours = estimated total.
                    AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('${comp.size.label} locker ${comp.id}',
                                      style: ts(context, 16, color: p.muted)),
                                ),
                                Text('NPR ${comp.size.rate}/hr', style: ts(context, 16, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: p.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(child: Text('Duration', style: ts(context, 16, color: p.muted))),
                                Text('× ${fmtDuration(hours)}', style: ts(context, 16, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: p.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Text('Estimated total', style: ts(context, 18, w: FontWeight.w800)),
                                ),
                                Text('NPR ${b.draftTotal}', style: ts(context, 26, w: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('You pay in cash at the locker. The final amount is confirmed by staff on arrival.',
                        style: ts(context, 15, color: p.muted, height: 1.4)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: PrimaryButton(
                label: 'Review reservation',
                onPressed: () => Navigator.of(context).pushNamed(Routes.review),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog for a custom number of hours. Returns the hours, or null if cancelled.
class _CustomHoursDialog extends StatefulWidget {
  const _CustomHoursDialog({required this.initial});
  final int initial;

  @override
  State<_CustomHoursDialog> createState() => _CustomHoursDialogState();
}

class _CustomHoursDialogState extends State<_CustomHoursDialog> {
  final _key = GlobalKey<FormState>();
  final TextEditingController _c = TextEditingController(); // starts empty; the hint explains the input

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.pal.surface,
      title: Text('Custom duration', style: ts(context, 20, w: FontWeight.w800)),
      content: Form(
        key: _key,
        // mainAxisSize.min makes the dialog only as tall as the field (no empty space).
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _c,
              label: 'Hours (1 to 24)',
              hint: 'e.g. 3',
              keyboardType: TextInputType.number,
              maxLength: 2,
              autovalidate: true,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null) return 'Enter a whole number of hours.';
                if (n < 1 || n > 24) return 'Choose between 1 and 24 hours.';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (_key.currentState!.validate()) Navigator.of(context).pop(int.parse(_c.text.trim()));
          },
          child: const Text('Set'),
        ),
      ],
    );
  }
}