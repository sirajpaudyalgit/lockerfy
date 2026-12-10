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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LockerProvider>().load();
      context.read<ConnectivityProvider>().check();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    return PopScope(
      canPop: nav.tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<NavProvider>().setTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: nav.tab,
          children: const [HomeTab(), ExploreTab(), BookingsTab(), ProfileTab()],
        ),
        bottomNavigationBar: AppBottomNav(
          index: nav.tab,
          onTap: (i) {
            context.read<NavProvider>().setTab(i);
            if (i == 2) context.read<ConnectivityProvider>().check();
          },
        ),
      ),
    );
  }
}