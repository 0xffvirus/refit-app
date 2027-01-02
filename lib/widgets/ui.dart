import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../art/drawing.dart';
import '../l10n/app_localizations.dart';
import '../services/sounds.dart';
import '../utils/app_theme.dart';
import '../utils/number_input.dart';
import '../utils/world.dart';

/// The raised surface content sits on.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool _joined;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  }) : _joined = false;

  /// Rows that belong together: one shape, cut by narrow gaps.
  Panel.rows({super.key, required List<Widget> children})
    : padding = EdgeInsets.zero,
      onTap = null,
      _joined = true,
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in children.indexed) ...[
            if (i > 0) const SizedBox(height: 3),
            Builder(
              builder: (context) => Material(
                color: World.of(context).raised,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(i == 0 ? 26 : 8),
                  bottom: Radius.circular(i == children.length - 1 ? 26 : 8),
                ),
                clipBehavior: Clip.antiAlias,
                textStyle: DefaultTextStyle.of(context).style,
                child: row,
              ),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) => _joined
      ? child
      : Material(
          color: World.of(context).raised,
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          textStyle: DefaultTextStyle.of(context).style,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        );
}

/// Shrinks a little under the finger.
class Pressable extends StatefulWidget {
  final VoidCallback? onTap;
  final double radius;
  final double scale;

  /// What a screen reader says instead of the child.
  final String? label;
  final bool? selected;
  final Widget child;

  const Pressable({
    super.key,
    required this.onTap,
    this.radius = 20,
    this.scale = 0.96,
    this.label,
    this.selected,
    required this.child,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    // Without it a button melts into the words beside it.
    container: true,
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    selected: widget.selected,
    excludeSemantics: widget.label != null,
    onTap: widget.label != null ? widget.onTap : null,
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (down) => setState(() => _down = down),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.radius),
          // Material resets the text colour of the world it stands in.
          child: DefaultTextStyle(
            style: DefaultTextStyle.of(context).style,
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

/// The main button of a screen in the colours of its world, or a [quiet] one
/// beside it.
class BigButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool quiet;
  final bool small;

  /// The fill of a [quiet] button, and its text when that is not the ink of
  /// the world.
  final Color? color, ink;

  const BigButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.quiet = false,
    this.small = false,
    this.color,
    this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    final radius = small ? 20.0 : 28.0;
    return Pressable(
      onTap: onPressed,
      radius: radius,
      child: Container(
        constraints: BoxConstraints(minHeight: small ? 52 : 76),
        padding: EdgeInsets.symmetric(horizontal: small ? 18 : 22),
        decoration: BoxDecoration(
          color: quiet ? color ?? world.deep : world.ink,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: small
                    ? 21
                    : quiet
                    ? 24
                    : 28,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: quiet ? ink ?? world.ink : world.field,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A sheet from the bottom edge, in a [world], with a [title] of its own or
/// the one its [child] brings.
Future<T?> showSheet<T>(
  BuildContext context,
  Widget child, {
  String? title,
  World world = World.night,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: world.field,
  builder: (ctx) => InWorld(
    world,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          24 + MediaQuery.paddingOf(ctx).bottom,
        ),
        child: title == null
            ? child
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 32,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  child,
                ],
              ),
      ),
    ),
  ),
);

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
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: World.of(context).quiet,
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

/// One line of a [Panel.rows]: a drawing or icon, label, then a value or a chevron.
class ItemRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;

  /// A drawn object instead of an icon.
  final String? art;

  /// Instead of [art], for a photo.
  final Widget? picture;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ItemRow({
    super.key,
    this.icon,
    this.iconColor,
    this.art,
    this.picture,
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
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            if (picture ?? (art == null ? null : ObjectArt(art!, size: 48))
                case final shown?) ...[
              shown,
              const SizedBox(width: 14),
            ],
            if (icon != null) ...[
              Icon(icon, size: 24, color: iconColor ?? World.of(context).quiet),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 16,
                        color: World.of(context) == World.night
                            ? AppColors.textTertiary
                            : World.of(context).quiet,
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
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFeatures: tabularFigures,
                ),
              ),
            if (trailing != null)
              trailing!
            else if (value == null && onTap != null)
              Icon(
                Icons.chevron_right,
                size: 20,
                color: World.of(context) == World.night
                    ? AppColors.textTertiary
                    : World.of(context).quiet,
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

  const BigNumber(this.value, this.unit, {super.key, this.size = 38});

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1.1,
            fontFeatures: tabularFigures,
          ),
        ),
        TextSpan(
          text: ' $unit',
          style: TextStyle(color: World.of(context).quiet),
        ),
      ],
    ),
    style: const TextStyle(height: 1.3),
  );
}

