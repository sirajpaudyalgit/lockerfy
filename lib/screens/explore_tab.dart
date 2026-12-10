// Explore tab: search and filter every locker point by compartment size.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/settings_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/location_card.dart';
import 'package:lockerfy/widgets/state_views.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _search = TextEditingController();
  int _sizeIndex = 0; // 0 All, 1 Small, 2 Medium, 3 Large

  static const _sizeLabels = ['All', 'Small', 'Medium', 'Large'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The selected size, or null for "All".
  SizeKind? get _size => _sizeIndex == 0 ? null : SizeKind.values[_sizeIndex - 1];

  bool get _dirty => _search.text.trim().isNotEmpty || _sizeIndex != 0;

  /// Asks for permission to use the location. Distances stay the demo values.
  Future<void> _enableLocation() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.pal.surface,
        title: Text('Use your location?', style: ts(ctx, 20, w: FontWeight.w800)),
        content: Text('Lockerfy would sort lockers by distance from you. Demo distances stay the same.',
            style: ts(ctx, 15, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Not now')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Allow')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<SettingsProvider>().setLocationOn(true);
    if (!mounted) return; // check again after the second await
    toast(context, 'Location enabled (demo distances)');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final lockers = context.watch<LockerProvider>();
    final settings = context.watch<SettingsProvider>();
    final results = lockers.search(query: _search.text, size: _size);

    // Decide what the list area shows: loading, error, empty or the locker cards.
    Widget list;
    if (lockers.loading) {
      list = const LoadingList();
    } else if (lockers.error != null) {
      list = ErrorState(message: lockers.error!, onRetry: lockers.resetData);
    } else if (results.isEmpty) {
      list = EmptyState(
        icon: Icons.search_off,
        title: 'No lockers found',
        message: 'Try another search or size.',
        actionLabel: _dirty ? 'Clear filters' : null,
        onAction: _dirty
            ? () => setState(() {
                  _search.clear();
                  _sizeIndex = 0;
                })
            : null,
      );
    } else {
      list = Column(
        children: [
          for (final l in results)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LocationCard(
                location: l,
                showIcon: false,
                size: _size, // price and free count follow the selected size
                onTap: () => Navigator.of(context).pushNamed(Routes.location, arguments: l.id),
              ),
            ),
        ],
      );
    }

    return SafeArea(
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Text('Explore', style: ts(context, 28, w: FontWeight.w800)),
          const SizedBox(height: 16),
          AppTextField(
            controller: _search,
            hint: 'Search Kathmandu',
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            suffix: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: Icon(Icons.close, color: p.muted),
                    onPressed: () => setState(_search.clear),
                  ),
          ),
          const SizedBox(height: 14),
          // Yellow notice while location is off (the default).
          if (!settings.locationOn) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              decoration: BoxDecoration(color: p.amberBg, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Location is off. Showing central Kathmandu.',
                        style: ts(context, 15, color: p.amber, height: 1.35)),
                  ),
                  TextButton(
                    onPressed: _enableLocation,
                    style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                    child: Text('Enable',
                        style: ts(context, 16, w: FontWeight.w700, color: p.amber).copyWith(
                            decoration: TextDecoration.underline, decorationColor: p.amber)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          ChipRow(
            labels: _sizeLabels,
            isSelected: (i) => _sizeIndex == i,
            onTap: (i) => setState(() => _sizeIndex = i),
          ),
          const SizedBox(height: 14),
          list,
        ],
      ),
    );
  }
}