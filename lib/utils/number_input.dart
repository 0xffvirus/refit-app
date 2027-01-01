import 'package:intl/intl.dart' show NumberFormat;
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

final _grouped = RegExp(r'^\d{1,3}(,\d{3})+(\.\d*)?$');
final _plain = RegExp(r'^(\d+\.?\d*|\.\d+)$');

/// Digits and separators from Western, Arabic and Persian keyboards.
final numberInputFormatter = FilteringTextInputFormatter.allow(
  RegExp('[0-9$_arabicDigits$_persianDigits.,٫٬،]'),
);

/// [text] with Arabic and Persian digits as 0 to 9.
String westernDigits(String text) {
  for (var i = 0; i < 10; i++) {
    text = text
        .replaceAll(_arabicDigits[i], '$i')
        .replaceAll(_persianDigits[i], '$i');
  }
  return text;
}

/// Parses what a person types: Western, Arabic or Persian digits, with "." or
/// "," or "٫" for decimals. "1,500" means 1500, "81,5" means 81.5. Returns
/// null for anything else, including negative numbers.
double? parseNumber(String input) {
  var text = westernDigits(input.trim());
  text = text.replaceAll('٬', '').replaceAll('٫', '.').replaceAll('،', ',');
  text = _grouped.hasMatch(text)
      ? text.replaceAll(',', '')
      : text.replaceAll(',', '.');
  final value = _plain.hasMatch(text) ? double.parse(text) : null;
  return value != null && value.isFinite ? value : null;
}

/// Like [parseNumber], but null unless the value is a whole number.
int? parseWholeNumber(String input) {
  final value = parseNumber(input);
  return value != null && value == value.truncateToDouble()
      ? value.toInt()
      : null;
}

/// Form validator for optional amounts: blank is fine, unreadable is not.
String? Function(String?) optionalNumberValidator(AppLocalizations l) =>
    (value) =>
        value == null || value.trim().isEmpty || parseNumber(value) != null
        ? null
        : l.invalidNumber;

/// Form validator for a single required amount above zero.
String? Function(String?) positiveNumberValidator(
  AppLocalizations l, {
  bool whole = false,
}) => (value) {
  final number = whole
      ? parseWholeNumber(value ?? '')
      : parseNumber(value ?? '');
  return number != null && number > 0 ? null : l.invalidNumber;
};

final _formats = <int, NumberFormat>{};

/// A number for display: grouped thousands, and up to [decimals] places.
String formatNumber(num value, {int decimals = 0}) => _formats
    .putIfAbsent(
      decimals,
      () => NumberFormat(
        '#,##0${decimals > 0 ? '.${'#' * decimals}' : ''}',
        'en',
      ),
    )
    .format(value);

/// With its sign, as in +200. The marks keep the sign on the correct side of
/// the number in Arabic.
String signed(num value, {int decimals = 0}) =>
    '\u2066${value > 0 ? '+' : ''}${formatNumber(value, decimals: decimals)}\u2069';
