import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../services/plus_service.dart';
import '../../services/usage.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

const privacyUrl =
    'https://github.com/0xffvirus/refit-app/blob/main/privacy_policy.md';
const _appleTermsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// What the server allows: for free in a month, with Plus in a day.
const _freeUses = 5, _plusUses = 50;

/// What Dibs Plus pays for, its prices, and the one-time supporter purchase.
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  late Future<({Package? yearly, Package? monthly, Package? supporter})>
  _offers;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Usage.instance.count(Used.plus);
    _offers = PlusService.instance.offers();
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

  Future<void> _buy(Package package, String thanks) =>
      _run(() async => await PlusService.instance.buy(package) ? thanks : null);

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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TopIcon(
                        'back',
                        MaterialLocalizations.of(context).backButtonTooltip,
                        () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      TopTitle(plus.hasAi ? l.plus : l.supporter),
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder(
                    future: _offers,
                    builder: (context, offers) => ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        4,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        if (plus.hasAi) ..._plus(l, plus, offers),
                        if (!plus.hasAi &&
                            offers.connectionState == ConnectionState.done &&
                            offers.data?.supporter == null)
                          ..._noStore(l),
                        if (offers.data?.supporter case final supporter?)
                          _thanks(l, supporter),
                        const SizedBox(height: 8),
                        _links(l),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _plus(
    AppLocalizations l,
    PlusService plus,
    AsyncSnapshot<({Package? yearly, Package? monthly, Package? supporter})>
    offers,
  ) {
    final mine = plus.isActive;
    final saving = _saving(l, offers.data);
    final plans = [
      if (offers.data?.yearly case final plan?) (plan, l.plusForYear),
      if (offers.data?.monthly case final plan?) (plan, l.plusForMonth),
    ];
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          header: true,
          child: Text(
            mine ? l.plusMine : l.plusTitle,
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.2),
            style: askStyle(l, 46),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Panel.rows(
        children: [
          ItemRow(art: 'phone', title: l.plusSay, subtitle: l.plusSayNote),
          ItemRow(art: 'camera', title: l.plusSnap, subtitle: l.plusSnapNote),
          ItemRow(
            art: 'letter',
            title: l.plusLetter,
            subtitle: l.plusLetterNote,
          ),
        ],
      ),
      _note(l.plusLimits(_freeUses, _plusUses)),
      const SizedBox(height: 18),
      if (!mine) ...[
        if (offers.connectionState != ConnectionState.done)
          BigButton(
            l.oneMoment,
            quiet: true,
            color: World.night.raised,
            onPressed: null,
          )
        else if (plans.isEmpty)
          ..._noStore(l)
        else ...[
          for (final (i, (plan, label)) in plans.indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            BigButton(
              label(plan.storeProduct.priceString),
              quiet: true,
              color: i == 0 ? World.done.field : World.night.raised,
              ink: i == 0 ? World.done.ink : null,
              onPressed: _busy ? null : () => _buy(plan, l.plusActive),
            ),
            if (i == 0 && saving != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  saving,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, height: 1.3),
                ),
              ),
          ],
          _note(l.renewNote, clear: true),
        ],
      ] else
        _note(l.renewNote),
      _note(l.plusFree),
      const SizedBox(height: 22),
    ];
  }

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
  String? _saving(
    AppLocalizations l,
    ({Package? yearly, Package? monthly, Package? supporter})? offers,
  ) {
    final year = offers?.yearly?.storeProduct;
    final month = offers?.monthly?.storeProduct;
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
