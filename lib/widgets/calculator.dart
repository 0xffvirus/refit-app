import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../models/user_profile.dart';
import '../utils/app_theme.dart';
import '../utils/number_input.dart';
import 'ui.dart';

/// The page every calculator shares. Results update as people type.
class CalculatorPage extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const CalculatorPage({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: children,
    ),
  );
}

class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? unit;
  final String? helper;
  final bool whole;

  /// Extra rule for a number that can be read, such as an upper limit.
  final bool Function(double)? valid;
  final VoidCallback onChanged;

  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    this.unit,
    this.helper,
    this.whole = false,
    this.valid,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = controller.text.trim();
    final number = whole
        ? parseWholeNumber(text)?.toDouble()
        : parseNumber(text);
    final bad =
        text.isNotEmpty &&
        (number == null || number <= 0 || !(valid?.call(number) ?? true));
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: !whole),
        inputFormatters: [numberInputFormatter],
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          helperText: helper,
          helperMaxLines: 3,
          errorText: bad ? l.invalidNumber : null,
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}

/// A number above zero, or null while it is missing or can't be read.
double? positive(TextEditingController controller) {
  final value = parseNumber(controller.text);
  return value != null && value > 0 ? value : null;
}

/// Equal-width options in one row.
class ChoiceRow<T> extends StatelessWidget {
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T> onChanged;

  const ChoiceRow({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, option) in options.entries.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Choice(
            label: option.value,
            selected: option.key == value,
            onTap: () => onChanged(option.key),
          ),
        ),
      ],
    ],
  );
}

class GenderChoice extends StatelessWidget {
  final Gender? value;
  final ValueChanged<Gender> onChanged;

  const GenderChoice({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChoiceRow(
      options: {Gender.male: l.male, Gender.female: l.female},
      value: value,
      onChanged: onChanged,
    );
  }
}

/// The answer, with whatever belongs right under it.
class ResultPanel extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String? note;
  final Color? noteColor;
  final List<Widget> children;

  const ResultPanel({
    super.key,
    required this.label,
    required this.value,
    this.unit = '',
    this.note,
    this.noteColor,
    this.children = const [],
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          BigNumber(value, unit, size: 40),
          if (note != null)
            Text(
              note!,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: noteColor ?? AppColors.textSecondary,
              ),
            ),
          ...children,
        ],
      ),
    ),
  );
}

typedef Category = ({String label, String range, Color color});

/// All categories, with the one that applies standing out.
class CategoryList extends StatelessWidget {
  final List<Category> categories;
  final int active;

  const CategoryList({
    super.key,
    required this.categories,
    required this.active,
  });

  @override
  Widget build(BuildContext context) => Panel.rows(
    children: [
      for (final (i, category) in categories.indexed)
        Semantics(
          selected: i == active,
          child: Container(
            color: i == active ? AppColors.surfaceLight : null,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: category.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category.label,
                    style: TextStyle(
                      color: i == active
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: i == active ? FontWeight.w500 : null,
                    ),
                  ),
                ),
                Text(
                  category.range,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// How far to trust the result, and where the numbers come from.
class CalculatorNotes extends StatelessWidget {
  final List<String> notes;
  final String? sources;
  final ({String label, String url})? link;

  const CalculatorNotes({
    super.key,
    required this.notes,
    this.sources,
    this.link,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const quiet = TextStyle(fontSize: 13, color: AppColors.textTertiary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(note, style: quiet),
            ),
          if (sources != null) ...[
            const SizedBox(height: 8),
            Text(
              l.sources,
              style: quiet.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            Text(sources!, style: quiet),
          ],
          if (link case final link?)
            TextButton(
              onPressed: () => launchUrl(Uri.parse(link.url)),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                alignment: AlignmentDirectional.centerStart,
              ),
              child: Text(link.label),
            ),
        ],
      ),
    );
  }
}
