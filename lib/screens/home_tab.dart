import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/models/locker_location.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/location_card.dart';
import 'package:lockerfy/widgets/state_views.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _search = TextEditingController();
  bool _near = true;
  bool _open = false;
  bool _large = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _dirty => _search.text.trim().isNotEmpty || _open || _large;

  void _clear() {
    setState(() {
      _search.clear();
      _open = false;
      _large = false;
      _near = true;
    });
  }

  List<Widget> _cards(List<LockerLocation> list) => [
        for (final l in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LocationCard(
              location: l,
              onTap: () => Navigator.of(context).pushNamed(Routes.location, arguments: l.id),
            ),
          ),
      ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final lockers = context.watch<LockerProvider>();
    final auth = context.watch<AuthProvider>();
    final results = lockers.search(
      query: _search.text,
      openNow: _open,
      largeBags: _large,
      byDistance: _near,
    );
    final saved = results.where((l) => lockers.isSaved(l.id)).toList();
    final nearby = results.where((l) => !lockers.isSaved(l.id)).toList();
    final greeting = auth.firstName.isEmpty ? 'Namaste' : 'Namaste, ${auth.firstName}';

    Widget sectionTitle(String title, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: Text(title, style: ts(context, 22, w: FontWeight.w800))),
              if (trailing != null) trailing,
            ],
          ),
        );

    final sections = <Widget>[];
    if (lockers.loading) {
      sections.addAll([sectionTitle('Nearby'), const LoadingList()]);
    } else if (lockers.error != null) {
      sections.add(ErrorState(message: lockers.error!, onRetry: lockers.resetData));
    } else if (results.isEmpty) {
      sections.add(EmptyState(
        icon: Icons.search_off,
        title: 'No lockers found',
        message: 'Try a different search or turn off a filter.',
        actionLabel: _dirty ? 'Clear filters' : null,
        onAction: _dirty ? _clear : null,
      ));
    } else {
      if (saved.isNotEmpty) {
        sections.add(sectionTitle('Saved'));
        sections.addAll(_cards(saved));
        sections.add(const SizedBox(height: 14));
      }
      sections.add(sectionTitle(
        'Nearby',
        trailing: TextButton(
          onPressed: () => context.read<NavProvider>().setTab(1),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          child: Text('See all', style: ts(context, 17, w: FontWeight.w700, color: p.primary)),
        ),
      ));
      if (nearby.isEmpty) {
        sections.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('All matching locker points are in your saved list.',
              style: ts(context, 15, color: p.muted)),
        ));
      } else {
        sections.addAll(_cards(nearby));
      }
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Text(greeting, style: ts(context, 16, color: p.muted)),
          const SizedBox(height: 6),
          Text('Where do you need a locker?', style: ts(context, 30, w: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 22),
          AppTextField(
            controller: _search,
            hint: 'Search Thamel, Baneshwor...',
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
          const SizedBox(height: 16),
                    ChipRow(
            labels: const ['Near me', 'Open now', 'Large bags'],
            isSelected: (i) => [_near, _open, _large][i],
            onTap: (i) => setState(() {
              if (i == 0) _near = !_near;
              if (i == 1) _open = !_open;
              if (i == 2) _large = !_large;
            }),
          ),
          const SizedBox(height: 18),
          const InfoBanner(
            bold: 'Reserve now, pay cash on arrival.',
            rest: ' Hourly prices in NPR. No card needed.',
          ),
          const SizedBox(height: 26),
          ...sections,
        ],
      ),
    );
  }
}