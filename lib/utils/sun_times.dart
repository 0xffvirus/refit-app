import 'dart:math';

double _rad(double d) => d * pi / 180;
double _deg(double r) => r * 180 / pi;
double _wrap(double a, double by) => a - by * (a / by).floorToDouble();

/// Declination in degrees and the equation of time in hours, from the
/// Astronomical Almanac's low precision formulas.
(double, double) _sun(double julianDay) {
  final d = julianDay - 2451545.0;
  final g = _rad(_wrap(357.529 + 0.98560028 * d, 360));
  final q = _wrap(280.459 + 0.98564736 * d, 360);
  final l = _rad(_wrap(q + 1.915 * sin(g) + 0.020 * sin(2 * g), 360));
  final e = _rad(23.439 - 0.00000036 * d);
  final ra = _wrap(_deg(atan2(cos(e) * sin(l), cos(l))) / 15, 24);
  var equation = q / 15 - ra;
  if (equation > 12) equation -= 24;
  if (equation < -12) equation += 24;
  return (_deg(asin(sin(e) * sin(l))), equation);
}

/// When dawn (Fajr) and sunset (Maghrib) fall on [date], in the time zone of
/// the phone. [fajrAngle] is how far the sun is below the horizon at Fajr,
/// which differs by country.
({DateTime fajr, DateTime maghrib}) sunTimes(
  DateTime date, {
  required double latitude,
  required double longitude,
  required double fajrAngle,
}) {
  final midnight = DateTime.utc(date.year, date.month, date.day);
  final julianDay =
      midnight.millisecondsSinceEpoch / Duration.millisecondsPerDay +
      2440587.5 -
      longitude / 360;

  double noon(double hour) => 12 - _sun(julianDay + hour / 24).$2;

  // Hours from noon until the sun is [angle] degrees below the horizon, or
  // null where it never gets that low, as in northern summers.
  double? away(double angle, double hour) {
    final declination = _rad(_sun(julianDay + hour / 24).$1);
    final lat = _rad(latitude);
    final cosine =
        (-sin(_rad(angle)) - sin(declination) * sin(lat)) /
        (cos(declination) * cos(lat));
    return cosine.abs() > 1 ? null : _deg(acos(cosine)) / 15;
  }

  const horizon = 0.833; // refraction and the sun's radius
  final sunset = noon(18) + (away(horizon, 18) ?? 12);
  final sunrise = noon(6) - (away(horizon, 6) ?? 12);
  final dawn = away(fajrAngle, 5);
  final fajr = dawn == null
      ? sunrise - (24 - (sunset - sunrise)) / 7
      : noon(5) - dawn;

  DateTime at(double hours) {
    final local = midnight
        .add(Duration(seconds: ((hours - longitude / 15) * 3600).round()))
        .add(const Duration(seconds: 30))
        .toLocal();
    return DateTime(
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
    );
  }

  return (fajr: at(fajr), maghrib: at(sunset));
}

/// The Hijri month (1 to 12) and day by the arithmetic calendar. Can be a day
/// or two off the sighted one, so use it for hints only.
(int month, int day) approximateHijri(DateTime date) {
  final julianDay =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay +
      2440588;
  var l = julianDay - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  return (month, l - (709 * month) ~/ 24);
}
