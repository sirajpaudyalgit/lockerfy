// Bottom sheets used across the app: a generic sheet, the log-out confirmation,
// the directions sheet and the support sheet.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/constants.dart';
import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';

/// Opens a rounded bottom sheet with a grab handle. The [builder] provides the content.
/// The sheet moves up with the keyboard and scrolls when the content is tall.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) {
  final p = context.pal;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: p.outline, borderRadius: BorderRadius.circular(3)),
                ),
              ),
              const SizedBox(height: 24),
              builder(ctx),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Asks the user to confirm logging out. Returns true when they choose to log out.
Future<bool> confirmLogout(
  BuildContext context, {
  String message = 'You will need to sign in again to manage your bookings.',
}) async {
  final ok = await showAppSheet<bool>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Log out?', style: ts(ctx, 26, w: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(message, style: ts(ctx, 17, color: ctx.pal.muted, height: 1.45)),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Stay signed in', onPressed: () => Navigator.of(ctx).pop(false)),
        const SizedBox(height: 12),
        SecondaryButton(label: 'Log out', color: ctx.pal.red, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    ),
  );
  return ok == true; // a dismissed sheet (null) counts as "stay signed in"
}

/// Shows where the locker point is. "Copy address" copies the coordinates,
/// which the user can paste into any map app.
Future<void> showDirectionsSheet(BuildContext context, LockerLocation loc) {
  return showAppSheet<void>(
    context,
    builder: (ctx) {
      final p = ctx.pal;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Directions', style: ts(ctx, 24, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(loc.name, style: ts(ctx, 17, w: FontWeight.w700)),
          Text(loc.address, style: ts(ctx, 15, color: p.muted)),
          const SizedBox(height: 14),
          const InfoBanner(
            bold: 'Tap Copy Address',
            rest:
                ' to copy the locker’s coordinates, then paste them into your preferred map app to find its location.',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Copy address',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: loc.coordinates));
              // The context may be gone after the await, so check before using it.
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (context.mounted) toast(context, 'Coordinates copied');
            },
          ),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Close', onPressed: () => Navigator.of(ctx).pop()),
        ],
      );
    },
  );
}

/// Shows the staff desk opening hours with the support phone and email.
Future<void> showSupportSheet(BuildContext context, LockerLocation loc) {
  return showAppSheet<void>(
    context,
    builder: (ctx) {
      final p = ctx.pal;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Support', style: ts(ctx, 24, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('${loc.name} staff desk is open ${loc.openLabel} to ${loc.closeLabel}.',
              style: ts(ctx, 15, color: p.muted, height: 1.4)),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Column(
              children: [
                const _CopyRow(label: 'Phone', value: kSupportPhone),
                Divider(height: 1, color: p.border),
                const _CopyRow(label: 'Email', value: kSupportEmail),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SecondaryButton(label: 'Close', onPressed: () => Navigator.of(ctx).pop()),
        ],
      );
    },
  );
}

/// A label and value with a small copy button. The icon turns into a tick for 1.6 seconds.
class _CopyRow extends StatefulWidget {
  const _CopyRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  State<_CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<_CopyRow> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return; // the sheet may have been closed in the meantime
    setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        Text(widget.label, style: ts(context, 16, color: p.muted)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            widget.value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(context, 16, w: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: _copied ? 'Copied' : 'Copy ${widget.label.toLowerCase()}',
          iconSize: 20,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, color: _copied ? p.green : p.primary),
          onPressed: _copy,
        ),
      ],
    );
  }
}