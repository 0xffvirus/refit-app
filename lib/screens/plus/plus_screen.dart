import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../pet/pet.dart';
import '../../pet/pet_painter.dart';
import '../../pet/pet_view.dart';
import '../../services/people.dart';
import '../../services/pet_service.dart';
import '../../services/plus_service.dart';
import '../../services/sounds.dart';
import '../../services/usage.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

const privacyUrl =
    'https://github.com/0xffvirus/refit-app/blob/main/privacy_policy.md';
const _appleTermsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// What the server allows: for free in all, with Plus in a day.
const _freeUses = 5, _plusUses = 50;

/// A picture, or him in a scarf without one, what it is called, a line about it
/// and its colours.
typedef _Item = (String? art, String title, String note, World world);

/// What comes with Dibs Plus, its prices, and the one-time supporter purchase.
class PlusScreen extends StatefulWidget {
  /// At the end of the first run: with a way past it in words, and without the
  /// supporter purchase.
  final bool first;

  /// Who it is for and the day they just put together, when that is known.
  final String name, day;

  const PlusScreen({
    super.key,
    this.first = false,
    this.name = '',
    this.day = '',
  });

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  late Future<Offers> _offers;
  bool _busy = false;

  /// The year is chosen to begin with.
  bool _monthly = false;

  final _pet = Pet(x: 195, y: 146, scale: 0.46, instead: 'phone')
    ..be(Habitually.listen);

  @override
  void initState() {
    super.initState();
    Usage.instance.count(Used.plus);
    _offers = PlusService.instance.offers();
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    String? message;
    try {
      message = await action();
    } on PlatformException {
      message = l.purchaseFailed;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) showMessage(context, message);
  }

