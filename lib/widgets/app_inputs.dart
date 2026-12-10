// Reusable form and filter controls: text fields, segmented tabs and filter chips.

import 'package:material_ui/material_ui.dart';

import 'package:lockerfy/theme/app_theme.dart';

/// Corner radius of every filter chip in the app.
const double kChipRadius = 16;

/// Text field with an optional label above it and an error message below it.
/// Set [autovalidate] to check the input while the user types.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.obscure = false,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.suffix,
    this.prefix,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autovalidate = false,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final bool obscure;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final Widget? suffix;
  final Widget? prefix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autovalidate;

  OutlineInputBorder _border(Color c, [double w = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      mainAxisSize: MainAxisSize.min, // wraps its content (avoids empty space in dialogs)
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(label!, style: ts(context, 15, w: FontWeight.w700)),
          ),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: obscure ? 1 : maxLines, // a password field must be a single line
          maxLength: maxLength,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          textInputAction: textInputAction,
          autovalidateMode: autovalidate ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          style: ts(context, 17),
          cursorColor: p.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: ts(context, 17, color: p.hint),
            filled: true,
            fillColor: p.surface,
            counterText: '', // hides the "0/40" character counter
            prefixIcon: prefix,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            border: _border(p.outline),
            enabledBorder: _border(p.outline),
            focusedBorder: _border(p.primary, 2),
            errorBorder: _border(p.red),
            focusedErrorBorder: _border(p.red, 2),
            errorStyle: ts(context, 13, color: p.red),
          ),
        ),
      ],
    );
  }
}

/// Two or more tabs inside a grey pill, for example "Log in | Create account".
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.slate, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: labels[i],
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? p.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    // FittedBox shrinks the text slightly instead of overflowing.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels[i],
                        style: ts(context, 15,
                            w: i == index ? FontWeight.w700 : FontWeight.w600,
                            color: i == index ? p.ink : p.muted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One filter chip: rounded rectangle, bold label, solid blue when selected.
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          constraints: const BoxConstraints(minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? p.primary : p.surface,
            borderRadius: BorderRadius.circular(kChipRadius),
            border: Border.all(color: selected ? p.primary : p.outline, width: 1.5),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: ts(context, 16, w: FontWeight.w700, color: selected ? Colors.white : p.ink),
          ),
        ),
      ),
    );
  }
}

/// A single horizontal row of filter chips (scrolls sideways when it does not fit).
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.labels, required this.isSelected, required this.onTap});
  final List<String> labels;
  final bool Function(int index) isSelected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 10),
              child: FilterPill(label: labels[i], selected: isSelected(i), onTap: () => onTap(i)),
            ),
        ],
      ),
    );
  }
}