import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';

class BackHeader extends StatelessWidget {
  const BackHeader({super.key, required this.title, this.trailing, this.onBack});
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BackSquare(onTap: onBack),
        const SizedBox(width: 14),
        Expanded(
          child: Text(title,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 18, w: FontWeight.w700)),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class BackSquare extends StatelessWidget {
  const BackSquare({super.key, this.onTap, this.overlay = false});
  final VoidCallback? onTap;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tooltip(
      message: 'Back',
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap ?? () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.chevron_left, size: 30, color: p.ink),
          ),
        ),
      ),
    );
  }
}

class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.step});
  final int step; // 1..3

  static const _labels = ['Locker', 'Time', 'Review'];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final children = <Widget>[];
    for (var i = 1; i <= 3; i++) {
      final reached = i <= step;
      children.add(Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: reached ? p.primary : p.slate, shape: BoxShape.circle),
        child: Text('$i',
            style: ts(context, 12, w: FontWeight.w700, color: reached ? Colors.white : p.slateText)),
      ));
      children.add(const SizedBox(width: 8));
      children.add(Text(_labels[i - 1], style: ts(context, 14, color: p.muted)));
      if (i < 3) {
        children.add(Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: i < step ? p.primary : p.slate,
          ),
        ));
      }
    }
    return Semantics(
      label: 'Step $step of 3, ${_labels[step - 1]}',
      child: ExcludeSemantics(child: Row(children: children)),
    );
  }
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.explore_outlined, 'Explore'),
    (Icons.calendar_today_outlined, 'Bookings'),
    (Icons.person_outline, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: _items[i].$2,
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_items[i].$1, size: 26, color: i == index ? p.primary : p.muted),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].$2,
                            style: ts(context, 13,
                                w: i == index ? FontWeight.w700 : FontWeight.w500,
                                color: i == index ? p.primary : p.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}