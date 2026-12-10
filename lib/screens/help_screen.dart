// Help and support: searchable FAQ and a button to report an issue.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _q = TextEditingController();
  int? _open; // index of the open question, or null when all are closed

  // Each entry is a question and its answer.
  static const _faq = [
    ('How do I reserve a locker?',
        'Pick a location, choose a free compartment, choose how long you need it, then confirm. You will get a booking reference to show staff.'),
    ('How does cash payment work?',
        'You pay in cash at the locker. Staff verify your arrival, then record your payment. Nothing is charged in the app.'),
    ('Which size do I need?',
        'Small fits a phone or wallet, medium a backpack or laptop, and large a suitcase or travel bag.'),
    ('What if I arrive late?',
        'Your locker is held for 30 minutes after the start time. After that staff may release it. Contact the staff desk if you are running late.'),
  ];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // Keep only the questions whose text contains the search words.
    final query = _q.text.trim().toLowerCase();
    final items = _faq
        .where((f) => query.isEmpty || f.$1.toLowerCase().contains(query) || f.$2.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const BackHeader(title: 'Help and support'),
            const SizedBox(height: 24),
            Text('How can we help?', style: ts(context, 28, w: FontWeight.w800)),
            const SizedBox(height: 16),
            AppTextField(
              controller: _q,
              hint: 'Search help topics',
              onChanged: (_) => setState(() => _open = null), // close any open answer when searching
            ),
            const SizedBox(height: 22),
            Text('Popular questions', style: ts(context, 20, w: FontWeight.w800)),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('No topics match your search.', style: ts(context, 16, color: p.muted)),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          // The question row. Tapping it opens or closes the answer.
                          Semantics(
                            button: true,
                            expanded: _open == i,
                            label: items[i].$1,
                            child: InkWell(
                              onTap: () => setState(() => _open = _open == i ? null : i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(items[i].$1, style: ts(context, 17))),
                                    AnimatedRotation(
                                      turns: _open == i ? 0.5 : 0, // the arrow turns upside down when open
                                      duration: const Duration(milliseconds: 180),
                                      child: Icon(Icons.expand_more, color: p.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // The answer slides open smoothly (AnimatedSize).
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.topCenter,
                            child: _open == i
                                ? Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: Text(items[i].$2,
                                          style: ts(context, 15, color: p.muted, height: 1.45)),
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                          if (i < items.length - 1)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Divider(height: 1, color: p.border),
                            ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Still need help?', style: ts(context, 20, w: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('Tell us what went wrong and we will look into it.',
                      style: ts(context, 15, color: p.muted)),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Report an issue',
                    onPressed: () => Navigator.of(context).pushNamed(Routes.report),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}