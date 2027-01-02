import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/app_theme.dart';
import '../utils/number_input.dart';

/// The raised surface content sits on.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  /// Rows on one surface, separated by hairlines.
  Panel.rows({super.key, required List<Widget> children})
    : padding = EdgeInsets.zero,
      onTap = null,
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in children.indexed) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            row,
          ],
        ],
      );

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// The label above a group. Sits closer to its group than to the one before.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// One line of a [Panel.rows]: icon, label, then a value or a chevron.
class ItemRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ItemRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: iconColor ?? AppColors.textSecondary),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15)),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (value != null)
              Text(
                value!,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  fontFeatures: tabularFigures,
                ),
              ),
            if (trailing != null)
              trailing!
            else if (value == null && onTap != null)
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textTertiary,
              ),
          ],
        ),
      ),
    ),
  );
}

/// A large number with its unit in smaller, quieter type.
class BigNumber extends StatelessWidget {
  final String value;
  final String unit;
  final double size;

  const BigNumber(this.value, this.unit, {super.key, this.size = 28});

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w600,
            fontFeatures: tabularFigures,
          ),
        ),
        TextSpan(
          text: ' $unit',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
    style: const TextStyle(height: 1.3),
  );
}

class ProgressLine extends StatelessWidget {
  final double value;
  final Color color;

  const ProgressLine(this.value, {super.key, this.color = AppColors.accent});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.isFinite ? value.clamp(0, 1) : 0),
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: v,
        minHeight: 4,
        backgroundColor: AppColors.surfaceLight,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    ),
  );
}

/// A quiet button that sits on a [Panel].
class SoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  const SoftButton(this.label, {super.key, this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      backgroundColor: AppColors.surfaceLight,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );
}

/// Toggles for the days of the week, stored as bits with Sunday first.
class WeekdayPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const WeekdayPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        for (var d = 0; d < 7; d++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Choice(
                label: l.weekdaysShort[d],
                semanticLabel: l.weekdays[d],
                selected: value & (1 << d) != 0,
                onTap: () {
                  final next = value ^ (1 << d);
                  if (next != 0) onChanged(next); // at least one day
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// One option of a set, filled when chosen.
class Choice extends StatelessWidget {
  final String label;
  final String? semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  const Choice({
    super.key,
    required this.label,
    this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: semanticLabel ?? label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: selected ? AppColors.textPrimary : AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected
                    ? AppColors.background
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Asks for one number. Returns null if cancelled.
Future<double?> askNumber(
  BuildContext context, {
  required String title,
  required String unit,
  num? initial,
  bool whole = false,
  bool allowZero = false,
  double max = double.infinity,
}) {
  final l = AppLocalizations.of(context);
  final controller = TextEditingController(
    text: initial == null
        ? ''
        : formatNumber(initial, decimals: 1).replaceAll(',', ''),
  );
  controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: controller.text.length,
  );
  final field = GlobalKey<FormFieldState<String>>();
  return showDialog<double>(
    context: context,
    builder: (ctx) {
      void submit() {
        if (!field.currentState!.validate()) return;
        Navigator.pop(ctx, parseNumber(controller.text));
      }

      return AlertDialog(
        title: Text(title),
        content: TextFormField(
          key: field,
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: !whole),
          inputFormatters: [numberInputFormatter],
          decoration: InputDecoration(suffixText: unit),
          validator: (text) {
            final number = parseNumber(text ?? '');
            if (allowZero && number == 0) return null;
            if (number != null && number > max) return l.invalidNumber;
            return positiveNumberValidator(l, whole: whole)(text);
          },
          onFieldSubmitted: (_) => submit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(onPressed: submit, child: Text(l.save)),
        ],
      );
    },
  );
}

/// Asks before something that can't be undone.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.background,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.delete),
            ),
          ],
        ),
      ) ??
      false;
}

void showMessage(BuildContext context, String text, {VoidCallback? onUndo}) {
  final l = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 4),
        persist: false,
        action: onUndo == null
            ? null
            : SnackBarAction(label: l.undo, onPressed: onUndo),
      ),
    );
}

/// The red surface behind a row that is swiped away.
class DeleteBackground extends StatelessWidget {
  const DeleteBackground({super.key});

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.error,
    alignment: AlignmentDirectional.centerEnd,
    padding: const EdgeInsetsDirectional.only(end: 24),
    child: const Icon(
      Icons.delete_outline,
      size: 20,
      color: AppColors.background,
    ),
  );
}

void open(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
