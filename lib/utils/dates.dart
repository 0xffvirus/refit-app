/// `YYYY-MM-DD`, the way dates are stored in the database.
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Calendar days, so a clock change can't skip or repeat one the way adding
/// 24 hours can.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Weeks run Sunday to Saturday everywhere in the app.
DateTime sundayOf(DateTime d) => addDays(d, -(d.weekday % 7));

/// `17:05`
String clockTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
