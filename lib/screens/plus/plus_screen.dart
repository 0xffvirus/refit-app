import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../l10n/app_localizations.dart';
import '../../services/plus_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/ui.dart';

const _privacyUrl =
    'https://github.com/0xffvirus/refit-app/blob/main/privacy_policy.md';
const _appleTermsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// What Refit Plus adds, its price, and the one-time supporter purchase.
class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  late Future<({Package? yearly, Package? supporter})> _offers;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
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
    return Scaffold(
      appBar: AppBar(title: Text(plus.hasAi ? l.plus : l.supporter)),
      body: FutureBuilder(
        future: _offers,
        builder: (context, snapshot) {
          final yearly = plus.hasAi ? snapshot.data?.yearly : null;
          final supporter = snapshot.data?.supporter;
          final loading = snapshot.connectionState != ConnectionState.done;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (plus.hasAi) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    l.plusTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 16),
                Panel.rows(
                  children: [
                    for (final (icon, text) in [
                      (Icons.photo_camera_outlined, l.plusPoints[0]),
                      (Icons.notes_outlined, l.plusPoints[1]),
                    ])
                      ItemRow(icon: icon, title: text),
                  ],
                ),
                _note(l.plusLimits),
                const SizedBox(height: 16),
              ],
              if (plus.isActive)
                Panel(child: Text(l.plusActive))
              else if (loading)
                const Center(child: CircularProgressIndicator())
              else if (yearly == null && supporter == null) ...[
                Panel(child: Text(l.storeUnavailable)),
                const SizedBox(height: 8),
                SoftButton(
                  l.tryAgain,
                  onPressed: () =>
                      setState(() => _offers = PlusService.instance.offers()),
                ),
              ] else if (yearly != null) ...[
                Text(
                  l.perYear(yearly.storeProduct.priceString),
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : () => _buy(yearly, l.plusActive),
                  child: Text(l.subscribe),
                ),
                _note(l.renewNote),
              ],
              _note(l.plusFree),
              const SizedBox(height: 16),
              Panel.rows(
                children: [
                  if (supporter != null)
                    ItemRow(
                      icon: Icons.favorite_outline,
                      title: l.supporter,
                      subtitle: l.supporterPrice(
                        supporter.storeProduct.priceString,
                      ),
                      onTap: _busy
                          ? null
                          : () => _buy(supporter, l.thanksForSupport),
                    ),
                  ItemRow(
                    icon: Icons.restore_outlined,
                    title: l.restorePurchases,
                    onTap: _busy
                        ? null
                        : () => _run(
                            () async => await PlusService.instance.restore()
                                ? l.plusActive
                                : l.nothingToRestore,
                          ),
                  ),
                  ItemRow(
                    icon: Icons.lock_outline,
                    title: l.privacyPolicy,
                    onTap: () => launchUrl(Uri.parse(_privacyUrl)),
                  ),
                  if (Platform.isIOS)
                    ItemRow(
                      icon: Icons.description_outlined,
                      title: l.terms,
                      onTap: () => launchUrl(Uri.parse(_appleTermsUrl)),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, color: AppColors.textTertiary),
    ),
  );
}
