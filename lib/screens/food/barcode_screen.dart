import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../l10n/app_localizations.dart';

/// Returns the first product barcode the camera sees.
class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key});

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> {
  bool _found = false;

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (_found || code == null || !RegExp(r'^\d{8,14}$').hasMatch(code)) return;
    _found = true;
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.scanBarcode)),
      body: MobileScanner(
        onDetect: _onDetect,
        errorBuilder: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l.cameraDenied, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