/// Hours and minutes, the numbers far larger than their letters. Takes the
/// width there is and no more.
class BigTime extends StatelessWidget {
  final int minutes;
  final double size;

  const BigTime(this.minutes, {super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (h, m) = (minutes ~/ 60, minutes % 60);
    final small = TextStyle(fontSize: size * 0.38, letterSpacing: 0);
    return Semantics(
      label: l.duration(Duration(minutes: minutes)),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text.rich(
          TextSpan(
            children: [
              if (h > 0) ...[
                TextSpan(text: '$h'),
                TextSpan(text: l.hourLetter, style: small),
              ],
              if (h > 0 && m > 0) TextSpan(text: ' ', style: small),
              if (m > 0 || h == 0) ...[
                TextSpan(text: '$m'),
                TextSpan(text: l.minuteLetters, style: small),
              ],
            ],
          ),
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size,
            height: l.isArabic ? 1.1 : 0.95,
            letterSpacing: l.isArabic ? 0 : size * -0.045,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// A switch that wakes up when it is on.
class Toggle extends StatelessWidget {
  final bool value;

  const Toggle(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    Widget eye() => AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: value ? 8 : 9,
      height: value ? 11 : 3,
      decoration: BoxDecoration(
        color: value ? World.done.ink : world.field,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: 78,
      height: 46,
      padding: const EdgeInsets.all(4),
      alignment: value
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: value ? World.done.deeper : world.deeper,
        borderRadius: BorderRadius.circular(18),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: value ? World.done.field : world.ink,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [eye(), const SizedBox(width: 4), eye()],
        ),
      ),
    );
  }
}

/// A setting that is on or off.
class ToggleRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;

  /// Null while it can't be changed.
  final ValueChanged<bool>? onChanged;

  const ToggleRow(
    this.title, {
    super.key,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: ItemRow(
        title: title,
        subtitle: subtitle,
        trailing: Toggle(value),
        onTap: onChanged == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onChanged!(!value);
              },
      ),
    ),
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
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: v,
        minHeight: 12,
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
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

  /// Whether no day at all is fine too.
  final bool none;
  final ValueChanged<int> onChanged;

  const WeekdayPicker({
    super.key,
    required this.value,
    this.none = false,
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
                  if (next != 0 || none) onChanged(next);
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
      color: selected
          ? World.of(context).ink
          : World.of(context) == World.night
          ? AppColors.surfaceLight
          : World.of(context).deep,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: selected
                    ? World.of(context).field
                    : World.of(context) == World.night
                    ? AppColors.textSecondary
                    : World.of(context).ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Asks for a few words. Null when nothing was saved.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  String? hint,
  String value = '',
  int? max,
  List<String> ideas = const [],
  String? button,
}) => showSheet<String>(
  context,
  _TextSheet(
    label: label,
    hint: hint,
    value: value,
    max: max,
    ideas: ideas,
    button: button,
  ),
  title: title,
);

class _TextSheet extends StatefulWidget {
  final String label, value;
  final String? hint, button;
  final int? max;
  final List<String> ideas;

  const _TextSheet({
    required this.label,
    required this.hint,
    required this.value,
    required this.max,
    required this.ideas,
    required this.button,
  });

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.value);
  bool _missing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _use() {
    final text = _text.text.trim();
    if (text.isEmpty) return setState(() => _missing = true);
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(widget.max)],
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            errorText: _missing ? l.requiredField : null,
          ),
          onSubmitted: (_) => _use(),
        ),
        if (widget.ideas.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (i, idea) in widget.ideas.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Choice(
                    label: idea,
                    selected: _text.text == idea,
                    onTap: () => setState(() => _text.text = idea),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 12),
        InWorld(
          World.done,
          paint: false,
          child: BigButton(
            widget.button ?? l.useThis,
            quiet: true,
            color: World.done.field,
            onPressed: _use,
          ),
        ),
      ],
    );
  }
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

/// Says what just happened, with the way back.
void showMessage(BuildContext context, String text, {VoidCallback? onUndo}) {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 8, 6),
        duration: Duration(
          // Time to reach the button with a screen reader.
          seconds: MediaQuery.accessibleNavigationOf(context) ? 12 : 4,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(height: 1.25),
                ),
              ),
              if (onUndo != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Pressable(
                    radius: 18,
                    onTap: () {
                      messenger.hideCurrentSnackBar();
                      Sounds.play(Sound.undo);
                      onUndo();
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          l.undo,
                          style: const TextStyle(
                            fontSize: 19,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: AppColors.background,
                          ),
                        ),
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
