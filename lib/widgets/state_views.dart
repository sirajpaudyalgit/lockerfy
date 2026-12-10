// Views for the three states of a list: loading, empty and error.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';

/// Grey placeholder cards shown while data is loading.
class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.count = 3});
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: 'Loading',
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Container(
              height: 84,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: p.slate.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
        ],
      ),
    );
  }
}

/// Message shown when a list has no items. An optional button can offer a next step.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: p.slate, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: p.slateText),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: ts(context, 20, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: ts(context, 15, color: p.muted, height: 1.4)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            SizedBox(width: 220, child: SecondaryButton(label: actionLabel!, onPressed: onAction)),
          ],
        ],
      ),
    );
  }
}

/// Message shown when loading failed, with a "Try again" button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: p.amberBg, shape: BoxShape.circle),
            child: Icon(Icons.error_outline, size: 34, color: p.amber),
          ),
          const SizedBox(height: 16),
          Text('Something went wrong', style: ts(context, 20, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: ts(context, 15, color: p.muted, height: 1.4)),
          const SizedBox(height: 20),
          SizedBox(width: 220, child: PrimaryButton(label: 'Try again', onPressed: onRetry)),
        ],
      ),
    );
  }
}