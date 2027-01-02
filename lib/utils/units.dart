import 'number_input.dart';

/// Pounds and feet instead of kilos and centimetres. The database always keeps
/// kilos and centimetres; only what is shown and typed changes. Set through
/// `LocaleProvider.setUsUnits`, which also rebuilds what shows it.
bool usUnits = false;

const _pound = 0.45359237, _inch = 2.54;

/// Without what is left over from turning a number there and back.
double _clean(double v) => (v * 10000).roundToDouble() / 10000;

/// Kilos as the number people see, and back.
double massShown(double kg) => usUnits ? _clean(kg / _pound) : kg;
double massStored(double shown) => usUnits ? shown * _pound : shown;

/// Centimetres as the number people see, and back.
double lengthShown(double cm) => usUnits ? _clean(cm / _inch) : cm;
double lengthStored(double shown) => usUnits ? shown * _inch : shown;

/// The weight of a body.
String weightOf(double kg) => formatNumber(massShown(kg), decimals: 1);

/// The weight of a lift.
String kilos(double kg) =>
    formatNumber(massShown(kg), decimals: usUnits ? 1 : 2);

/// A measure of the body. Inches are measured in quarters.
String lengthOf(double cm) {
  final shown = lengthShown(cm);
  return formatNumber(shown, decimals: usUnits && shown * 4 % 1 == 0 ? 2 : 1);
}

/// One step up or down on a bar. A weight that was logged in kilos lands on
/// one that can be put together in pounds.
double stepped(double shown, double by) {
  final to = shown + by;
  final odd = usUnits && ((to * 2).round() - to * 2).abs() > 0.01;
  return odd ? (to / 2.5).round() * 2.5 : to;
}

/// The bars of a gym, in kilos, the usual one first.
List<double> get bars => usUnits
    ? [
        for (final bar in const [45.0, 35.0, 15.0]) massStored(bar),
      ]
    : const [20, 15, 10];

/// The discs for one side of a [bar], heaviest first, in kilos.
List<double> platesFor(double weight, double bar) {
  var left = (massShown(weight) - massShown(bar)) / 2;
  final plates = <double>[];
  for (final plate
      in usUnits
          ? const [45.0, 35.0, 25.0, 10.0, 5.0, 2.5]
          : const [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25]) {
    while (left >= plate - 0.001) {
      plates.add(massStored(plate));
      left -= plate;
    }
  }
  return plates;
}
