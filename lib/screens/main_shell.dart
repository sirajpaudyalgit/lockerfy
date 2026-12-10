// The customer's main screen: four tabs with a bottom navigation bar.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/connectivity_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/screens/bookings_tab.dart';
import 'package:lockerfy/screens/explore_tab.dart';
import 'package:lockerfy/screens/home_tab.dart';
import 'package:lockerfy/screens/profile_tab.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    // Run after the first frame, because providers must not notify listeners during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LockerProvider>().load();
      context.read<ConnectivityProvider>().check();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    // The back button returns to the Home tab first and only then closes the app.
    return PopScope(
      canPop: nav.tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<NavProvider>().setTab(0);
      },
      child: Scaffold(
        // IndexedStack keeps every tab alive, so scroll position and search text
        // are not lost when switching tabs.
        body: IndexedStack(
          index: nav.tab,
          children: const [HomeTab(), ExploreTab(), BookingsTab(), ProfileTab()],
        ),
        bottomNavigationBar: AppBottomNav(
          index: nav.tab,
          onTap: (i) {
            context.read<NavProvider>().setTab(i);
            // Re-check the connection when the Bookings tab opens (it has an offline view).
            if (i == 2) context.read<ConnectivityProvider>().check();
          },
        ),
      ),
    );
  }
}