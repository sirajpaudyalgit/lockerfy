// Form for reporting a problem: category, details and an optional booking reference.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/feedback_provider.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/nav_widgets.dart';

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _details = TextEditingController();
  final _ref = TextEditingController();
  String? _category;
  bool _categoryError = false;
  bool _busy = false;

  static const _categories = ['Wrong price', 'Locker problem', 'Booking problem', 'App problem', 'Other'];

  @override
  void dispose() {
    _details.dispose();
    _ref.dispose();
    super.dispose();
  }

  /// Validates the form, saves the report and shows a thank-you dialog.
  Future<void> _submit() async {
    if (_busy) return; // ignore double taps
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState!.validate();
    // The category is chosen with chips, not a text field, so it is checked separately.
    setState(() => _categoryError = _category == null);
    if (!formOk || _category == null) return;
    setState(() => _busy = true);
    context.read<FeedbackProvider>().addIssue(_category!, _details.text, _ref.text.trim().toUpperCase());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.pal.surface,
        title: Text('Thanks for telling us', style: ts(ctx, 20, w: FontWeight.w800)),
        content: Text('Your report was sent to the Lockerfy team.',
            style: ts(ctx, 15, height: 1.4)),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(); // close the form after the dialog
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackHeader(title: 'Report an issue'),
                const SizedBox(height: 24),
                Text('What went wrong?', style: ts(context, 28, w: FontWeight.w800)),
                const SizedBox(height: 16),
                Text('Category', style: ts(context, 15, w: FontWeight.w700)),
                const SizedBox(height: 8),
                // Chips wrap onto several lines because the labels are long.
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in _categories)
                      FilterPill(
                        label: c,
                        selected: _category == c,
                        onTap: () => setState(() {
                          _category = c;
                          _categoryError = false;
                        }),
                      ),
                  ],
                ),
                if (_categoryError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Choose a category.', style: ts(context, 13, color: p.red)),
                  ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _details,
                  label: 'Details',
                  hint: 'Describe the problem',
                  maxLines: 5,
                  maxLength: 500,
                  autovalidate: true,
                  keyboardType: TextInputType.multiline,
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.length < 10) return 'Please write at least 10 characters.';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _ref,
                  label: 'Booking reference (optional)',
                  hint: 'OL-KTM-2864',
                  autovalidate: true,
                  validator: (v) {
                    final t = (v ?? '').trim().toUpperCase();
                    if (t.isEmpty) return null; // the field is optional
                    return RegExp(r'^OL-[A-Z]{3}-\d{4}$').hasMatch(t) ? null : 'Use the format OL-KTM-1234.';
                  },
                ),
                const SizedBox(height: 22),
                PrimaryButton(label: 'Send report', loading: _busy, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}