// Feedback form: a 1 to 5 star rating with a comment, and the list of saved feedback.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/feedback_provider.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  int _rating = 0; // 0 means "not chosen yet"
  bool _ratingError = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// Validates the rating and comment, saves them and clears the form.
  void _save() {
    FocusScope.of(context).unfocus();
    final ok = _formKey.currentState!.validate();
    setState(() => _ratingError = _rating == 0);
    if (!ok || _rating == 0) return;
    context.read<FeedbackProvider>().add(_rating, _comment.text);
    setState(() {
      _rating = 0;
      _comment.clear();
    });
    toast(context, 'Thank you. Your feedback was sent.');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fb = context.watch<FeedbackProvider>();
    const star = Color(0xFFF59E0B); // gold colour of the stars

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackHeader(title: 'Send feedback'),
              const SizedBox(height: 24),
              Text('How was Lockerfy?', style: ts(context, 28, w: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Rate your experience and tell us what to improve.',
                  style: ts(context, 16, color: p.muted, height: 1.4)),
              const SizedBox(height: 14),
              // Five tappable stars. Stars up to the chosen rating are filled.
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i ${i == 1 ? 'star' : 'stars'}',
                      iconSize: 36,
                      constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
                      padding: EdgeInsets.zero,
                      icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: i <= _rating ? star : p.outline),
                      onPressed: () => setState(() {
                        _rating = i;
                        _ratingError = false;
                      }),
                    ),
                ],
              ),
              if (_ratingError)
                Text('Choose a rating from 1 to 5.', style: ts(context, 13, color: p.red, w: FontWeight.w600)),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: AppTextField(
                  controller: _comment,
                  label: 'Comment (optional)',
                  hint: 'What worked? What was confusing?',
                  maxLines: 4,
                  maxLength: 500,
                  keyboardType: TextInputType.multiline,
                  validator: (v) => (v ?? '').length > 500 ? 'Please keep it under 500 characters.' : null,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Save feedback', onPressed: _save),
              const SizedBox(height: 28),
              Text('Saved feedback (${fb.entries.length})', style: ts(context, 20, w: FontWeight.w800)),
              const SizedBox(height: 12),
              if (fb.entries.isEmpty)
                Text('Nothing saved yet.', style: ts(context, 15, color: p.muted))
              else
                for (final e in fb.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    for (var i = 1; i <= 5; i++)
                                      Icon(i <= e.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                                          size: 20, color: i <= e.rating ? star : p.outline),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(fmtStamp(e.at), style: ts(context, 13, color: p.muted)),
                                if (e.comment.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(e.comment, style: ts(context, 16, height: 1.35)),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete feedback',
                            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            icon: Icon(Icons.delete_outline, color: p.red),
                            onPressed: () => context.read<FeedbackProvider>().remove(e.id),
                          ),
                        ],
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