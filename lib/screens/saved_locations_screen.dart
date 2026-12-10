// Lists the locker points that the customer saved with the bookmark button.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/location_card.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';
import 'package:lockerfy/widgets/state_views.dart';

class SavedLocationsScreen extends StatelessWidget {
  const SavedLocationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lockers = context.watch<LockerProvider>();
    final saved = lockers.savedLocations;

    // Loading, error, empty or the list of saved locker points.
    Widget body;
    if (lockers.loading) {
      body = const LoadingList();
    } else if (lockers.error != null) {
      body = ErrorState(message: lockers.error!, onRetry: lockers.resetData);
    } else if (saved.isEmpty) {
      body = const EmptyState(
        icon: Icons.bookmark_border,
        title: 'No saved locations',
        message: 'Tap the bookmark on a location page to save it here.',
      );
    } else {
      body = Column(
        children: [
          for (final l in saved)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LocationCard(
                location: l,
                onTap: () => Navigator.of(context).pushNamed(Routes.location, arguments: l.id),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const BackHeader(title: 'Saved locations'),
            const SizedBox(height: 20),
            Text('Your saved lockers', style: ts(context, 28, w: FontWeight.w800)),
            const SizedBox(height: 16),
            body,
          ],
        ),
      ),
    );
  }
}