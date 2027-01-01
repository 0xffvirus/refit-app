import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/food_entry.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/food_provider.dart';
import '../../services/food_database.dart';
import '../../utils/food_art.dart';
import '../../utils/number_input.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'add_food_screen.dart';
import 'food_sheets.dart';

final _barcode = RegExp(r'^\d{8,14}$');

/// The camera prints a ticket for every pack it reads. Pull it out for more
/// portions, and tear it off to log it.
class BarcodeScreen extends StatefulWidget {
  final String meal;

  /// Stand in for the camera and the product database in tests.
  final Widget Function(ValueChanged<String> onCode)? camera;
  final FoodDatabase? database;

  const BarcodeScreen({
    super.key,
    required this.meal,
    this.camera,
    this.database,
  });

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

/// What the ticket says.
enum _Paper { none, looking, food, missing, offline }

class _BarcodeScreenState extends State<BarcodeScreen>
    with TickerProviderStateMixin {
  static const _rest = 250.0, _step = 40.0, _hidden = -30.0;
  static const _most = 4.0;

  late final _database = widget.database ?? FoodDatabase();

  /// How much of the ticket is out of the slot.
  late final _out = AnimationController.unbounded(vsync: this, value: _hidden);
  late final _torn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  final _pet = Pet(
    x: 52,
    y: 110,
    scale: 0.42,
    flip: true,
    shadow: false,
    tail: false,
    instead: null,
  );

  bool _sees = true;
  _Paper _paper = _Paper.none;
  String _code = '';
  Food? _food;
  double _portions = 1;

  /// Logged here, including what was undone since.
  final _logged = <FoodEntry>[];

  /// The same pack is still in front of the camera after it was logged.
  DateTime _deafUntil = DateTime(0);
  bool _typing = false;

  bool get _calm => MediaQuery.disableAnimationsOf(context);

  /// One portion, in grams when the values are per 100 g.
  double get _unit => _food!.per100g ? _food!.servingGrams ?? 100 : 1;
  Food get _result => _food!.scaled(_unit * _portions);

  @override
  void dispose() {
    _out.dispose();
    _torn.dispose();
    _pet.dispose();
    super.dispose();
  }

  /// The scanner only tells while it builds, so the hint follows a frame later.
  void _camera(bool sees) {
    if (sees == _sees) return;
    _sees = sees;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _slideTo(double to) {
    if (_calm) {
      _out.value = to;
    } else {
      _out.animateTo(
        to,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
      );
    }
  }

  void _seen(String code) {
    if (_paper != _Paper.none || _typing) return;
    if (code == _code && DateTime.now().isBefore(_deafUntil)) return;
    HapticFeedback.mediumImpact();
    _look(code);
  }

  Future<void> _look(String code) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _code = code;
      _paper = _Paper.looking;
    });
    Food? food;
    var paper = _Paper.food;
    try {
      food = await _database.product(
        code,
        arabic: AppLocalizations.of(context).isArabic,
      );
      if (food == null) paper = _Paper.missing;
    } catch (_) {
      paper = _Paper.offline;
    }
    if (!mounted) return;
    setState(() {
      _food = food;
      _portions = 1;
      _paper = paper;
    });
    _slideTo(paper == _Paper.food ? _rest : 200);
  }

  void _close() {
    _deafUntil = DateTime.now().add(const Duration(seconds: 3));
    _out.stop();
    _out.value = _hidden;
    _torn.value = 0;
    setState(() {
      _paper = _Paper.none;
      _food = null;
    });
  }

  Future<void> _log(Food food, String meal) async {
    final entry = await logFood(context, food, meal);
    if (mounted) setState(() => _logged.add(entry));
  }

  Future<void> _tear() async {
    if (_paper != _Paper.food || _torn.isAnimating) return;
    final food = _result;
    HapticFeedback.lightImpact();
    _pet.act(PetAct.eat, item: foodArt(food.name));
    final logged = _log(food, widget.meal);
    if (!_calm) await _torn.forward(from: 0);
    await logged;
    if (mounted) _close();
  }

  void _setPortions(double value) {
    value = value.clamp(0.5, _most);
    if (value == _portions) return;
    HapticFeedback.selectionClick();
    setState(() => _portions = value);
  }

  void _pulled(DragUpdateDetails d) {
    if (_paper != _Paper.food || _torn.isAnimating) return;
    _out.value = (_out.value - d.delta.dy).clamp(
      _rest - 46,
      _rest + (_most - 1) * 2 * _step + 18,
    );
    _setPortions(1 + ((_out.value - _rest) / _step).round() / 2);
  }

  void _letGo(DragEndDetails d) {
    if (_paper != _Paper.food) return;
    // A nudge is not an answer.
    if ((_out.value - _rest).abs() < 16) return _slideTo(_rest);
    _tear();
  }

  Future<void> _more() async {
    final portion = await showSheet<Portion>(
      context,
      PortionSheet(food: _food!, meal: widget.meal, amount: _unit * _portions),
      title: _food!.name,
      world: World.food,
    );
    if (portion == null || !mounted) return;
    await _log(portion.food, portion.meal);
    if (mounted) _close();
  }

  Future<void> _enter() async {
    final food = await showSheet<Food>(context, const FoodFormSheet());
    if (food == null || !mounted) return;
    await _log(food, widget.meal);
    if (mounted) _close();
  }

  Future<void> _typeCode() async {
    _typing = true;
    final l = AppLocalizations.of(context);
    final code = await showSheet<String>(
      context,
      const _CodeSheet(),
      title: l.codeTrouble,
    );
    _typing = false;
    if (code == null || !mounted) return;
    _out.value = _hidden;
    _look(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final kept = {for (final e in context.watch<FoodProvider>().entries) e.id};
    final logged = [
      for (final e in _logged)
        if (kept.contains(e.id)) e,
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.night.field,
        // The slot the ticket comes out of. Messages stand above it.
        bottomNavigationBar: InWorld(
          World.night,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, max(16, safe.bottom)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: _slot(l),
            ),
          ),
        ),
        body: InWorld(
          World.night,
          child: LayoutBuilder(
            builder: (context, box) => ClipRect(
              child: Stack(
                children: [
                  Positioned.fill(
                    child:
                        widget.camera?.call(_seen) ??
                        MobileScanner(
                          onDetect: (capture) {
                            final code = capture.barcodes.firstOrNull?.rawValue;
                            if (code != null && _barcode.hasMatch(code)) {
                              _seen(code);
                            }
                          },
                          errorBuilder: (_, _) {
                            _camera(false);
                            return _off(l);
                          },
                          overlayBuilder: (_, _) {
                            _camera(true);
                            return const SizedBox();
                          },
                        ),
                  ),
                  if (_paper != _Paper.none && _paper != _Paper.looking)
                    AnimatedBuilder(
                      animation: Listenable.merge([_out, _torn]),
                      builder: (context, child) => Positioned(
                        left: 40,
                        right: 40,
                        top: box.maxHeight - _out.value,
                        child: Transform(
                          transform:
                              Matrix4.translationValues(
                                  _torn.value * 96,
                                  Curves.easeIn.transform(_torn.value) * -690,
                                  0,
                                )
                                ..rotateZ(_torn.value * 0.17)
                                ..scaleByDouble(
                                  1 - _torn.value * 0.8,
                                  1 - _torn.value * 0.8,
                                  1,
                                  1,
                                ),
                          child: child,
                        ),
                      ),
                      child: _ticket(l),
                    ),
                  if (_paper == _Paper.food && _portions == 1)
                    Positioned(
                      left: 24,
                      right: 24,
                      top: safe.top + 66,
                      child: IgnorePointer(
                        child: Center(child: _Chip(l.pullForMore)),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: safe.top + 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _Round(
                          icon: 'close',
                          label: l.close,
                          onTap: () => Navigator.maybePop(context),
                        ),
                        if (logged.isNotEmpty) _bag(l, logged),
                        _Round(
                          icon: 'more',
                          label: l.codeTrouble,
                          onTap: _typeCode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _slot(AppLocalizations l) => switch (_paper) {
    _Paper.none || _Paper.looking => Center(
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          switch (_paper) {
            _Paper.looking => l.looking,
            _ => _sees ? l.pointAtCode : '',
          },
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    _Paper.food => Row(
      children: [
        Expanded(
          child: InWorld(
            World.done,
            paint: false,
            child: _Lime(
              l.logKcal(formatNumber(_result.calories)),
              onPressed: _tear,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Pressable(
          label: l.changeNumbers,
          radius: 28,
          onTap: _more,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: World.night.deep,
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Center(child: AppIcon('more', size: 28)),
          ),
        ),
      ],
    ),
    _Paper.missing || _Paper.offline => Row(
      children: [
        BigButton(l.cancel, quiet: true, onPressed: _close),
        const SizedBox(width: 6),
        Expanded(
          child: _paper == _Paper.missing
              ? _Lime(l.typeItIn, onPressed: _enter)
              : _Lime(
                  l.retry,
                  onPressed: () {
                    _out.value = _hidden;
                    _look(_code);
                  },
                ),
        ),
      ],
    ),
  };

  Widget _ticket(AppLocalizations l) {
    const ink = Color(0xFF431500), paper = Color(0xFFFFFDF6);
    final food = _food;
    const text = TextStyle(color: ink);
    if (food == null) {
      return Container(
        height: 260,
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 80),
        decoration: const BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Row(
          children: [
            const ObjectArt('tin', size: 92),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                _paper == _Paper.missing ? l.productNotFound : l.offline,
                style: text.copyWith(
                  fontSize: 21,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final amount = [
      l.portionCount(_portions),
      if (food.per100g)
        '${formatNumber(_unit * _portions, decimals: 1)} ${l.gram}',
    ].join(l.isArabic ? '، ' : ', ');
    return Semantics(
      slider: true,
      label: '${food.name}. ${l.howMuchEaten}',
      value: amount,
      increasedValue: l.portionCount(min(_most, _portions + 0.5)),
      decreasedValue: l.portionCount(max(0.5, _portions - 0.5)),
      onIncrease: () => _setPortions(_portions + 0.5),
      onDecrease: () => _setPortions(_portions - 0.5),
      excludeSemantics: true,
      child: GestureDetector(
        onVerticalDragUpdate: _pulled,
        onVerticalDragEnd: _letGo,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              end: 10,
              top: -109,
              width: 110,
              height: 110,
              child: IgnorePointer(child: PetView(_pet)),
            ),
            Column(
              children: [
                Container(
                  height: _rest,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                  decoration: const BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                  ),
                  child: DefaultTextStyle.merge(
                    style: text,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              ObjectArt(foodArt(food.name), size: 96),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        food.name,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 24,
                                          height: 1.15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      amount,
                                      style: const TextStyle(fontSize: 19),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text.rich(
                            TextSpan(
                              text: formatNumber(_result.calories),
                              style: const TextStyle(
                                fontSize: 84,
                                height: 1,
                                letterSpacing: -3,
                              ),
                              children: [
                                TextSpan(
                                  text: ' ${l.kcal}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // The roll: what each further pull adds up to.
                ColoredBox(
                  color: paper,
                  child: Column(
                    children: [
                      for (var q = 1.5; q <= _most + 1; q += 0.5)
                        SizedBox(
                          height: _step,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: q > _most
                                ? null
                                : Row(
                                    children: [
                                      _mark(formatNumber(q, decimals: 1), text),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Container(
                                          height: 3,
                                          color: const Color(0xFFE6D9BF),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      _mark(
                                        formatNumber(
                                          food.scaled(_unit * q).calories,
                                        ),
                                        text,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mark(String value, TextStyle style) => Text(
    value,
    textScaler: TextScaler.noScaling,
    style: style.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
  );

  Widget _bag(AppLocalizations l, List<FoodEntry> logged) => Pressable(
    label: '${l.doneWord}, ${l.addedCount(logged.length)}',
    radius: 18,
    onTap: () => Navigator.maybePop(context),
    child: Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: World.done.field,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final e in logged.skip(max(0, logged.length - 3)))
            ObjectArt(foodArt(e.name), size: 34),
          const SizedBox(width: 8),
          Text(
            l.doneWord,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: World.done.ink,
            ),
          ),
        ],
      ),
    ),
  );

  /// The camera is not allowed, or there is none.
  Widget _off(AppLocalizations l) => InWorld(
    World.night,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: ObjectArt('camera', size: 130)),
          const SizedBox(height: 24),
          Text(
            l.cameraOff,
            style: const TextStyle(
              fontSize: 36,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(l.cameraDenied, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 24),
          BigButton(l.numberUnderCode, small: true, onPressed: _typeCode),
          const SizedBox(height: 6),
          BigButton(
            l.findByName,
            small: true,
            quiet: true,
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
    ),
  );
}

/// The main button on a dark screen.
class _Lime extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _Lime(this.label, {required this.onPressed});

  @override
  Widget build(BuildContext context) => InWorld(
    World.done,
    paint: false,
    child: BigButton(
      label,
      quiet: true,
      color: World.done.field,
      onPressed: onPressed,
    ),
  );
}

class _Chip extends StatelessWidget {
  final String text;

  const _Chip(this.text);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xB810120C),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
    ),
  );
}

class _Round extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;

  const _Round({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    radius: 18,
    onTap: onTap,
    child: Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xB810120C),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(child: AppIcon(icon, size: 24)),
    ),
  );
}

class _CodeSheet extends StatefulWidget {
  const _CodeSheet();

  @override
  State<_CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends State<_CodeSheet> {
  final _field = GlobalKey<FormFieldState<String>>();

  void _submit() {
    if (!_field.currentState!.validate()) return;
    Navigator.pop(context, westernDigits(_field.currentState!.value!.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: _field,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l.numberUnderCode),
          validator: (v) => _barcode.hasMatch(westernDigits((v ?? '').trim()))
              ? null
              : l.codeLength,
          onFieldSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        _Lime(l.findIt, onPressed: _submit),
      ],
    );
  }
}