  Future<void> _buy(Package package, String thanks) => _run(() async {
    if (!await PlusService.instance.buy(package)) return null;
    Sounds.play(Sound.party);
    _pet
      ..be(Habitually.idle)
      ..act(PetAct.cheer);
    return thanks;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plus = context.watch<PlusService>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: World.night.field,
        body: InWorld(
          World.night,
          child: SafeArea(
            bottom: false,
            child: FutureBuilder(
              future: _offers,
              builder: (context, offers) => Column(
                children: [
                  _top(l, plus),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        if (plus.hasAi) ..._plus(l, plus, offers),
                        if (!plus.hasAi &&
                            offers.connectionState == ConnectionState.done &&
                            offers.data?.supporter == null)
                          ..._noStore(l),
                        if (offers.data?.supporter case final supporter?
                            when !widget.first)
                          _thanks(l, supporter),
                        const SizedBox(height: 8),
                        _links(l),
                      ],
                    ),
                  ),
                  if (plus.hasAi)
                    if (_foot(l, plus, offers.data) case final foot?)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          max(12, MediaQuery.paddingOf(context).bottom),
                        ),
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.2,
                          child: foot,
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

  Widget _top(AppLocalizations l, PlusService plus) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          if (!widget.first) ...[
            TopIcon(
              'back',
              MaterialLocalizations.of(context).backButtonTooltip,
              () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
          ] else
            const SizedBox(width: 12),
          TopTitle(plus.hasAi ? l.plus : l.supporter),
          if (widget.first && !plus.isActive) ...[
            const Spacer(),
            Pressable(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 11,
                ),
                child: Text(
                  l.notNow,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  List<Widget> _plus(
    AppLocalizations l,
    PlusService plus,
    AsyncSnapshot<Offers> offers,
  ) {
    final mine = plus.isActive;
    final has = offers.data;
    final plans = has?.yearly != null || has?.monthly != null;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          header: true,
          child: Text(
            mine
                ? l.plusMine
                : widget.name.isEmpty
                ? l.plusTitle
                : l.plusFor(widget.name),
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
            style: askStyle(l, 46),
          ),
        ),
      ),
      if (widget.day.isNotEmpty && !mine)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            l.plusForDay(widget.day),
            style: const TextStyle(fontSize: 20, height: 1.3),
          ),
        ),
      SizedBox(
        height: 150,
        child: LayoutBuilder(
          builder: (context, box) => PetView(_pet..x = box.maxWidth / 2),
        ),
      ),
      if (widget.first) _tiles(_has(l)) else _rows(_has(l)),
      if (!mine) ...[
        const SizedBox(height: 16),
        if (offers.connectionState != ConnectionState.done)
          BigButton(
            l.oneMoment,
            quiet: true,
            color: World.night.raised,
            onPressed: null,
          )
        else if (!plans)
          ..._noStore(l)
        else ...[
          if (has!.yearly case final year?)
            _Plan(
              name: l.aYear,
              price: year.storeProduct.priceString,
              notes: [
                ?_saving(l, has),
                if (has.freeDays > 0) l.freeFirst(has.freeDays),
              ],
              selected: !_isMonthly(has),
              first: true,
              last: has.monthly == null,
              onTap: () => _choose(false),
            ),
          if (has.monthly case final month?) ...[
            const SizedBox(height: 3),
            _Plan(
              name: l.aMonth,
              price: month.storeProduct.priceString,
              selected: _isMonthly(has),
              first: has.yearly == null,
              last: true,
              onTap: () => _choose(true),
            ),
          ],
        ],
      ],
      _note(l.plusLimits(_freeUses, _plusUses)),
      _note(l.plusFree),
      const SizedBox(height: 22),
    ];
  }

  List<_Item> _has(AppLocalizations l) => [
    ('phone', l.plusSay, l.plusSayNote, World.water),
    ('scales', l.plusPlan, l.plusPlanNote, World.food),
    ('clipboard', l.plusPrograms, l.plusProgramsNote, World.move),
    ('plates', l.plusHistory, l.plusHistoryNote, World.calm),
    if (People.instance.available)
      ('whistle', l.morePeople, l.morePeopleNote, World.done),
    (null, l.plusLooks, l.plusLooksNote, World.water),
  ];

  Widget _picture(String? art, double size) => art == null
      ? CustomPaint(
          size: Size.square(size),
          painter: PetPainter(
            Pet(x: size * .42, y: size * .98, scale: size / 310, shadow: false)
              ..outfit = Outfit.scarf,
            World.water,
            mirror: Directionality.of(context) == TextDirection.rtl,
          ),
        )
      : ObjectArt(art, size: size);

  Widget _rows(List<_Item> items) => Panel.rows(
    children: [
      for (final (art, title, note, _) in items)
        ItemRow(picture: _picture(art, 48), title: title, subtitle: note),
    ],
  );

  /// Two beside each other in the first run, so that the prices are in sight.
  Widget _tiles(List<_Item> items) => Column(
    children: [
      for (var i = 0; i < items.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 3),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var k = i; k < min(i + 2, items.length); k++) ...[
                if (k > i) const SizedBox(width: 3),
                Expanded(child: _tile(items[k], k, items.length)),
              ],
            ],
          ),
        ),
      ],
    ],
  );

  Widget _tile(_Item item, int i, int of) {
    final (art, title, _, world) = item;
    Radius corner(bool outside) => Radius.circular(outside ? 26 : 8);
    final last = i >= of - (of.isOdd ? 1 : 2);
    final alone = of.isOdd && i == of - 1;
    return InWorld(
      world,
      paint: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 12, 6),
        decoration: BoxDecoration(
          color: world.field,
          borderRadius: BorderRadiusDirectional.only(
            topStart: corner(i == 0),
            topEnd: corner(i == 1),
            bottomStart: corner(last && i.isEven),
            bottomEnd: corner(last && (i.isOdd || alone)),
          ),
        ),
        child: Row(
          children: [
            _picture(art, 42),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isMonthly(Offers offers) => _monthly || offers.yearly == null;

  void _choose(bool monthly) {
    HapticFeedback.selectionClick();
    Sounds.play(Sound.tap);
    setState(() => _monthly = monthly);
  }

  /// The way to pay stays in sight, with the price on it.
  Widget? _foot(AppLocalizations l, PlusService plus, Offers? offers) {
    if (plus.isActive) {
      return widget.first
          ? _lime(l.openMyDay, () => Navigator.pop(context))
          : _note(l.renewNote);
    }
    if (offers == null) return null;
    final plan = _isMonthly(offers) ? offers.monthly : offers.yearly;
    if (plan == null) return null;
    final price = plan.storeProduct.priceString;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _lime(
          _isMonthly(offers)
              ? l.plusForMonth(price)
              : offers.freeDays > 0
              // What it costs is as large as what is free.
              ? l.freeThen(offers.freeDays, price)
              : l.plusForYear(price),
          _busy ? null : () => _buy(plan, l.plusActive),
        ),
        _note(l.renewNote, clear: true),
      ],
    );
  }

  Widget _lime(String label, VoidCallback? onPressed) => SizedBox(
    width: double.infinity,
    child: BigButton(
      label,
      quiet: true,
      color: World.done.field,
      ink: World.done.ink,
      onPressed: onPressed,
    ),
  );

  List<Widget> _noStore(AppLocalizations l) => [
    Panel(child: Text(l.storeUnavailable)),
    const SizedBox(height: 8),
    BigButton(
      l.tryAgain,
      quiet: true,
      color: World.night.raised,
      onPressed: () => setState(() => _offers = PlusService.instance.offers()),
    ),
  ];

  /// What a year comes to next to twelve months, when the store says so.
  String? _saving(AppLocalizations l, Offers offers) {
    final year = offers.yearly?.storeProduct;
    final month = offers.monthly?.storeProduct;
    final perMonth = year?.pricePerMonthString;
    if (year == null || month == null || perMonth == null) return null;
    if (year.currencyCode != month.currencyCode || month.price <= 0) {
      return null;
    }
    final percent = (100 - year.price / (month.price * 12) * 100).floor();
    return percent > 0 ? l.yearSaves(perMonth, percent) : null;
  }

  Widget _thanks(AppLocalizations l, Package supporter) => InWorld(
    World.wine,
    paint: false,
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: World.wine.field,
        borderRadius: BorderRadius.circular(34),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const ObjectArt('cup', size: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.justThanks,
                      style: const TextStyle(
                        fontSize: 27,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l.justThanksNote,
                      style: const TextStyle(fontSize: 18, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BigButton(
            l.giveOnce(supporter.storeProduct.priceString),
            small: true,
            onPressed: _busy ? null : () => _buy(supporter, l.thanksForSupport),
          ),
        ],
      ),
    ),
  );

  Widget _links(AppLocalizations l) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    children: [
      for (final (label, onTap) in [
        (
          l.restorePurchases,
          _busy
              ? null
              : () => _run(
                  () async => await PlusService.instance.restore()
                      ? l.plusActive
                      : l.nothingToRestore,
                ),
        ),
        if (Platform.isIOS)
          (l.terms, () => launchUrl(Uri.parse(_appleTermsUrl))),
        (l.privacyPolicy, () => launchUrl(Uri.parse(privacyUrl))),
      ])
        Pressable(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 18,
                height: 1.3,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
    ],
  );

  /// What someone agrees to by paying is [clear], not grey.
  Widget _note(String text, {bool clear = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 17,
        height: 1.35,
        color: clear ? null : World.night.quiet,
      ),
    ),
  );
}

/// One way to pay, with its price as the largest thing on it.
class _Plan extends StatelessWidget {
  final String name, price;
  final List<String> notes;
  final bool selected, first, last;
  final VoidCallback onTap;

  const _Plan({
    required this.name,
    required this.price,
    this.notes = const [],
    required this.selected,
    required this.first,
    required this.last,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final world = selected ? World.done : World.night;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: InWorld(
        world,
        paint: false,
        child: Pressable(
          selected: selected,
          scale: 0.98,
          radius: 26,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? world.field : world.raised,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(first ? 26 : 8),
                bottom: Radius.circular(last ? 26 : 8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 23,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      for (final note in notes)
                        Text(
                          note,
                          style: const TextStyle(fontSize: 17, height: 1.3),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
