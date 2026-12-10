// Three introduction pages shown once, on the first launch.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/settings_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/logo_mark.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  bool _finishing = false; // blocks double taps on "Get started" and "Skip"

  // Title and description of each page.
  static const _pages = [
    ('Find a locker nearby', 'Browse staffed locker points around Kathmandu and see which compartments are free.'),
    ('Pick a size and time', 'Choose small, medium or large, then decide how many hours you need it.'),
    ('Reserve now. Pay cash on arrival.', 'No card needed. Staff confirm your cash payment at the locker.'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Remembers that onboarding is done, then opens the next screen.
  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    await settings.completeOnboarding();
    if (!mounted) return; // the screen may be gone after the await
    Navigator.of(context).pushReplacementNamed(startRoute(auth));
  }

  void _next() {
    if (_page >= _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final last = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                child: Text('Skip', style: ts(context, 17, w: FontWeight.w700, color: p.primary)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The illustration takes all space that the text does not need.
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: p.primaryTint,
                              borderRadius: BorderRadius.circular(32),
                            ),
                            child: const Center(child: LogoMark(size: 132, boxed: false)),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text('STEP ${i + 1} OF 3',
                            style: ts(context, 14, w: FontWeight.w800, color: p.primary, ls: 0.8)),
                        const SizedBox(height: 8),
                        Text(_pages[i].$1, style: ts(context, 30, w: FontWeight.w800, height: 1.15)),
                        const SizedBox(height: 10),
                        Text(_pages[i].$2, style: ts(context, 17, color: p.muted, height: 1.4)),
                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Page dots: the current page is a wide pill, the others are small dots.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? p.primary : p.outline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: PrimaryButton(label: last ? 'Get started' : 'Next', onPressed: _next),
            ),
          ],
        ),
      ),
    );
  }
}