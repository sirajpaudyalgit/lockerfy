// Admin panel with three tabs:
// Overview (numbers and feedback), Lockers (add, edit, delete, manage) and Bookings.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/booking.dart';
import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/feedback_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/booking_card.dart';
import 'package:lockerfy/widgets/compartment_tile.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/sheets.dart';
import 'package:lockerfy/widgets/state_views.dart';

const _starColor = Color(0xFFF59E0B);

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;

  /// Asks for confirmation, then signs the admin out.
  Future<void> _logout() async {
    final ok = await confirmLogout(context,
        message: 'You will need to sign in again to open the admin panel.');
    if (!ok || !mounted) return;
    context.read<AuthProvider>().logout();
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthProvider>();

    // Safety net: only the admin may see this screen.
    if (!auth.isAdmin) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: EmptyState(
              icon: Icons.lock_outline,
              title: 'Admin only',
              message: 'Sign in with the admin account to open this panel.',
              actionLabel: 'Go to sign in',
              onAction: () => Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text('Admin panel', style: ts(context, 28, w: FontWeight.w800))),
                  StatusPill(text: 'Admin only', bg: p.primaryTint, fg: p.primaryTintText, size: 14),
                  IconButton(
                    tooltip: 'Log out',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(Icons.logout, color: p.red),
                    onPressed: _logout,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SegmentedTabs(
                labels: const ['Overview', 'Lockers', 'Bookings'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            // IndexedStack keeps all three tabs alive, so search text and scroll positions stay.
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: const [_OverviewTab(), _LockersTab(), _BookingsTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Overview

/// Numbers about locker points, bookings and cash, plus the latest feedback and reports.
class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  /// One summary card with a large value and a label below it.
  Widget _stat(BuildContext context, String label, String value) {
    final p = context.pal;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: ts(context, 26, w: FontWeight.w800)),
            ),
            const SizedBox(height: 2),
            Text(label, style: ts(context, 14, color: p.muted)),
          ],
        ),
      ),
    );
  }

  /// Five stars, filled up to [rating].
  Widget _stars(BuildContext context, int rating) {
    final p = context.pal;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 20, color: i <= rating ? _starColor : p.outline),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final locs = context.watch<LockerProvider>().locations;
    final bookings = context.watch<BookingProvider>().all;
    final fb = context.watch<FeedbackProvider>();

    // Count compartments in all locker points.
    var free = 0, booked = 0, out = 0;
    for (final l in locs) {
      free += l.freeCount();
      booked += l.bookedCount;
      out += l.outCount;
    }
    final total = free + booked + out;
    int count(BookingStatus s) => bookings.where((b) => b.status == s).length;
    final cash = bookings.where((b) => b.cashPaid).fold<int>(0, (sum, b) => sum + b.total);
    final ratings = fb.entries;
    final avg = ratings.isEmpty ? 0.0 : ratings.fold<int>(0, (s, e) => s + e.rating) / ratings.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Row(
          children: [
            Expanded(child: _stat(context, 'Locker points', '${locs.length}')),
            const SizedBox(width: 12),
            Expanded(child: _stat(context, 'Free compartments', '$free of $total')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _stat(context, 'Bookings', '${bookings.length}')),
            const SizedBox(width: 12),
            Expanded(child: _stat(context, 'Cash collected', 'NPR $cash')),
          ],
        ),
        const SizedBox(height: 20),
        Text('Compartments', style: ts(context, 20, w: FontWeight.w800)),
        const SizedBox(height: 10),
        RowsCard(rows: [
          KV('Free', '$free'),
          KV('Booked', '$booked'),
          KV('Out of service', '$out'),
        ]),
        const SizedBox(height: 20),
        Text('Bookings by status', style: ts(context, 20, w: FontWeight.w800)),
        const SizedBox(height: 10),
        RowsCard(rows: [
          KV('Upcoming', '${count(BookingStatus.reserved)}'),
          KV('Active', '${count(BookingStatus.active)}'),
          KV('Done', '${count(BookingStatus.completed)}'),
          KV('Cancelled', '${count(BookingStatus.cancelled)}'),
        ]),
        const SizedBox(height: 20),
        Text('Feedback (${ratings.length})', style: ts(context, 20, w: FontWeight.w800)),
        const SizedBox(height: 10),
        if (ratings.isEmpty)
          Text('No feedback has been saved yet.', style: ts(context, 15, color: p.muted))
        else ...[
          AppCard(
            child: Row(
              children: [
                Text(avg.toStringAsFixed(1), style: ts(context, 30, w: FontWeight.w800)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('average rating from ${ratings.length} ${ratings.length == 1 ? 'entry' : 'entries'}',
                      style: ts(context, 15, color: p.muted)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Only the five newest entries are shown here.
          for (final e in ratings.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _stars(context, e.rating),
                      const SizedBox(height: 2),
                      Text(fmtStamp(e.at), style: ts(context, 13, color: p.muted)),
                      if (e.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(e.comment, style: ts(context, 16, height: 1.35)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 14),
        Text('Issue reports (${fb.issues.length})', style: ts(context, 20, w: FontWeight.w800)),
        const SizedBox(height: 10),
        if (fb.issues.isEmpty)
          Text('No issues have been reported.', style: ts(context, 15, color: p.muted))
        else
          for (final r in fb.issues.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.category, style: ts(context, 17, w: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(r.details, style: ts(context, 15, height: 1.35)),
                      if (r.ref.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Ref ${r.ref}', style: ts(context, 14, color: p.muted)),
                      ],
                      const SizedBox(height: 4),
                      Text(fmtStamp(r.at), style: ts(context, 13, color: p.muted)),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Lockers

/// List of locker points with the actions Manage, Edit and Delete.
class _LockersTab extends StatelessWidget {
  const _LockersTab();

  Future<void> _add(BuildContext context) async {
    final ok = await showAppSheet<bool>(context, builder: (_) => const _LocationSheet());
    if (ok == true && context.mounted) toast(context, 'Locker point added.');
  }

  Future<void> _edit(BuildContext context, LockerLocation loc) async {
    final ok = await showAppSheet<bool>(context, builder: (_) => _LocationSheet(existing: loc));
    if (ok == true && context.mounted) toast(context, 'Changes saved.');
  }

  /// Deletes a locker point after confirmation. It is refused while bookings are open,
  /// because those customers would lose their compartment.
  Future<void> _delete(BuildContext context, LockerLocation loc) async {
    final open = context.read<BookingProvider>().openCountAt(loc.id);
    if (open > 0) {
      toast(context,
          'Cancel or complete the $open open booking${open == 1 ? '' : 's'} at ${loc.name} first.');
      return;
    }
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delete this locker point?', style: ts(ctx, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text('${loc.name} will be removed for all customers. This cannot be undone.',
              style: ts(ctx, 17, color: ctx.pal.muted, height: 1.45)),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Keep locker point', onPressed: () => Navigator.of(ctx).pop(false)),
          const SizedBox(height: 12),
          SecondaryButton(
              label: 'Delete', color: ctx.pal.red, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<LockerProvider>().deleteLocation(loc.id);
    if (!context.mounted) return;
    toast(context, err ?? '${loc.name} deleted.');
  }

  void _manage(BuildContext context, LockerLocation loc) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ManagePage(locationId: loc.id)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final lockers = context.watch<LockerProvider>();
    final locs = lockers.locations;

    // Loading, error, empty (with a demo-data button) or the list of locker points.
    Widget body;
    if (lockers.loading) {
      body = const LoadingList();
    } else if (lockers.error != null) {
      body = ErrorState(message: lockers.error!, onRetry: lockers.resetData);
    } else if (locs.isEmpty) {
      body = EmptyState(
        icon: Icons.window_outlined,
        title: 'No locker points',
        message: 'Add your first locker point, or load the three demo locker points.',
        actionLabel: 'Load demo locker points',
        onAction: () async {
          final err = await context.read<LockerProvider>().seedDemo();
          if (context.mounted) toast(context, err ?? 'Demo locker points added.');
        },
      );
    } else {
      body = Column(
        children: [
          for (final l in locs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.name, style: ts(context, 18, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('${l.address} · ${l.distanceLabel}', style: ts(context, 14, color: p.muted)),
                      Text('Open ${l.openLabel} to ${l.closeLabel}', style: ts(context, 14, color: p.muted)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusPill(text: '${l.freeCount()} free', bg: p.greenBg, fg: p.green, size: 13),
                          StatusPill(text: '${l.bookedCount} booked', bg: p.amberBg, fg: p.amber, size: 13),
                          StatusPill(text: '${l.outCount} out', bg: p.slate, fg: p.slateText, size: 13),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                              child: SecondaryButton(
                                  label: 'Manage', height: 44, onPressed: () => _manage(context, l))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: SecondaryButton(
                                  label: 'Edit', height: 44, onPressed: () => _edit(context, l))),
                          const SizedBox(width: 8),
                          Expanded(
                              child: SecondaryButton(
                                  label: 'Delete',
                                  height: 44,
                                  color: p.red,
                                  onPressed: () => _delete(context, l))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        PrimaryButton(label: 'Add locker point', onPressed: () => _add(context)),
        const SizedBox(height: 16),
        body,
      ],
    );
  }
}

/// Validation helper for text fields: required, minimum and maximum length.
String? _required(String? v, String what, {int min = 3, int max = 60}) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter the $what.';
  if (t.length < min) return 'Use at least $min characters.';
  if (t.length > max) return 'Use at most $max characters.';
  return null;
}

double? _num(String? v) => double.tryParse((v ?? '').trim());

/// Form for adding a new locker point, or editing an existing one ([existing]).
class _LocationSheet extends StatefulWidget {
  const _LocationSheet({this.existing});
  final LockerLocation? existing;

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _distance;
  late final TextEditingController _open;
  late final TextEditingController _close;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // When editing, the fields start with the current values; when adding they are empty.
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _address = TextEditingController(text: e?.address ?? '');
    _distance = TextEditingController(text: e == null ? '' : e.distanceKm.toString());
    _open = TextEditingController(text: e == null ? '' : '${e.openHour}');
    _close = TextEditingController(text: e == null ? '' : '${e.closeHour}');
    _lat = TextEditingController(text: e == null ? '' : e.lat.toString());
    _lng = TextEditingController(text: e == null ? '' : e.lng.toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _distance.dispose();
    _open.dispose();
    _close.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  /// Validates the form, then saves the locker point.
  Future<void> _submit() async {
    if (_busy) return; // ignore double taps
    FocusScope.of(context).unfocus();
    if (!_key.currentState!.validate()) return;
    // The validators guarantee that these values can be parsed.
    final lockers = context.read<LockerProvider>();
    final existing = widget.existing;
    final name = _name.text.trim();
    final address = _address.text.trim();
    final distance = _num(_distance.text)!;
    final open = int.parse(_open.text.trim());
    final close = int.parse(_close.text.trim());
    final lat = _num(_lat.text)!;
    final lng = _num(_lng.text)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = existing == null
        ? await lockers.addLocation(
            name: name,
            address: address,
            distanceKm: distance,
            openHour: open,
            closeHour: close,
            lat: lat,
            lng: lng)
        : await lockers.updateLocation(existing.id,
            name: name,
            address: address,
            distanceKm: distance,
            openHour: open,
            closeHour: close,
            lat: lat,
            lng: lng);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop(true); // tells the caller that saving worked
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final editing = widget.existing != null;
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(editing ? 'Edit locker point' : 'Add locker point', style: ts(context, 24, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('New locker points start with 12 free compartments: 4 small, 4 medium and 4 large.',
              style: ts(context, 15, color: p.muted, height: 1.4)),
          const SizedBox(height: 16),
          AppTextField(
            controller: _name,
            label: 'Name',
            hint: 'Patan Locker Point',
            maxLength: 40,
            autovalidate: true,
            textInputAction: TextInputAction.next,
            validator: (v) => _required(v, 'name', max: 40),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _address,
            label: 'Address',
            hint: 'Mangal Bazaar, Patan',
            maxLength: 60,
            autovalidate: true,
            textInputAction: TextInputAction.next,
            validator: (v) => _required(v, 'address'),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _distance,
            label: 'Distance from city centre (km)',
            hint: '1.5',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autovalidate: true,
            textInputAction: TextInputAction.next,
            validator: (v) {
              final n = _num(v);
              if ((v ?? '').trim().isEmpty) return 'Enter the distance in km.';
              if (n == null) return 'Enter a number such as 1.5.';
              if (n < 0.1 || n > 50) return 'Use a distance between 0.1 and 50 km.';
              return null;
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  controller: _open,
                  label: 'Opens (hour)',
                  hint: '7',
                  keyboardType: TextInputType.number,
                  maxLength: 2,
                  autovalidate: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null) return 'Enter an hour.';
                    if (n < 0 || n > 22) return 'Use 0 to 22.';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: _close,
                  label: 'Closes (hour)',
                  hint: '22',
                  keyboardType: TextInputType.number,
                  maxLength: 2,
                  autovalidate: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null) return 'Enter an hour.';
                    if (n < 1 || n > 24) return 'Use 1 to 24.';
                    // The closing hour must be later than the opening hour.
                    final o = int.tryParse(_open.text.trim());
                    if (o != null && n <= o) return 'Must be after opening.';
                    return null;
                  },
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Text('Hours use the 24-hour clock, for example 7 and 22.',
                style: ts(context, 13, color: p.muted)),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  controller: _lat,
                  label: 'Latitude',
                  hint: '27.7154',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  autovalidate: true,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final n = _num(v);
                    if ((v ?? '').trim().isEmpty) return 'Enter latitude.';
                    if (n == null) return 'Enter a number.';
                    if (n < -90 || n > 90) return 'Use -90 to 90.';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: _lng,
                  label: 'Longitude',
                  hint: '85.3123',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  autovalidate: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) {
                    final n = _num(v);
                    if ((v ?? '').trim().isEmpty) return 'Enter longitude.';
                    if (n == null) return 'Enter a number.';
                    if (n < -180 || n > 180) return 'Use -180 to 180.';
                    return null;
                  },
                ),
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_error!, style: ts(context, 14, color: p.red, w: FontWeight.w600)),
            ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: editing ? 'Save changes' : 'Add locker point',
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Lets the admin switch single compartments between free and out of service.
class _ManagePage extends StatelessWidget {
  const _ManagePage({required this.locationId});
  final String locationId;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final loc = context.watch<LockerProvider>().byId(locationId);

    // The locker point may have been deleted while this page was open.
    if (loc == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(20), child: BackHeader(title: 'Manage compartments')),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.location_off_outlined,
                    title: 'Locker point not found',
                    message: 'This locker point has been removed.',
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const BackHeader(title: 'Manage compartments'),
            const SizedBox(height: 20),
            Text(loc.name, style: ts(context, 24, w: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('Row A small, B medium, C large · ${loc.freeCount()} free · ${loc.bookedCount} booked · ${loc.outCount} out',
                style: ts(context, 14, color: p.muted, height: 1.35)),
            const SizedBox(height: 14),
            const InfoBanner(
              bold: 'Tap a compartment ',
              rest:
                  'to mark it out of service, or tap an out-of-service one to put it back. Booked compartments free up when the booking ends.',
            ),
            const SizedBox(height: 16),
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
                    selected: false,
                    onTap: () async {
                      // Booked compartments cannot be changed; the provider returns a message.
                      final err =
                          await context.read<LockerProvider>().toggleOutOfService(loc.id, c.id);
                      if (err != null && context.mounted) toast(context, err);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Bookings

/// Every booking with a search box, status filter and a cancel action for upcoming ones.
class _BookingsTab extends StatefulWidget {
  const _BookingsTab();

  @override
  State<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<_BookingsTab> {
  final _search = TextEditingController();
  int _filter = 0;

  static const _labels = ['All', 'Upcoming', 'Active', 'Done', 'Cancelled'];
  static const List<BookingStatus?> _statuses = [
    null,
    BookingStatus.reserved,
    BookingStatus.active,
    BookingStatus.completed,
    BookingStatus.cancelled,
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Asks for confirmation, then cancels the booking and frees the compartment.
  Future<void> _cancel(Booking b) async {
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cancel this booking?', style: ts(ctx, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text('${b.ref} for ${b.customerName} will be cancelled and locker ${b.compartmentId} at ${b.locationName} will be released.',
              style: ts(ctx, 17, color: ctx.pal.muted, height: 1.45)),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Keep booking', onPressed: () => Navigator.of(ctx).pop(false)),
          const SizedBox(height: 12),
          SecondaryButton(
              label: 'Cancel booking', color: ctx.pal.red, onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final err = await context.read<BookingProvider>().cancel(b.id, context.read<LockerProvider>());
    if (!mounted) return;
    toast(context, err ?? '${b.ref} cancelled.');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final all = context.watch<BookingProvider>().all;
    // Apply the search text and the selected filter.
    final q = _search.text.trim().toLowerCase();
    final status = _statuses[_filter];
    final items = all.where((b) {
      if (status != null && b.status != status) return false;
      if (q.isEmpty) return true;
      return b.ref.toLowerCase().contains(q) ||
          b.customerName.toLowerCase().contains(q) ||
          b.locationName.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        AppTextField(
          controller: _search,
          hint: 'Search reference, name or location',
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          prefix: Icon(Icons.search, color: p.muted),
          suffix: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Icons.close, color: p.muted),
                  onPressed: () => setState(_search.clear),
                ),
        ),
        const SizedBox(height: 14),
        ChipRow(
          labels: _labels,
          isSelected: (i) => _filter == i,
          onTap: (i) => setState(() => _filter = i),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          const EmptyState(
            icon: Icons.calendar_today_outlined,
            title: 'No bookings',
            message: 'Nothing matches this filter or search.',
          )
        else
          for (final b in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(b.ref, style: ts(context, 17, w: FontWeight.w800))),
                          const SizedBox(width: 8),
                          BookingStatusPill(booking: b),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${b.customerName} · ${b.locationName}',
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(context, 15, color: p.muted)),
                      Text('${b.lockerLabel} · ${dayLabel(b.start)} ${fmtRangeCompact(b.start, b.end)}',
                          style: ts(context, 15, color: p.muted)),
                      const SizedBox(height: 2),
                      Text('${b.cashPaid ? 'Paid' : 'Cash due'} NPR ${b.total}',
                          style: ts(context, 15, w: FontWeight.w700)),
                      // Only upcoming bookings can be cancelled by the admin.
                      if (b.status == BookingStatus.reserved) ...[
                        const SizedBox(height: 12),
                        SecondaryButton(
                            label: 'Cancel booking', height: 44, color: p.red, onPressed: () => _cancel(b)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}