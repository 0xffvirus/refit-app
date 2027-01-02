import 'dart:math';
import 'package:flutter/material.dart';
import '../figure/muscles.dart';
import '../models/card_look.dart';
import '../models/program.dart';
import '../services/parts.dart';
import '../utils/exercises.dart' show Load;
import '../utils/number_input.dart';
import '../utils/units.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static LocalizationsDelegate<AppLocalizations> get delegate =>
      _AppLocalizationsDelegate(usUnits);

  bool get isArabic => locale.languageCode == 'ar';

  String get _lang => locale.languageCode;

  String _t(String ar, String en) => _lang == 'ar' ? ar : en;

  // ── Today ──
  String get progressTab => _t('التقدّم', 'Progress');
  String get more => _t('المزيد', 'More');
  String get settings => _t('الإعدادات', 'Settings');
  String get on => _t('مفعّل', 'On');
  String get off => _t('متوقف', 'Off');
  String longDate(DateTime d) =>
      _t('${d.day} ${months[d.month - 1]}', '${d.day} ${months[d.month - 1]}');
  String monthShort(DateTime d) =>
      _t(months[d.month - 1], months[d.month - 1].substring(0, 3));
  String shortMonthDay(DateTime d) => '${d.day} ${monthShort(d)}';
  String shortDate(DateTime d) =>
      '${weekdaysShort[d.weekday % 7]} ${d.day}/${d.month}';
  String doneOf(int done, int total) =>
      _t('$done من $total', '$done of $total');
  String get allHabits => _t('كل العادات', 'All habits');
  String get nothingDueToday =>
      _t('لا عادات مجدولة اليوم', 'No habits planned today');
  String get food => _t('الأكل', 'Food');
  String get addFood => _t('أضف طعاماً', 'Add food');
  String get mood => _t('المزاج', 'Mood');
  String get workout => _t('التمرين', 'Workout');
  String get resume => _t('أكمل', 'Resume');
  String get log => _t('سجّل', 'Log');
  String get undo => _t('تراجع', 'Undo');
  String get edit => _t('تعديل', 'Edit');
  String get close => _t('إغلاق', 'Close');
  String get previousDay => _t('اليوم السابق', 'Previous day');
  String get nextDay => _t('اليوم التالي', 'Next day');
  String removed(String what) => _t('حُذف: $what', 'Removed $what');
  String get kcal => _t('سعرة', 'kcal');
  String get gram => _t('جم', 'g');
  String addMl(int ml) => _t('أضف $ml مل', 'Add $ml ml');
  String asOf(String date) => _t('بتاريخ $date', 'on $date');
  String lastDrink(Duration ago) =>
      _t('آخر شربة قبل ${duration(ago)}', 'Last drink ${duration(ago)} ago');
  String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return [
      if (h > 0) _t('$h س', '$h h'),
      if (m > 0 || h == 0) _t('$m د', '$m min'),
    ].join(' ');
  }

  // ── Habits ──
  String get newHabit => _t('عادة جديدة', 'New habit');
  String get editHabit => _t('عدّل العادة', 'Change this habit');
  String get firstHabit => _t('عادتك الأولى', 'Your first habit');
  String get whatHabit => _t('ما العادة؟', 'What’s the habit?');
  String get whatIsIt => _t('ما هي؟', 'What is it?');
  String get inAFewWords => _t('بكلمات قليلة', 'In a few words');
  String get ownHabitHint => _t('تعلّم العود', 'Learn the oud');
  String get ownHabit => _t('أكتب عادتي', 'Write my own');
  String get useThis => _t('استخدمها', 'Use this');
  String get saveNow => _t('احفظ الآن', 'Save now');
  String get saveHabit => _t('احفظ العادة', 'Save habit');
  String get saveChanges => _t('احفظ التعديل', 'Save changes');
  String get likeThis => _t('هكذا؟', 'Like this?');
  String get itsYours => _t('صارت عادتك.', 'It’s yours.');
  String get changed => _t('تم التعديل.', 'Changed.');
  String presetName(String icon) => switch (icon) {
    'book' => _t('القراءة', 'Read'),
    'walk' => _t('المشي', 'Walk'),
    'gym' => _t('النادي', 'Gym'),
    'quran' => _t('الورد', 'Quran'),
    'stretch' => _t('الإطالة', 'Stretch'),
    'sleep' => _t('النوم مبكراً', 'Sleep early'),
    'write' => _t('الكتابة', 'Write'),
    'mat' => _t('صلاة الضحى', 'Duha prayer'),
    'pill' => _t('الفيتامينات', 'Vitamins'),
    'toothbrush' => _t('الأسنان', 'Teeth'),
    'plant' => _t('الزرع', 'Plants'),
    'money' => _t('الادخار', 'Save money'),
    'call' => _t('صلة الرحم', 'Call family'),
    _ => _t('الطبخ في البيت', 'Cook at home'),
  };
  String howMuch(String unit) => switch (unit) {
    '' => _t('هل لها كمية؟', 'Count it?'),
    'min' => _t('كم دقيقة؟', 'How long?'),
    'page' => _t('كم صفحة؟', 'How many pages?'),
    'time' => _t('كم مرة؟', 'How many times?'),
    _ => _t('كم الكمية؟', 'How much?'),
  };
  String get amountLabel => _t('الكمية', 'How much');
  String unitName(String unit) => switch (unit) {
    '' => _t('بلا كمية', 'Just do it'),
    'min' => _t('دقائق', 'Minutes'),
    'page' => _t('صفحات', 'Pages'),
    'time' => _t('مرات', 'Times'),
    'rial' => _t('ريالات', 'Riyals'),
    _ => unit,
  };

  /// The word after a number. A unit someone typed stays as it is.
  String unitWord(int n, String unit) {
    final few = n > 2 && n < 11;
    final one = n == 1;
    return switch (unit) {
      'min' => _t(few ? 'دقائق' : 'دقيقة', 'min'),
      'page' => _t(few ? 'صفحات' : 'صفحة', one ? 'page' : 'pages'),
      'time' => _t(few ? 'مرات' : 'مرة', one ? 'time' : 'times'),
      'rial' => _t(few ? 'ريالات' : 'ريالاً', one ? 'riyal' : 'riyals'),
      'day' => _t(few || n == 0 ? 'أيام' : 'يوماً', one ? 'day' : 'days'),
      'week' => _t(
        few || n == 0 ? 'أسابيع' : 'أسبوعاً',
        one ? 'week' : 'weeks',
      ),
      _ => unit,
    };
  }

  /// `15 min`. Arabic has words of its own for one and two.
  String amount(int n, String unit) {
    if (isArabic && (n == 1 || n == 2)) {
      final word = switch (unit) {
        'min' => ('دقيقة واحدة', 'دقيقتان'),
        'page' => ('صفحة واحدة', 'صفحتان'),
        'time' => ('مرة واحدة', 'مرتان'),
        'rial' => ('ريال واحد', 'ريالان'),
        'day' => ('يوم واحد', 'يومان'),
        'week' => ('أسبوع واحد', 'أسبوعان'),
        _ => null,
      };
      if (word != null) return n == 1 ? word.$1 : word.$2;
    }
    return '${formatNumber(n)} ${unitWord(n, unit)}'.trim();
  }

  /// `3 of 15 min`
  String amountOf(int done, int total, String unit) => _t(
    '${formatNumber(done)} من ${amount(total, unit)}',
    '${formatNumber(done)} of ${amount(total, unit)}',
  );
  String get whichDays => _t('أي أيام؟', 'Which days?');
  String get everyDay => _t('كل يوم', 'Every day');
  String get workDays => _t('أيام الدوام', 'Work days');
  String get timesAWeek => _t('مرات في الأسبوع', 'Times a week');
  String nTimesAWeek(int n) => _t(
    '${amount(n, 'time')} في الأسبوع',
    n == 1
        ? 'Once a week'
        : n == 2
        ? 'Twice a week'
        : '$n times a week',
  );

  /// `Every Mon and Thu`. [weekdays] are bits with Sunday first.
  String habitDays(int weekdays, int weeklyTarget) {
    if (weeklyTarget > 0) return nTimesAWeek(weeklyTarget);
    if (weekdays == 127) return everyDay;
    if (weekdays == 31) return workDays;
    final names = [
      for (var d = 0; d < 7; d++)
        if (weekdays & (1 << d) != 0) weekdaysShort[d],
    ];
    if (names.length > 3) {
      return _t(
        '${amount(names.length, 'day')} في الأسبوع',
        '${names.length} days a week',
      );
    }
    if (names.length == 1) return _t('كل ${names[0]}', 'Every ${names[0]}');
    return _t(
      'كل ${names.join(' و')}',
      'Every ${names.take(names.length - 1).join(', ')} and ${names.last}',
    );
  }

  String get whatTime => _t('في أي وقت؟', 'What time?');
  String get anyTime => _t('أي وقت', 'Any time');
  String partOfDay(int hour) => switch (hour) {
    < 6 => _t('باكراً', 'early'),
    < 11 => _t('صباحاً', 'in the morning'),
    < 14 => _t('ظهراً', 'around noon'),
    < 17 => _t('عصراً', 'in the afternoon'),
    < 21 => _t('مساءً', 'in the evening'),
    _ => _t('قبل النوم', 'before bed'),
  };
  String get picture => _t('الصورة', 'Picture');
  String get color => _t('اللون', 'Colour');
  String colorName(int color) => switch (color) {
    1 => _t('أزرق', 'Blue'),
    3 => _t('كريمي', 'Cream'),
    4 => _t('برتقالي', 'Orange'),
    5 => _t('وردي', 'Pink'),
    7 => _t('ليموني', 'Lime'),
    8 => _t('أسود', 'Black'),
    _ => _t('عنابي', 'Wine'),
  };
  String get month => _t('الشهر', 'Month');
  String notToday(int n) => _t('ليست اليوم: $n', 'Not today: $n');
  String get others => _t('غيرها', 'Others');
  String get otherHabits => _t('ليست اليوم', 'Not today');
  String get allForToday =>
      _t('كل عاداتك لليوم.', 'All your habits are for today.');
  String get tapWhenDone => _t('اضغط إذا تمت', 'Tap when it’s done');
  String get dragForPart =>
      _t('اسحب لتسجيل جزء', 'Tap when done, drag for part');
  String itsMonth(String name) => _t('شهر $name', '$name, its month');
  String notDone(String name) => _t('لم تتم: $name', '$name, not done');
  String habitSoFar(String name, String amount) =>
      _t('$name: $amount', '$name, $amount');
  String get newWord => _t('جديدة', 'New');
  String doneOfLast(int done, int of) =>
      _t('$done من آخر $of', '$done of the last $of');
  String ofTheLast(int n) => _t('من آخر $n', 'of the last $n');
  String get earlier => _t('الأقدم', 'Earlier');
  String get laterDays => _t('الأحدث', 'Later');
  String fromTo(String from, String to) => _t('$from إلى $to', '$from to $to');
  String get forgotADay =>
      _t('نسيت تسجيل يوم؟ اضغط عليه.', 'Forgot to tick a day? Tap it.');
  String get freeDay => _t('يوم حر', 'free day');
  String get notDoneShort => _t('لم تتم', 'Not done');
  String get notDoneWord => _t('لم تتم', 'not done');
  String get inARowNow => _t('على التوالي الآن', 'in a row now');
  String get longestYet => _t('أطول مدة حتى الآن', 'the longest yet');
  String get remindMe => _t('ذكّرني', 'Remind me');
  String get noReminder => _t('بدون تذكير', 'No reminder');
  String get didItToday => _t('أنجزتها اليوم', 'I did it today');
  String get doneToday => _t('تمت اليوم', 'Done today');
  String get archive => _t('أرشفة', 'Archive');
  String get archived => _t('المؤرشفة', 'Archived');
  String get restore => _t('أعِدها', 'Bring back');
  String habitArchived(String name) => _t('أُرشفت: $name', 'Archived $name');
  String get deleteHabitNote => _t(
    'يُحذف كل سجلّها. الأرشفة تحفظه، وتستطيع إعادتها متى شئت.',
    'This erases its whole history. Archiving keeps it, and you can bring it '
        'back whenever you like.',
  );
  String streakDays(int n) => _t(
    n == 2
        ? 'يومان متتاليان'
        : n <= 10
        ? '$n أيام متتالية'
        : '$n يوماً متتالياً',
    '$n days in a row',
  );
  String streakWeeks(int n) => _t(
    n == 2
        ? 'أسبوعان متتاليان'
        : n <= 10
        ? '$n أسابيع متتالية'
        : '$n أسبوعاً متتالياً',
    '$n weeks in a row',
  );
  String timesThisWeek(int done, int target) =>
      _t('$done من $target هذا الأسبوع', '$done of $target this week');
  List<(String icon, String name)> get ramadanHabits => [
    ('quran', _t('ورد القرآن', 'Read Quran')),
    ('mosque', _t('التراويح', 'Taraweeh')),
    ('money', _t('صدقة', 'Charity')),
    ('walk', _t('المشي بعد الإفطار', 'Walk after iftar')),
  ];

  // ── Home ──
  String get addSomething => _t('أضف شيئاً', 'Add something');
  String get whatDidYouDo => _t('ماذا فعلت؟', 'What did you do?');

  /// [pet] is who can be told, when that is possible.
  String slideToOne(String? pet) => pet == null
      ? _t('اضغط واحدة أو مرّر إليها', 'Tap one, or slide to it')
      : _t('مرّر إلى واحدة، أو قلها ل$pet', 'Slide to one, or just tell $pet');
  String dropName(String drop, String pet) => switch (drop) {
    'water' => water,
    'food' => food,
    'tell' => _t('قل ل$pet', 'Tell $pet'),
    'habit' => _t('عادة', 'Habit'),
    _ => workout,
  };
  String dropHint(String drop) => switch (drop) {
    'water' => _t(
      'كأس أو قارورة أو أي كمية',
      'A glass, a bottle or any amount',
    ),
    'food' => _t(
      'وجباتك المعتادة أو بحث أو مسح',
      'Your usual meals, search or scan',
    ),
    'tell' => _t('«بيضتان وكأس لبن»', '“Two eggs and a glass of laban”'),
    'habit' => _t('أنجز عادة من عادات اليوم', 'Tick one for today'),
    _ => _t('أكمل تمرين اليوم', 'Carry on with today’s workout'),
  };
  String get seeWholeDay => _t('اليوم كاملاً', 'See the whole day');
  String soFar(String day) => _t('$day حتى الآن', '$day, so far');
  String yes(String what) => _t('نعم، $what', 'Yes, $what');
  String get yesPlain => _t('نعم', 'Yes');
  String get noPlain => _t('لا', 'No');
  String get yesDone => _t('نعم، تم', 'Yes, done');
  String get later => _t('لاحقاً', 'Later');
  String get somethingElse => _t('شيء آخر', 'Something else');
  String get askWater => _t('تشرب ماء؟', 'Some water?');
  String get askStart => _t('بماذا تبدأ؟', 'Where do we start?');
  String get askStartBody =>
      _t('اختر عادة واحدة تكفي', 'One habit is enough for now');
  String get pickHabit => _t('اختر عادة', 'Pick a habit');
  String askWorkout(DayKind day) => _ofDay(
    day,
    ',يوم الدفع؟,يوم السحب؟,يوم الأرجل؟,الجزء العلوي؟,الجزء السفلي؟,كل الجسم؟,يوم الصدر والظهر؟,يوم الأكتاف والذراع؟',
    ',Push day?,Pull day?,Leg day?,Upper body?,Lower body?,Full body day?,Chest and back?,Arm day?',
    _t('${day.name} اليوم؟', '${day.name} today?'),
  );
  String workoutAhead(int n, String first) => _t(
    '${exerciseCount(n)}، أولها $first',
    '${exerciseCount(n)}. $first first',
  );
  String askMeal(String meal) => switch (meal) {
    'breakfast' => _t('أفطرت؟', 'Had breakfast?'),
    'lunch' => _t('تغدّيت؟', 'Had lunch?'),
    'dinner' => _t('تعشّيت؟', 'Had dinner?'),
    _ => _t('أفطرت؟', 'Broke your fast?'),
  };
  static const _habitQuestions = [
    ('الذهاب للنادي', 'Go to the gym', 'ذهبت إلى النادي؟', 'Gym today?'),
    ('المشي', 'Walk', 'مشيت اليوم؟', 'Walked today?'),
    ('القراءة', 'Read', 'قرأت اليوم؟', 'Read today?'),
    ('ورد القرآن', 'Read Quran', 'قرأت وردك اليوم؟', 'Quran today?'),
    ('النوم مبكراً', 'Sleep early', 'نمت مبكراً؟', 'Slept early?'),
    (
      'عشر دقائق هدوء',
      'Ten quiet minutes',
      'أخذت عشر دقائق هدوء؟',
      'Ten quiet minutes?',
    ),
    ('النادي', 'Gym', 'ذهبت إلى النادي؟', 'Gym today?'),
    ('الورد', 'Quran', 'قرأت وردك اليوم؟', 'Quran today?'),
    ('الإطالة', 'Stretch', 'مدّدت عضلاتك؟', 'Stretched today?'),
    ('الكتابة', 'Write', 'كتبت اليوم؟', 'Written today?'),
    ('صلاة الضحى', 'Duha prayer', 'صلّيت الضحى؟', 'Prayed Duha?'),
    ('الفيتامينات', 'Vitamins', 'أخذت الفيتامينات؟', 'Had your vitamins?'),
    ('الأسنان', 'Teeth', 'فرّشت أسنانك؟', 'Brushed your teeth?'),
    ('الزرع', 'Plants', 'سقيت الزرع؟', 'Watered the plants?'),
    ('الادخار', 'Save money', 'ادّخرت اليوم؟', 'Saved today?'),
    ('صلة الرحم', 'Call family', 'كلّمت أهلك؟', 'Called your family?'),
    ('الطبخ في البيت', 'Cook at home', 'طبخت اليوم؟', 'Cooked today?'),
    ('الدراسة', 'Study', 'درست اليوم؟', 'Studied today?'),
    ('بدون سكر', 'No sugar', 'يوم بلا سكر؟', 'No sugar today?'),
    ('التراويح', 'Taraweeh', 'صلّيت التراويح؟', 'Prayed Taraweeh?'),
    ('صدقة', 'Charity', 'تصدّقت اليوم؟', 'Gave charity today?'),
    (
      'المشي بعد الإفطار',
      'Walk after iftar',
      'مشيت بعد الإفطار؟',
      'Walked after iftar?',
    ),
  ];

  /// The ready-made habits are asked about in a proper sentence, and other
  /// names as they are.
  String askHabit(String name) {
    for (final (ar, en, askAr, askEn) in _habitQuestions) {
      if (name == ar || name == en) return _t(askAr, askEn);
    }
    return _t('$name، تم؟', '$name, done?');
  }

  String mlToGoToday(String ml) => _t('بقي $ml مل اليوم', '$ml ml to go today');
  String ofMl(String ml) => _t('من $ml مل', 'of $ml ml');
  String ofKcal(String kcal) => _t('من $kcal سعرة', 'of $kcal kcal');
  String get kcalToday => _t('سعرة اليوم', 'kcal today');
  String dayCount(int n) => _t(
    n == 1
        ? 'اليوم الأول'
        : n == 2
        ? 'يومان'
        : n <= 10
        ? '$n أيام'
        : '$n يوماً',
    n == 1 ? 'Day one' : '$n days',
  );
  String get inARow => _t('على التوالي', 'in a row');
  String get goodStart => _t('بداية جيدة', 'A good start');
  String get thisWeekSmall => _t('هذا الأسبوع', 'this week');
  String waterLogged(int ml) => _t('سُجّل $ml مل ماء', '$ml ml of water');
  String logged(String what) => _t('سُجّل: $what', '$what logged');
  String habitLogged(String name) => _t('تم: $name', '$name, done');
  String askedAgainAt(String time) =>
      _t('أسألك الساعة $time', 'Asked again at $time');
  String get skippedToday => _t('لن أسألك اليوم', 'Skipped for today');
  String get allDone => _t('اكتمل يومك.', 'All done.');
  String get thatsAll => _t('هذا كل شيء الآن.', 'That’s all for now.');
  String nextAt(String time) => _t('التالي الساعة $time', 'Next, at $time');
  String get seeYouTomorrow => _t('نلتقي غداً', 'See you tomorrow');
  String get thenFree => _t('ثم ينتهي كل شيء الآن', 'Then you’re free');
  String get glass => _t('كأس', 'Glass');
  String get smallBottle => _t('صغيرة', 'Small');
  String get bigBottle => _t('كبيرة', 'Big');
  String get other => _t('أخرى', 'Other');
  String get anyAmount => _t('أي كمية', 'Any amount');
  String get howMuchWater => _t('كم شربت؟', 'How much?');
  String logMl(String ml) => _t('سجّل $ml مل', 'Log $ml ml');
  String get yourDailyGoal => _t('هدفك اليومي', 'Your daily goal');
  String get saveGoal => _t('احفظ الهدف', 'Save goal');
  String get todaysWater => _t('ماء اليوم', 'Today’s water');
  String get typeNumber => _t('اكتب الرقم', 'Type the number');

  // ── Food diary ──
  String get whatDidYouEat => _t('ماذا أكلت؟', 'What did you eat?');
  String forMeal(String meal) => meal == 'snack'
      ? _t('كوجبة خفيفة', 'For a snack')
      : _t('على ${mealName(meal)}', 'For ${mealName(meal).toLowerCase()}');
  String get whichMeal => _t('أي وجبة؟', 'Which meal?');
  String addedCount(int n) => _t(
    n == 1
        ? 'أُضيف صنف'
        : n == 2
        ? 'أُضيف صنفان'
        : 'أُضيف $n أصناف',
    '$n added',
  );
  String get eatAgain => _t('مرة ثانية؟', 'Again?');
  String get sameAsYesterday => _t('مثل أمس', 'Same as yesterday');
  String get addMore => _t('أضف المزيد', 'Add more');
  String addToMeal(String meal) => meal == 'snack'
      ? _t('أضف وجبة خفيفة', 'Add a snack')
      : _t('أضف ${mealName(meal)}', 'Add ${mealName(meal).toLowerCase()}');
  String gramsOfProtein(String grams, [String? goal]) => goal == null
      ? _t('$grams جم بروتين', '$grams g protein')
      : _t('$grams من $goal جم بروتين', '$grams of $goal g protein');
  String portionWord(double n) => _t('حصة', n > 1 ? 'portions' : 'portion');
  String portionCount(double n) {
    final text = n % 1 == 0 ? '${n.toInt()}' : '$n';
    return _t(
      n == 0.5
          ? 'نصف حصة'
          : n == 1
          ? 'حصة واحدة'
          : n == 2
          ? 'حصتان'
          : n % 1 == 0 && n < 11
          ? '$text حصص'
          : '$text حصة',
      '$text ${portionWord(n)}',
    );
  }

  String logKcal(String kcal) => _t('سجّل $kcal سعرة', 'Log $kcal kcal');
  String get changeNumbers => _t('غيّر الأرقام', 'Change the numbers');
  String get doorScan => _t('امسح', 'Scan');
  String get doorSay => _t('قل أو صوّر', 'Say or snap');
  String get doorType => _t('اكتب', 'Type');
  String notHereYet(String q) =>
      _t('«$q» غير موجود هنا بعد', '“$q” isn’t here yet');
  String get pullForMore =>
      _t('اسحب للمزيد، واترك للتسجيل', 'Pull for more, let go to log');
  String get howMuchEaten => _t('كم أكلت؟', 'How much you had');
  String get pointAtCode =>
      _t('وجّه الكاميرا إلى الباركود', 'Point it at a barcode');
  String get looking => _t('أبحث عنه', 'Looking it up');
  String get codeTrouble => _t('لم يعمل الرمز؟', 'No luck with the code?');
  String get numberUnderCode =>
      _t('اكتب الرقم الذي تحته', 'Type the number under it');
  String get codeLength => _t('فيه من 8 إلى 14 رقماً', 'It has 8 to 14 digits');
  String get findIt => _t('ابحث عنه', 'Find it');
  String get cameraOff => _t('الكاميرا مغلقة', 'The camera is off');
  String get findByName => _t('ابحث بالاسم', 'Find it by name');
  String get doneWord => _t('تم', 'Done');
  String get recipes => _t('الوصفات', 'Recipes');
  String get recipesDesc =>
      _t('اطبخ منها وسجّلها بلمسة', 'Cook from them, log in one tap');
  String get makeThis => _t('اطبخها', 'Make this');
  String get cook => _t('اطبخ', 'Cook');
  String get logIt => _t('سجّلها', 'Log it');
  String get keepRecipe => _t('احفظ الوصفة', 'Save the recipe');
  String recipeKept(String name) => _t('حُفظت: $name', '$name saved');
  String get findRecipe => _t('ابحث عن وصفة', 'Find a recipe');
  String get aDish => _t('اسم الطبق', 'A dish');
  String get savedOnes => _t('المحفوظة', 'Saved');
  String get yours => _t('وصفاتك', 'Yours');
  String get quickOnes => _t('30 دقيقة أو أقل', '30 min or less');
  String get highProtein => _t('بروتين عالٍ', 'High protein');
  String get noRecipe => _t(
    'لا توجد وصفة كهذه بعد. يمكنك كتابتها.',
    'No recipe like that yet. You could write it.',
  );
  String get writeRecipe => _t('اكتب وصفة', 'Write a recipe');
  String minutesWord(int n) => _t(n > 2 && n < 11 ? 'دقائق' : 'دقيقة', 'min');
  String minutes(int n) => '${formatNumber(n)} ${minutesWord(n)}';
  String get inOnePortion => _t('في الحصة الواحدة', 'In one portion');
  String get cookFor => _t('عدد الحصص', 'Cook for');
  String get fewer => _t('أقل', 'Less');
  String get moreOf => _t('أكثر', 'More');
  String get stepBack => _t('الخطوة السابقة', 'Step back');
  String get next => _t('التالي', 'Next');
  String stepOf(int n, int all) => _t('الخطوة $n من $all', 'Step $n of $all');
  String startTimer(int minutes) => _t(
    'ابدأ مؤقتاً: $minutes ${minutesWord(minutes)}',
    'Start a $minutes minute timer',
  );
  String get ready => _t('جاهز', 'Ready');
  String get enjoyIt => _t('بالعافية', 'Enjoy it');
  String get logWhatIAte => _t('سجّل ما أكلت', 'Log what I ate');
  String get changeRecipe => _t('عدّلها', 'Change it');
  String get whatDidYouCook => _t('ماذا طبخت؟', 'What did you cook?');
  String get addYourPhotos => _t('أضف صورك', 'Add your photos');
  String get addMorePhotos => _t('أضف صوراً أخرى', 'Add more photos');
  String photoNumber(int n) => _t('الصورة $n', 'Photo $n');
  String get theCover => _t('الغلاف', 'The cover');
  String get makeCover => _t('اجعلها الغلاف', 'Make it the cover');
  String get photo => _t('الصورة', 'the photo');
  String get itsName => _t('اسمها', 'Its name');
  String get recipeNameHint => _t('جريش أمي', 'My mother’s jareesh');
  String get whatWentIn => _t('ماذا وضعت فيها؟', 'What went in?');
  String kcalAPortion(String protein) => _t(
    'سعرة في الحصة\n$protein جم بروتين',
    'kcal a portion\n$protein g protein',
  );
  String get portionsLabel => _t('الحصص', 'Portions');
  String get addIngredient => _t('أضف مكوّناً', 'Add an ingredient');
  String addWithValues(String name) =>
      _t('أضف «$name» بقيمه', 'Add “$name” with its values');
  String get valuesForAll => _t(
    'القيم لكل الكمية التي وضعتها في القدر.',
    'The values for all of it that went in the pot.',
  );
  String get howIsItMade => _t('كيف تُطبخ؟', 'How do you make it?');
  String get theNextStep => _t('الخطوة التالية', 'The next step');
  String get stepHint =>
      _t('شوّح البصل في الزيت', 'Soften the onions in the oil');
  String get addThisStep => _t('أضف الخطوة', 'Add this step');
  String get theStep => _t('الخطوة', 'the step');
  String get howLong => _t('كم تستغرق؟', 'How long does it take?');
  String get ifYouKnow => _t('إن كنت تعرف', 'If you know');
  String ingredientAmount(double amount, String unit) {
    if (unit == 'g') {
      final grams = amount > 50 ? (amount / 5).round() * 5 : amount.round();
      return '${formatNumber(grams)} $gram';
    }
    final halves = max(0.5, (amount * 2).round() / 2);
    final text = formatNumber(halves, decimals: 1);
    if (unit.isEmpty) return text;
    final big = unit == 'tbsp';
    final ar = halves == 1
        ? (big ? 'ملعقة كبيرة' : 'ملعقة صغيرة')
        : halves == 2
        ? (big ? 'ملعقتان كبيرتان' : 'ملعقتان صغيرتان')
        : halves > 2 && halves < 11 && halves % 1 == 0
        ? '$text ${big ? 'ملاعق كبيرة' : 'ملاعق صغيرة'}'
        : '$text ${big ? 'ملعقة كبيرة' : 'ملعقة صغيرة'}';
    return _t(ar, '$text $unit');
  }

  String get foodDiary => _t('يوميات الأكل', 'Food diary');
  String mealName(String meal) => switch (meal) {
    'breakfast' => _t('الفطور', 'Breakfast'),
    'lunch' => _t('الغداء', 'Lunch'),
    'dinner' => _t('العشاء', 'Dinner'),
    'iftar' => _t('الإفطار', 'Iftar'),
    'suhoor' => _t('السحور', 'Suhoor'),
    _ => _t('خفايف', 'Snacks'),
  };
  String get earlierTotal => _t('مجموع مسجّل سابقاً', 'Total logged earlier');
  String ofTarget(String target) => _t('من $target', 'of $target');
  String get copyYesterday => _t('انسخ أكل الأمس', "Copy yesterday's food");
  String get searchFood => _t('ابحث عن طعام', 'Search food');
  String get scanBarcode => _t('امسح الباركود', 'Scan barcode');
  String get typeItIn => _t('أدخل القيم بنفسك', 'Enter values yourself');
  String get dishes => _t('أطباق شائعة', 'Common dishes');
  String get dishesNote => _t(
    'قيم تقريبية لحصة واحدة. عدّلها إن لزم.',
    'Rough values for one portion. Adjust them if needed.',
  );
  String searchOnline(String q) =>
      _t('ابحث عن «$q» في المنتجات', 'Search products for “$q”');
  String get products => _t('المنتجات', 'Products');
  String get offCredit => _t(
    'المصدر: Open Food Facts، بيانات مفتوحة يضيفها الناس (ODbL)',
    'Source: Open Food Facts, open data added by people (ODbL)',
  );
  String get noProducts => _t('لم نجد منتجات', 'No products found');
  String get productNotFound => _t(
    'هذا المنتج غير موجود. أدخل القيم من الغلاف.',
    'This product isn’t listed. Enter the values from the pack.',
  );
  String get offline => _t(
    'تعذّر الاتصال. تحقّق من الإنترنت ثم أعد المحاولة.',
    "Couldn't connect. Check your internet and try again.",
  );
  String get cameraDenied => _t(
    'اسمح باستخدام الكاميرا من إعدادات الجهاز لمسح الباركود',
    'Allow the camera in your phone settings to scan barcodes',
  );
  String get foodName => _t('اسم الطعام', 'Food name');
  String get requiredField => _t('مطلوب', 'Required');
  String get weightInGrams => _t('الوزن بالغرام', 'Weight in grams');
  String get portions => _t('عدد الحصص', 'Portions');
  String get meal => _t('الوجبة', 'Meal');

  // ── Workouts ──
  String get workouts => _t('التمارين', 'Workouts');
  String get addExercise => _t('أضف تمريناً', 'Add an exercise');
  String get addSet => _t('أضف جولة', 'Add a set');
  String useName(String name) => _t('أضف «$name»', 'Add “$name”');
  String get reps => _t('التكرارات', 'Reps');
  String get seconds => _t('الثواني', 'Seconds');

  /// What is counted in a set.
  String countOf(Load load) => switch (load) {
    Load.time => seconds,
    Load.minutes => _t('الدقائق', 'Minutes'),
    _ => reps,
  };
  String get sets => _t('الجولات', 'Sets');
  String get rest => _t('الراحة', 'Rest');
  String setCount(int n) => _t(
    n == 1
        ? 'جولة واحدة'
        : n == 2
        ? 'جولتان'
        : n <= 10
        ? '$n جولات'
        : '$n جولة',
    n == 1 ? '1 set' : '$n sets',
  );
  String repCount(int n) => _t(
    n == 1
        ? 'تكرار واحد'
        : n == 2
        ? 'تكراران'
        : n <= 10
        ? '$n تكرارات'
        : '$n تكراراً',
    n == 1 ? '1 rep' : '$n reps',
  );
  String repsWord(int n) =>
      _t(n > 2 && n <= 10 ? 'تكرارات' : 'تكرار', n == 1 ? 'rep' : 'reps');
  String secondCount(int n) =>
      _t(n > 2 && n <= 10 ? '$n ثوانٍ' : '$n ثانية', '$n sec');
  String exerciseCount(int n) => _t(
    n == 1
        ? 'تمرين واحد'
        : n == 2
        ? 'تمرينان'
        : n <= 10
        ? '$n تمارين'
        : '$n تمريناً',
    n == 1 ? '1 exercise' : '$n exercises',
  );

  /// A line of small facts.
  String listed(Iterable<String> parts) => parts.join(_t('، ', ', '));
  String about(String what) => _t('نحو $what', 'about $what');

  /// The word for [day] out of the [ar] or [en] ones, or [own] for a day with
  /// a name of its own.
  String _ofDay(DayKind day, String ar, String en, String own) {
    final i = DayKind.values.indexOf(day);
    return i < 0 ? own : _t(ar, en).split(',')[i];
  }

  /// The day that is called [name] in either language, or one of its own.
  static DayKind dayNamed(String name) {
    final asked = name.trim();
    for (final l in [
      AppLocalizations(const Locale('en')),
      AppLocalizations(const Locale('ar')),
    ]) {
      for (final day in DayKind.values.skip(1)) {
        if ([
          l.dayName(day),
          l.dayShort(day),
        ].any((n) => n.toLowerCase() == asked.toLowerCase())) {
          return day;
        }
      }
    }
    return DayKind(
      String.fromCharCodes(asked.runes.take(DayKind.longest)).trim(),
    );
  }

  String dayName(DayKind day) => _ofDay(
    day,
    'راحة,دفع,سحب,أرجل,علوي,سفلي,كل الجسم,صدر وظهر,أكتاف وذراع',
    'Rest,Push,Pull,Legs,Upper,Lower,Full body,Chest and back,Arms',
    day.name,
  );
  String dayShort(DayKind day) => _ofDay(
    day,
    'راحة,دفع,سحب,أرجل,علوي,سفلي,كامل,صدر,ذراع',
    'Rest,Push,Pull,Legs,Upper,Lower,Full,Chest,Arms',
    day.name,
  );

  /// What a workout is called: one without a day of the program has no name.
  String workoutName(DayKind? day) => day == null || day == DayKind.rest
      ? _t('تمرين', 'Workout')
      : dayName(day);
  String get restToday => _t('اليوم راحة', 'Rest today');
  String dayToday(DayKind? day) =>
      _t('اليوم ${workoutName(day)}', '${workoutName(day)} today');
  String dayOn(DayKind? day, DateTime date) => _t(
    '${weekdays[date.weekday % 7]}: ${workoutName(day)}',
    '${workoutName(day)} on ${weekdays[date.weekday % 7]}',
  );
  String restOn(DateTime date) => _t(
    '${weekdays[date.weekday % 7]}: راحة',
    'Rest on ${weekdays[date.weekday % 7]}',
  );
  String get restNote => _t(
    'لا أوزان اليوم، النوم يكمل العمل.',
    'Nothing to lift. Sleep does this part.',
  );
  String get trainAnyway => _t('أريد أن أتمرّن', 'Train anyway');
  String get carryOn => _t('أكمل التمرين', 'Carry on');
  String get seeDone => _t('شاهد ما فعلت', 'See what you did');
  String get seeExercises => _t('شاهد التمارين', 'See the exercises');
  String get changeDay => _t('عدّل هذا اليوم', 'Change this day');
  String get allExercises => _t('كل التمارين', 'All exercises');
  String get newProgram => _t('برنامج جديد', 'New program');
  String get pastWorkouts => _t('التمارين السابقة', 'Past workouts');
  String get makeYourWeek => _t('كوّن أسبوعك', 'Make your week');
  String get makeYourWeekNote => _t(
    'ثلاثة أسئلة، ثم أسبوع كامل يمكنك تغييره متى شئت.',
    'Three questions, then a whole week you can change any time.',
  );
  String get startEmpty => _t('ابدأ بلا برنامج', 'Start without a program');

  String startDay(DayKind day) => _t(
    'ابدأ ${dayName(day)}',
    'Start ${DayKind.values.contains(day) ? dayName(day).toLowerCase() : day.name}',
  );

  // One day of the program
  String moveRow(String name) => _t('انقل $name', 'Move $name');
  String get moved => _t('تغيّر الترتيب', 'Moved');
  String get superset => _t('سوبر سِت', 'Superset');
  String straightOnTo(String name) => _t(
    'مباشرة إلى $name دون راحة',
    'Straight on to ${name.toLowerCase()}, no rest',
  );
  String get seeIt => _t('شاهده', 'See it');
  String get swap => _t('بدّل', 'Swap');
  String get swapped => _t('تم التبديل', 'Swapped');
  String get remove => _t('احذف', 'Remove');
  String get sameMuscles => _t('لنفس العضلات', 'Same muscles');
  String get addedIt => _t('أُضيف', 'Added');
  String get alreadyInDay => _t('موجود في هذا اليوم', 'Already in this day');
  String get emptyDay => _t('لا تمارين هنا بعد', 'No exercises here yet');

  // A new program
  String questionOf(int n, int all) =>
      _t('السؤال $n من $all', 'Question $n of $all');
  String get howSplit => _t('كيف تقسّم تمرينك؟', 'How do you split it?');
  String get howManyDays => _t('كم يوماً في الأسبوع؟', 'How many days a week?');
  String get whatKit => _t('ما المتوفر لديك؟', 'What do you have?');
  String get yourWeek => _t('أسبوعك', 'Your week');
  String get tapDayToChange =>
      _t('اضغط اليوم لتغيّره', 'Tap a day to change it');
  String get dayIsFor =>
      _t('اختر لأي شيء هذا اليوم', 'Choose what this day is for');
  String get useProgram => _t('اعتمد البرنامج', 'Use this program');
  String get programSaved => _t('هذا أسبوعك الجديد', 'This is your new week');
  String splitName(TrainingSplit split) => switch (split) {
    TrainingSplit.ppl => _t('دفع، سحب، أرجل', 'Push, pull, legs'),
    TrainingSplit.upperLower => _t('علوي، سفلي', 'Upper, lower'),
    TrainingSplit.full => _t('كل الجسم', 'Full body'),
    TrainingSplit.arnold => _t('أرنولد', 'Arnold'),
    TrainingSplit.own => _t('كوّن برنامجك', 'Build your own'),
  };
  String splitNote(TrainingSplit split) => switch (split) {
    TrainingSplit.ppl => _t('لكل يوم عضلاته', 'Each day has its own muscles'),
    TrainingSplit.upperLower => _t('مناسب لأربعة أيام', 'Good with four days'),
    TrainingSplit.full => _t(
      'مناسب للبداية أو لضيق الوقت',
      'Good when you are new or busy',
    ),
    TrainingSplit.arnold => _t(
      'صدر مع ظهر، ثم ذراع، ثم أرجل',
      'Chest with back, then arms, then legs',
    ),
    TrainingSplit.own => _t(
      'تختار لكل يوم ما تريد',
      'You choose what each day is for',
    ),
  };
  String kitName(Kit kit) => switch (kit) {
    Kit.gym => _t('نادٍ كامل', 'A full gym'),
    Kit.dumbbells => _t('دمبل فقط', 'Just dumbbells'),
    Kit.home => _t('لا شيء، في البيت', 'Nothing, at home'),
  };
  String kitNote(Kit kit) => switch (kit) {
    Kit.gym => _t('بار وأجهزة وكيابل', 'Bars, machines and cables'),
    Kit.dumbbells => _t('ومقعد إن وجد', 'And a bench if you can'),
    Kit.home => _t('الأرض وبار للعقلة', 'The floor and a pull-up bar'),
  };

  // Several programs, and those from somewhere else
  String get yourPrograms => _t('برامجك', 'Your programs');

  /// What [program] is called: its own name, or that of its split.
  String nameOfProgram(Program program) => program.name.isNotEmpty
      ? program.name
      : program.split == TrainingSplit.own
      ? _t('برنامجي', 'My program')
      : splitName(program.split);
  String get inUse => _t('المستخدم الآن', 'In use');
  String nowOn(String program) =>
      _t('برنامجك الآن: $program', 'Now on $program');
  String get programName => _t('اسم البرنامج', 'Program name');
  String get rename => _t('غيّر الاسم', 'Rename');
  String get programRemoved => _t('حُذف البرنامج', 'Program removed');
  String get morePrograms => _t('برامج أكثر', 'More programs');
  String get morePrograms2Free => _t(
    'برنامجان مجاناً. احذف واحداً إن أردت غيره.',
    'Two are free. Or remove one to add another.',
  );
  String get sendToFriend => _t('أرسله إلى صديق', 'Send to a friend');
  String get sendProgramNote => _t(
    'من لديه الرمز يأخذ نسخة: اسم البرنامج وأيامه وتمارينه. لا اسمك ولا أوزانك. يعمل الرمز 90 يوماً.',
    'Anyone with the code gets a copy: the program’s name, its days and its exercises. Not your name, and not your weights. It works for 90 days.',
  );
  String get makeCode => _t('أنشئ رمزاً', 'Make a code');
  String programMessage(String code) => _t(
    'برنامج تمارين لك. الرمز: $code\nافتح دبس، ثم التمارين، ثم «استورد برنامجاً».',
    'A workout program for you. The code: $code\nOpen Dibs, then Workout, then Import a program.',
  );
  String get programReported => _t(
    'أُبلغ عن هذا البرنامج، فلا يمكن إرساله',
    'This program was reported, so it can’t be sent',
  );
  String get programCodeNote => _t(
    'يعمل 90 يوماً، ولأكثر من صديق.',
    'It works for 90 days, and for more than one friend.',
  );
  String get importWord => _t('استيراد', 'Import');
  String get importProgram => _t('استورد برنامجاً', 'Import a program');
  String get importProgramNote => _t(
    'من صديق أو تطبيق آخر أو صورة',
    'From a friend, another app or a picture',
  );
  String get friendsCode => _t('رمز من صديق', 'A friend’s code');
  String get friendsCodeNote => _t(
    'اكتب الرمز، أو الصق الرسالة كلها.',
    'Type the code, or paste the whole message.',
  );
  String get getProgram => _t('أحضر البرنامج', 'Get the program');
  String get programCodeGone => _t(
    'لا برنامج بهذا الرمز. ربما انتهت مدته، فاطلب رمزاً جديداً.',
    'No program has this code. It may have expired, so ask for a new one.',
  );
  String get fromHevy => _t('من Hevy أو Lyfta', 'From Hevy or Lyfta');
  String get fromHevyShort =>
      _t('من ملف تمارينك السابقة', 'From the file of your workouts');
  String get fromHevyNote => _t(
    'يصدّر هذان التطبيقان ما تمرّنته فقط، فيكوّن دبس برنامجك من آخر أربعة أسابيع.\n\nفي Hevy: افتح Profile ثم Settings ثم Export & Import Data.\nفي Lyfta: افتح Settings ثم صدّر تمارينك.',
    'These apps only export the workouts you did, so Dibs makes your program out of the last four weeks.\n\nIn Hevy: Profile, Settings, Export & Import Data.\nIn Lyfta: Settings, then export your workouts.',
  );
  String get chooseFile => _t('اختر الملف', 'Choose the file');
  String get noWorkoutsInFile => _t(
    'لا تمارين في هذا الملف. اختر ملف CSV الذي صدّره Hevy أو Lyfta.',
    'There are no workouts in this file. Choose the CSV file from Hevy or Lyfta.',
  );
  String get fromPicture => _t('من صورة', 'From a picture');
  String get fromPictureNote => _t(
    'لقطة شاشة أو ورقة مدرّبك، حتى أربع صور',
    'A screenshot or your trainer’s page, up to four',
  );
  String get noProgramInPicture =>
      _t('لم نجد برنامجاً في الصورة', 'No program was found in the picture');
  String get aiConsentProgramBody => _t(
    'لقراءة البرنامج نرسل الصور إلى خادمنا ثم إلى DeepInfra في أمريكا، حيث يعمل الذكاء الاصطناعي. لا نرسل اسمك ولا بقية بياناتك، ولا نحفظ الصور. وتقول DeepInfra إنها لا تحفظها ولا تدرّب عليها.',
    'To read the program, the pictures go to our server and then to DeepInfra in the US, where the AI runs. Your name and other data are not sent, and we don’t keep the pictures. DeepInfra says it doesn’t either, and doesn’t train on them.',
  );
  String get tapToSwap =>
      _t('اضغط أي تمرين لتبدّله.', 'Tap an exercise to swap it.');
  String keptNames(int n) => _t(
    'ما لا يعرفه دبس ($n) بقي باسمه.',
    'What Dibs doesn’t know ($n) keeps its name.',
  );
  String get notInDibs => _t('غير معروف لدبس', 'new to Dibs');

  // The exercises
  String get exercises => _t('التمارين', 'Exercises');
  String get findExercise => _t('ابحث عن تمرين', 'Find an exercise');
  String get touchMuscle => _t('المس العضلة', 'Touch a muscle');
  String found(int n) => _t('النتائج: $n', '$n found');
  String get alsoWorks => _t('وتساعدها أيضاً', 'Also works it');
  String get nothingFound => _t('لا شيء هنا بعد', 'Nothing here yet');
  String get nothingFoundNote => _t(
    'جرّب اسم عضلة مثل الصدر، أو كل الأدوات.',
    'Try a muscle, such as chest, or all equipment.',
  );
  List<String> get equipment => _t(
    'الكل,بار,دمبل,أجهزة,بدون أدوات,كيتل بل,شريط مطاطي,أدوات أخرى',
    'All,Barbell,Dumbbells,Machines,No equipment,Kettlebell,Bands,Other',
  ).split(',');
  String muscle(Muscle m) => _t(
    'الصدر,الكتف الأمامي,الكتف الجانبي,الكتف الخلفي,البايسبس,الترايسبس,الساعد,البطن,الخواصر,الترابيس,المجنص,أسفل الظهر,الأرداف,أمامية الفخذ,خلفية الفخذ,السمانة',
    'Chest,Front shoulder,Side shoulder,Rear shoulder,Biceps,Triceps,Forearms,Abs,Obliques,Traps,Lats,Lower back,Glutes,Quads,Hamstrings,Calves',
  ).split(',')[m.index];

  /// "Quads and glutes"
  String muscles(Iterable<Muscle> all, {bool inside = false}) {
    final names = [
      for (final (i, m) in all.indexed)
        i == 0 && !inside ? muscle(m) : muscle(m).toLowerCase(),
    ];
    if (names.length > 1) {
      final last = names.removeLast();
      return isArabic
          ? '${names.join('، ')} و$last'
          : '${names.join(', ')} and $last';
    }
    return names.join();
  }

  String get slow => _t('بطيء', 'Slow');
  String get play => _t('شغّل', 'Play');
  String get hold => _t('أوقف', 'Pause');
  String get moveThrough => _t('حرّك التمرين', 'Move through the lift');
  String get yourBest => _t('أفضل رقم لك', 'Your best');
  String get oneRepAbout => _t('أقصى وزن لمرة، نحو', 'Most for one rep, about');
  String get heaviestSets =>
      _t('أثقل جولة في آخر المرات', 'Heaviest set, last times');
  String get mostReps =>
      _t('أكثر تكرارات في آخر المرات', 'Most reps, last times');
  String get longestHolds =>
      _t('أطول ثبات في آخر المرات', 'Longest hold, last times');
  String get longestTimes =>
      _t('أطول مدة في آخر المرات', 'Longest time, last times');
  String get works => _t('العضلات', 'Works');
  String helpedBy(String muscles) =>
      _t('بمساعدة $muscles', 'Helped by $muscles');
  String get doItNow => _t('ابدأه الآن', 'Do it now');
  String get addToWorkout => _t('أضفه إلى تمرينك', 'Add to this workout');

  // One set at a time
  String get done => _t('تم', 'Done');
  String setNo(int n) => _t('الجولة $n', 'Set $n');
  String thenSet(int n) => _t('ثم الجولة $n', 'Then set $n');
  String get sameAsLast => _t('مثل آخر مرة', 'Same as last time');
  String lastTime(String set) => _t('آخر مرة $set', 'Last time $set');
  String get aNewBest => _t('أعلى من رقمك', 'A new best');
  String get firstTime => _t('أول مرة لك', 'Your first time');
  String get aSide => _t('للجهة', 'a side');
  String get inEachHand => _t('في كل يد', 'in each hand');
  String get addWeight => _t('أضف وزناً', 'Add weight');
  String get timeIt => _t('شغّل الوقت', 'Time it');
  String get stop => _t('قف', 'Stop');
  String get breathe =>
      _t('تنفّس واشرب قليلاً من الماء', 'Breathe, have some water');
  String get less15 => _t('انقص 15 ثانية', '15 seconds less');
  String get more15 => _t('أضف 15 ثانية', '15 seconds more');
  String get goNow => _t('ابدأ الآن', 'Go now');
  String get newRecord => _t('رقم جديد', 'New record');
  String wasBefore(String set) => _t('كان $set', 'was $set');

  String get restAfterSet => _t('الراحة بعد الجولة', 'Rest after a set');
  String get finish => _t('أنهِ', 'Finish');
  String get pauseWorkout => _t('إيقاف مؤقت', 'Pause');
  String get paused => _t('توقّف مؤقت', 'Paused');
  String pausedNote(String time) => _t(
    '$time حتى الآن، والوقت متوقف.',
    '$time so far. The clock is waiting.',
  );
  String get whatNext => _t('ماذا الآن؟', 'What next?');
  String get whatNextNote => _t(
    'أضف تمريناً آخر، أو اكتفِ بهذا القدر.',
    'Add another exercise, or call it a day.',
  );
  String get pickFirst => _t('بماذا تبدأ؟', 'What do you start with?');
  String get pickFirstNote => _t(
    'اختر أول تمرين، والباقي يأتي بعده.',
    'Choose the first exercise. The rest follows.',
  );
  String get whatToLoad => _t('ما تضعه على البار', 'What to load');
  String get eachSide => _t('كل جهة', 'Each side');
  String get justTheBar => _t('البار وحده', 'Just the bar');
  String get onTheBar => _t('الوزن كاملاً', 'On the bar');
  String get theBar => _t('وزن البار نفسه', 'The bar itself');

  // After
  String workoutDone(DayKind? day) =>
      _t('${workoutName(day)}، تم.', '${workoutName(day)}, done.');
  String get movedInAll => _t('رفعتها كلها.', 'moved in all.');
  String camels(int n) => _t(
    n == 1
        ? 'كأنك رفعت جملاً'
        : n == 2
        ? 'كأنك رفعت جملين'
        : n <= 10
        ? 'كأنك رفعت $n جِمال'
        : 'كأنك رفعت $n جملاً',
    n == 1 ? 'That is one camel' : 'That is $n camels',
  );
  String get good => _t('حسناً', 'Good');
  String get share => _t('شارك', 'Share');
  String get shareFailed => _t('تعذّرت المشاركة', 'Could not share');
  String get setsWord => _t('جولة', 'sets');
  String get yourCard => _t('بطاقة تمرينك', 'Your workout card');
  String get onTheCard => _t('ما يظهر فيها', 'What it shows');
  String cardArt(CardArt art) => switch (art) {
    CardArt.muscles => _t('العضلات', 'Muscles'),
    CardArt.lift => _t('أثقل تمرين', 'Top lift'),
    CardArt.total => _t('الرقم', 'Big number'),
    CardArt.list => _t('التمارين', 'Exercises'),
    CardArt.pet => throw ArgumentError('He has a name of his own'),
    CardArt.photo => _t('صورتك', 'Your photo'),
  };
  String cardShape(CardShape shape) => switch (shape) {
    CardShape.story => _t('قصة', 'Story'),
    CardShape.post => _t('منشور', 'Post'),
    CardShape.square => _t('مربع', 'Square'),
  };
  String cardPart(CardPart part) => switch (part) {
    CardPart.weight => _t('الوزن', 'The weight'),
    CardPart.time => _t('الوقت', 'The time it took'),
    CardPart.sets => _t('الجولات', 'Sets'),
    CardPart.records => _t('الأرقام الجديدة', 'New records'),
    CardPart.date => _t('التاريخ', 'The date'),
  };
  String recordsWord(int n) => _t(
    n > 2 && n < 11 ? 'أرقام جديدة' : 'رقم جديد',
    n == 1 ? 'record' : 'records',
  );
  String moreOfThem(int n) => _t('و$n غيرها', 'and $n more');
  String get setRemoved => _t('حُذفت الجولة', 'Set removed');
  String get records => _t('أرقامك', 'Your records');
  String oneRepEstimate(String weight) =>
      _t('نحو $weight $kg لتكرار واحد', 'about $weight $kg for one rep');
  String get noWorkouts => _t(
    'سجّل الجولات والأوزان، وسيظهر هنا ما رفعته.',
    'Log sets and weights, and they show here.',
  );
  String get deleteWorkout => _t('حذف التمرين', 'Delete workout');
  String get workoutDeleted => _t('حُذف التمرين', 'Workout deleted');

  // ── Fasting ──
  String get reminders => _t('التذكيرات', 'Reminders');
  String get fasting => _t('الصيام', 'Fasting');
  String get ramadan => _t('رمضان', 'Ramadan');
  String get ramadanNear => _t('اقترب رمضان', 'Ramadan is near');
  String get ramadanNearBody => _t(
    'شغّل رمضان ليتبع التطبيق الإفطار والسحور.',
    'Turn it on and the app follows iftar and suhoor.',
  );
  String get setUp => _t('إعداد', 'Set up');
  String get notNow => _t('ليس الآن', 'Not now');
  String get untilIftar => _t('حتى الإفطار', 'to iftar');
  String get untilSuhoorEnds => _t('حتى الإمساك', 'until fasting starts');
  String get iftar => _t('الإفطار', 'Iftar');
  String get suhoor => _t('السحور', 'Suhoor');
  String get maghrib => _t('المغرب', 'Maghrib');
  String get fajr => _t('الفجر', 'Fajr');
  String dayOfRamadan(int day) => _t('$day رمضان', '$day Ramadan');
  String get fastingToday => _t('صائم اليوم', 'Fasting today');
  String get notFastingToday => _t('مفطر اليوم', 'Not fasting today');
  String toIftarAt(String time) =>
      _t('حتى الإفطار، الساعة $time', 'to iftar, at $time');
  String toSunsetAt(String time) =>
      _t('حتى المغرب، الساعة $time', 'to sunset, at $time');
  String toFastAt(String time) =>
      _t('حتى الإمساك، الساعة $time', 'until fasting starts, at $time');
  String toFajrAt(String time) =>
      _t('حتى الفجر، الساعة $time', 'to Fajr, at $time');
  String iftarNow(String time) =>
      _t('الساعة $time. تقبّل الله.', 'It’s $time. May it be accepted.');
  String get lookThroughDay => _t('تصفّح اليوم', 'Look through the day');
  String get now => _t('الآن', 'Now');
  String get backToNow => _t('العودة إلى الآن', 'Back to now');
  String get eightCups => _t('ثماني كاسات حتى السحور', 'Eight cups by suhoor');
  String littleAtATime(String amount) =>
      _t('$amount، على مهل', '$amount, a little at a time');
  List<String> cupTimes({required bool ramadan}) => [
    _t('عند الإفطار', 'At iftar'),
    _t('بعد المغرب', 'After Maghrib'),
    ramadan
        ? _t('بعد التراويح', 'After Taraweeh')
        : _t('بعد العشاء', 'After dinner'),
    _t('عند السحور', 'At suhoor'),
  ];
  String cupsOpenAt(String time) =>
      _t('تبدأ الساعة $time.', 'They open at $time.');
  String beforeTime(String time) => _t('قبل $time', 'before $time');
  String get forRamadan => _t('لرمضان', 'For Ramadan');
  String get forFastingDay => _t('ليوم الصيام', 'For a fasting day');
  String habitAdded(String name) => _t('أُضيفت: $name', 'Added $name');
  String get imNotFasting => _t('لست صائماً اليوم', 'I’m not fasting today');
  String get imFasting => _t('أنا صائم اليوم', 'I am fasting today');
  String get noReasonNeeded => _t(
    'لا يلزم ذكر السبب. يُحسب يوماً للقضاء.',
    'No reason needed. It is counted as a day to make up.',
  );
  String get oneToMakeUp => _t(
    'لا بأس. يوم تقضيه لاحقاً، ولا أحد يسأل عن السبب.',
    'That is all right. It is one day to make up later, and nobody asks why.',
  );
  String get addedToMakeUp =>
      _t('أُضيف إلى أيام القضاء', 'Added to the days to make up');
  String daysToMakeUp(int n) => _t(
    n == 0
        ? 'لا أيام للقضاء'
        : n == 1
        ? 'يوم للقضاء'
        : n == 2
        ? 'يومان للقضاء'
        : n < 11
        ? 'أيام للقضاء'
        : 'يوماً للقضاء',
    n == 1 ? 'day to make up' : 'days to make up',
  );
  String get madeUpOne => _t('قضيت يوماً', 'I made one up');
  String get allMadeUp => _t('لا شيء للقضاء', 'All made up');
  String get oneMadeUp => _t('قُضي يوم', 'One day made up');
  String get addADay => _t('أضف يوماً', 'Add a day');
  String get yourCity => _t('مدينتك', 'Your city');
  String get timesNote => _t(
    'هذه الأوقات محسوبة على هاتفك. اتبع أذان منطقتك، وعدّلها بالدقيقة إن اختلفت.',
    'These times are worked out on your phone. Follow the call to prayer where '
        'you are, and move them by a minute if they differ.',
  );
  String startsAround(String date) =>
      _t('يبدأ تلقائياً، نحو $date', 'Starts by itself, around $date');
  String ramadanToday(int day) =>
      _t('بدأ تلقائياً. اليوم هو $day', 'It started. Today is day $day');
  String get firstDay => _t('أول يوم', 'First day');
  String get alsoFast => _t('أيام أخرى أصومها', 'Days I also fast');
  String get whiteDays => _t('الأيام البيض', 'The white days');
  String get whiteDaysNote =>
      _t('13 و14 و15 من كل شهر هجري', '13, 14 and 15 of each lunar month');
  String get beforeSuhoorEnds => _t('قبل انتهاء السحور', 'Before suhoor ends');
  String ringsAt(String time) => _t('يرن الساعة $time', 'Rings at $time');
  String get minutesBefore => _t('قبلها بدقائق', 'Minutes before');
  String get atIftar => _t('عند الإفطار', 'At iftar');
  String get oneQuietNote => _t('تنبيه واحد هادئ', 'One quiet note');

  // ── Progress ──
  String get lifts => _t('الأوزان', 'Lifts');
  String liftUp(String name, String by) =>
      _t('تقدّمت $by في $name', '$name is up $by');
  String liftAt(String name, String value) => '$name: $value';
  String liftFromTo(String from, String to, int workouts) => _t(
    'من $from إلى $to في ${_workoutCount(workouts)}',
    'From $from to $to in $workouts workouts',
  );
  String liftSame(int workouts) => _t(
    'نفسه في ${_workoutCount(workouts)}',
    'The same in $workouts workouts',
  );
  String _workoutCount(int n) => n == 2
      ? 'تمرينين'
      : n <= 10
      ? '$n تمارين'
      : '$n تمريناً';
  String valueOn(String value, String date) =>
      _t('$value في $date', '$value on $date');
  String get noLifts => _t('لا أوزان بعد', 'No lifts yet');
  String get noLiftsNote => _t(
    'أعد تمريناً في يومين مختلفين، وستراه ينمو هنا.',
    'Do the same exercise on two days and watch it grow here.',
  );
  String get allMyLifts => _t('كل تماريني', 'All my lifts');
  String get logWeight => _t('سجّل الوزن', 'Log weight');
  String weightThan(String by, bool less, String date) => _t(
    '${less ? 'أقل' : 'أكثر'} بـ $by مما كان في $date',
    '$by ${less ? 'less' : 'more'} than on $date',
  );
  String sameWeight(String date) =>
      _t('كما كان في $date', 'The same as on $date');
  String get noWeight => _t('لا وزن مسجّل', 'No weight yet');
  String get noWeightNote =>
      _t('سجّله مرة ليبدأ هذا التل.', 'Log it once and this hill begins.');
  String get firstWeight => _t(
    'هذه البداية. سجّله مرة أخرى لترى الطريق.',
    'This is the start. Log it again to see the way.',
  );
  String get weightOverTime => _t('الوزن مع الوقت', 'Weight over time');
  String get weightToday => _t('وزنك اليوم', 'Weight today');
  String weightOn(String date) => _t('وزنك في $date', 'Weight on $date');
  String saved(String what) => _t('سُجّل $what', '$what saved');
  String get weightLog => _t('سجل الوزن', 'Weight log');
  String get anotherDay => _t('يوم آخر', 'Another day');
  String get month1 => _t('شهر', '1 month');
  String get months3 => _t('3 أشهر', '3 months');
  String get months6 => _t('6 أشهر', '6 months');
  String get allTime => _t('الكل', 'All');
  String get goal => _t('الهدف', 'Goal');
  String get whereTo => _t('إلى أين؟', 'Where to?');
  String get noGoal => _t('بلا هدف', 'No goal');
  String goalIs(String value) => _t('الهدف $value', 'Goal is $value');
  String get goalRemoved => _t('أُزيل الهدف', 'Goal removed');
  String fullDays(int n) => _t(
    n == 0
        ? 'أسبوعك بدأ'
        : n == 1
        ? 'يوم كامل هذا الأسبوع'
        : n == 2
        ? 'يومان كاملان هذا الأسبوع'
        : '$n أيام كاملة هذا الأسبوع',
    n == 0
        ? 'Your week has begun'
        : '${const ['', 'One full day', 'Two full days', 'Three full days', 'Four full days', 'Five full days', 'Six full days', 'Seven full days'][n]} this week',
  );

  /// `today`, or `on Monday`.
  String onDay(DateTime date, {required bool today}) => today
      ? _t('اليوم', 'today')
      : _t(
          'يوم ${weekdays[date.weekday % 7]}',
          'on ${weekdays[date.weekday % 7]}',
        );
  String everyHabit(String day) =>
      _t('كل العادات $day', 'Every habit done $day');
  String someHabits(int done, int all, String day) =>
      _t('$done من $all عادات $day', '$done of $all habits $day');
  String nothingPlanned(String day) =>
      _t('لا عادات $day', 'Nothing planned $day');
  String nothingLogged(String day) =>
      _t('لا شيء مسجّل $day', 'Nothing logged $day');
  String stepsToGo(String n) => _t('بقي $n خطوة', '$n steps to\u00a0go');
  String get stepGoalReached => _t('وصلت إلى هدف الخطوات', 'Step goal reached');
  String valueDay(String value, String day) => '$value $day';
  String walkLeft(int minutes) =>
      _t('بقي نحو $minutes دقيقة', 'about $minutes min left');
  String get changeGoal => _t('غيّر الهدف', 'Change goal');
  String get enterSteps => _t('أدخل الخطوات', 'Enter steps');
  String get stepsADay => _t('خطوات في اليوم', 'Steps a day');
  String usualSteps(String n) =>
      _t('يومك المعتاد نحو $n.', 'Your usual day is about $n.');

  String weekBefore(String value) =>
      _t('الأسبوع الذي قبله $value', '$value the week before');
  String get previousWeek => _t('الأسبوع السابق', 'The week before');
  String get nextWeek => _t('الأسبوع التالي', 'The week after');
  String get thisWeek => _t('هذا الأسبوع', 'This week');
  String get lastWeek => _t('الأسبوع الماضي', 'Last week');
  String get dailyAverageNote => _t(
    'معدل الأيام المسجّلة، بدون اليوم',
    'Averages of the days you logged, without today',
  );
  String get whatWeNoticed => _t('ما لاحظناه', 'What stands out');
  String moreSleepOnActiveDays(String amount) => _t(
    'تنام $amount أكثر بعد الأيام التي تمشي فيها أكثر من المعتاد.',
    'You sleep $amount more after days when you walk more than usual.',
  );
  String lessSleepOnActiveDays(String amount) => _t(
    'تنام $amount أقل بعد الأيام التي تمشي فيها أكثر من المعتاد.',
    'You sleep $amount less after days when you walk more than usual.',
  );
  String get noPattern => _t(
    'لا يوجد فرق واضح في نومك بين أيام الحركة والراحة.',
    'Your sleep looks the same after active and quiet days.',
  );
  String patternNeedsData(int n) => _t(
    'سجّل نومك وخطواتك $n يوماً لنقارن بينهما.',
    'Log sleep and steps for $n days to compare them.',
  );
  String get whatYouKept => _t('بماذا التزمت؟', 'What did you keep to?');
  String get howStrong => _t('كيف كان تقدّمك؟', 'How was your progress?');
  String get howTired => _t('كم تعبت؟', 'How tired were you?');
  String get noProgress => _t('ثابت', 'Steady');
  String get slightProgress => _t('طفيف', 'A little');
  String get normalProgress => _t('جيد', 'Good');
  String get historicProgress => _t('تاريخي', 'Historic');
  String get low => _t('قليلاً', 'A little');
  String get medium => _t('نوعاً ما', 'Somewhat');
  String get high => _t('كثيراً', 'Very');

  // ── Body ──
  String get body => _t('الجسم', 'Body');
  String get measures => _t('المقاسات', 'Measures');
  String get photos => _t('الصور', 'Photos');
  String get arm => _t('الذراع', 'Arm');
  String get waist => _t('الخصر', 'Waist');
  String get thigh => _t('الفخذ', 'Thigh');
  String get chest => _t('الصدر', 'Chest');
  String get glutes => _t('الأرداف', 'Glutes');
  String get calves => _t('السمانة', 'Calves');
  String get inCm => _t(
    '${usUnits ? 'بالبوصة' : 'بالسنتيمتر'}، مع الفرق عن المرة السابقة',
    'In ${usUnits ? 'inches' : 'cm'}, with the change since last time',
  );
  String get measureAll => _t('قِس الستة', 'Measure all six');
  String nextPart(String name) => _t('التالي: $name', 'Next: $name');
  String get allSixSaved => _t('حُفظت المقاسات الستة', 'All six saved');
  String get front => _t('أمام', 'Front');
  String get back => _t('خلف', 'Back');
  String get onlyHere => _t(
    'على هذا الجهاز وفي نسخك الاحتياطية فقط',
    'Only on this phone and in your backups',
  );
  String get takePhoto => _t('التقط صورة', 'Take a photo');
  String get photoNote => _t(
    'المكان نفسه والضوء نفسه والمسافة نفسها تجعل المقارنة صادقة.',
    'The same spot, light and distance make it a fair comparison.',
  );
  String get standAsBefore =>
      _t('قف حيث وقفت في الصورة السابقة', 'Stand where you stood last time');
  String get standInOutline => _t(
    'أسند الهاتف وقف داخل الخط',
    'Prop the phone up and stand in the line',
  );
  String get guide => _t('الدليل', 'Guide');
  String get otherCamera => _t('الكاميرا الأخرى', 'The other camera');
  String get again => _t('من جديد', 'Again');
  String get keepIt => _t('احتفظ بها', 'Keep it');
  String waitSeconds(int s) => s == 0
      ? _t('بدون انتظار', 'No wait')
      : _t('الانتظار $s ثوانٍ', 'Wait $s seconds');
  String get noPhotosYet =>
      _t('صورة الآن وأخرى لاحقاً', 'One photo now, one later');
  String get noPhotosNote => _t(
    'ثم حرّك الخط بينهما لترى الفرق.',
    'Then slide the line between them.',
  );
  String get comparePhotos => _t('قارن بين الصورتين', 'Compare the two photos');
  String get whichPhoto => _t('أي يوم؟', 'Which day?');
  String get photoKept => _t('حُفظت الصورة', 'Photo kept');
  String get photoRemoved => _t('حُذفت الصورة', 'Photo removed');
  String get photoFailed => _t(
    'تعذّر فتح الكاميرا أو الصور. اسمح بها من الإعدادات.',
    'Couldn’t open the camera or your photos. Allow them in Settings.',
  );

  // ── Dibs Plus ──
  String get appName => _t('دبس', 'Dibs');
  String get plus => _t('دبس بلس', 'Dibs Plus');
  String get plusTitle => _t('خطة تتبعك.', 'A plan that follows you.');
  String plusFor(String name) => _t(
    '\u2068$name\u2069، هذه خطة تتبعك.',
    '$name, a plan that follows you.',
  );
  String plusForDay(String day) => _t(
    'تبدأ من $day، ويعدّلها دبس كلما تغيّر وزنك.',
    'You start at $day, and Dibs moves it as your weight moves.',
  );

  /// On what belongs to Plus.
  String get plusWord => _t('بلس', 'Plus');
  String get withPlus => _t('شاهده مع بلس', 'See it with Plus');
  String get changeDayNote => _t(
    'أضف تمارين وبدّلها ورتّبها',
    'Add exercises, swap them, change the sets',
  );
  String tryThis(String last) =>
      _t('جرّب هذا. آخر مرة $last', 'Try this. Last time $last');
  String get nextTime => _t('في المرة القادمة', 'Next time');
  String get nextTimeNote => _t(
    'الوزن والتكرار التاليان لكل تمرين',
    'The next weight and reps for each exercise',
  );
  String get olderLifts => _t('ما قبل 30 يوماً', 'Before the last 30 days');
  String get olderWorkouts =>
      _t('التمارين قبل 30 يوماً', 'Workouts over 30 days ago');
  String timesMore(int n) => isArabic
      ? switch (n) {
          1 => 'تمرين واحد محفوظ',
          2 => 'تمرينان محفوظان',
          < 11 => '$n تمارين محفوظة',
          _ => '$n تمريناً محفوظاً',
        }
      : n == 1
      ? '1 workout, kept for you'
      : '$n workouts, kept for you';
  String get bestOfEach =>
      _t('أفضل رقم لكل تمرين', 'The best of every exercise');
  String get besideWeekBefore =>
      _t('بجانب الأسبوع السابق', 'Next to the week before');
  String get besideWeekBeforeNote => _t(
    'كل رقم ومعه رقم الأسبوع الذي قبله',
    'Every number with the one from a week earlier',
  );

  String get morePeople => _t('درّب أكثر من شخص', 'Coach more people');
  String get morePeopleNote => _t(
    'الأول مجاني، والبقية مع بلس',
    'The first is free, the others come with Plus',
  );
  String get peoplePlus => _t(
    'تدريب أكثر من شخص يحتاج بلس. إن كنت مشتركاً فحاول بعد قليل.',
    'Coaching more than one person needs Plus. If you have it, try again in a moment.',
  );

  // ── The plan that follows the weight ──
  String get livePlan => _t('خطتك', 'Your plan');
  String get livePlanNote =>
      _t('سعرات تتبع وزنك الحقيقي', 'Calories that follow your real weight');
  String get kcalADay => _t('سعرة في اليوم', 'kcal a day');
  String get planAim => _t('ما هدفك؟', 'What is it for?');
  String get planHow => _t(
    'دبس يقارن ما سجّلته من أكل بما فعله وزنك في آخر أربعة أسابيع، فيعرف كم يستهلك جسمك في اليوم. ينظر مرة في الأسبوع، ويغيّر 150 سعرة على الأكثر، ولا يتغيّر شيء قبل أن توافق. هذا تقدير وليس نصيحة طبية.',
    'Dibs puts what you logged eating next to what your weight did in the last four weeks, and that gives what your body uses a day. It looks once a week, moves by 150 kcal at most, and nothing changes until you say yes. It is an estimate, not medical advice.',
  );
  String get planAdults => _t(
    'هذه الأرقام للبالغين. جسمك ما زال ينمو، فكُل حتى تشبع.',
    'These numbers are for adults. You are still growing, so eat until you are full.',
  );
  String get planLearning =>
      _t('دبس يتعرّف عليك', 'Dibs is getting to know you');
  String get planLearningNote => _t(
    'سجّل أكلك ووزنك، ويأتي الرقم مما يحدث فعلاً وليس من معادلة.',
    'Log your food and your weight. The number comes from what really happens, not from a formula.',
  );
  String get daysWithFood => _t('أيام سُجّل أكلها', 'Days with food');
  String get weightsOverDays =>
      _t('أوزان على مدى 10 أيام', 'Weights, over 10 days');
  String get planReady => _t('رقمك جاهز', 'Your number is ready');
  String planReadyNote(int days, int weights) => _t(
    'عرف دبس كم يستهلك جسمك في اليوم، من أكل مسجّل في $days يوماً ووزن مسجّل $weights مرات.',
    'From $days days of food and $weights weights, Dibs knows what your body uses a day.',
  );
  String get planFirst => _t('هدف يناسب جسمك.', 'A goal that fits your body.');
  String get planStays =>
      _t('كما هو الآن. لا حاجة لتغيير.', 'The same as now. Nothing to change.');
  String planMoves(String by, bool up) => _t(
    '${up ? 'أكثر' : 'أقل'} من الآن بـ $by سعرة.',
    '$by kcal ${up ? 'more' : 'less'} than now.',
  );
  String planWaits(String day) => _t(
    'هذا هدفك الآن. ينظر دبس مرة أخرى في $day، بعد أن يظهر التغيير على وزنك.',
    'This is your goal now. Dibs looks again on $day, once your weight has had time to answer.',
  );
  String planWhy(String ate, String? change, bool up, String burns) => _t(
    'أكلت نحو $ate سعرة في اليوم، و${change == null
        ? 'بقي وزنك كما هو'
        : up
        ? 'زاد وزنك $change في الأسبوع'
        : 'نقص وزنك $change في الأسبوع'}. إذن يستهلك جسمك نحو $burns.',
    'You ate about $ate kcal a day, and your weight ${change == null
        ? 'stayed where it was'
        : up
        ? 'went up $change a week'
        : 'went down $change a week'}. So your body uses about $burns.',
  );
  String get askPlan => _t('رقم جديد لخطتك', 'A new number for your plan');
  String get askPlanBody => _t(
    'من أكلك ووزنك في الأسابيع الماضية',
    'From your food and weight these past weeks',
  );

  String get aYear => _t('سنة', 'A year');
  String get aMonth => _t('شهر', 'A month');
  String freeFirst(int days) => _t(
    'أول ${_freeDays(days)} مجاناً',
    days == 1 ? 'The first day is free' : 'The first $days days are free',
  );
  String freeThen(int days, String price) => _t(
    'مجاناً ${_freeDays(days)}، ثم \u2068$price\u2069 في السنة',
    'Free for $days ${days == 1 ? 'day' : 'days'}, then $price a year',
  );
  String _freeDays(int n) => switch (n) {
    1 => 'يوم',
    2 => 'يومين',
    < 11 => '$n أيام',
    _ => '$n يوماً',
  };
  String get plusMine =>
      _t('شكراً. أنت تبقيه يعمل.', 'Thank you. You keep it running.');
  String get plusSay =>
      _t('قل يومك وصوّر وجبتك', 'Say your day, snap your meal');
  String get plusSayNote => _t(
    'الذكاء الاصطناعي يسجّلها، ويكتب رسالة عن أسبوعك',
    'The AI logs it, and writes a letter about your week',
  );
  String get plusPlan => _t('خطة تعدّل نفسها', 'A plan that adjusts itself');
  String get plusPlanNote => _t(
    'سعرات تتبع وزنك الحقيقي، وما ترفعه في المرة القادمة',
    'Calories that follow your real weight, and what to lift next',
  );
  String get plusPrograms => _t('كل برامج التمرين', 'Every gym program');
  String get plusProgramsNote => _t(
    'كوّن برنامجك وعدّله، واعرف ما تضعه على البار',
    'Make and change your own, and see what to load on the bar',
  );
  String get plusHistory => _t('تاريخك كله', 'Your whole history');
  String get plusHistoryNote => _t(
    'كل تمارينك وأرقامك، وكل أسبوع بجانب الذي قبله',
    'Every lift and record, and each week next to the last',
  );
  String get plusLooks => _t('ملابس لدبس', 'Outfits for Dibs');
  String get plusLooksNote => _t(
    'وألوان لبيته، وأيقونات للتطبيق',
    'Styles for his place, and icons for the app',
  );
  String plusLimits(int free, int most) => _t(
    'الذكاء الاصطناعي: $free مرات مجانية للتجربة. مع بلس حتى $most في اليوم، كي لا يسيء أحد استخدامه.',
    'The AI: $free free tries. With Plus up to $most a day, so that nobody can misuse it.',
  );
  String yearSaves(String perMonth, int percent) => _t(
    'أي \u2068$perMonth\u2069 في الشهر. توفّر \u2068$percent%\u2069.',
    'That is $perMonth a month. You save $percent%.',
  );
  String plusForYear(String price) =>
      _t('بلس، \u2068$price\u2069 في السنة', 'Plus, $price a year');
  String plusForMonth(String price) =>
      _t('بلس، \u2068$price\u2069 في الشهر', 'Plus, $price a month');
  String get justThanks => _t('اشكرنا فقط', 'Just say thanks');
  String get justThanksNote => _t(
    'مرة واحدة. لا تضيف شيئاً، لكنها تساعد.',
    'Once. It adds nothing, it just helps.',
  );
  String giveOnce(String price) => _t('ادفع \u2068$price\u2069', 'Give $price');
  String get plusFree => _t(
    'مجاناً للجميع وبلا إعلانات: العادات والماء والأكل والوزن والصيام وتسجيل التمارين والنسخ الاحتياطي.',
    'Free for everyone, with no ads: habits, water, food, weight, fasting, logging workouts and your backup.',
  );
  String get renewNote => _t(
    'يتجدد تلقائياً. ألغه متى شئت من إعدادات حسابك في المتجر.',
    'Renews by itself. Cancel any time in your store account settings.',
  );
  String get tryAgain => _t('حاول مرة أخرى', 'Try again');
  String get supporter => _t('ادعم التطبيق مرة واحدة', 'Support the app once');
  String get thanksForSupport =>
      _t('شكراً لدعمك', 'Thank you for your support');
  String get restorePurchases => _t('استعادة المشتريات', 'Restore purchases');
  String get nothingToRestore =>
      _t('لا توجد مشتريات سابقة', 'No earlier purchases found');
  String get plusActive => _t('اشتراكك فعّال', 'Your subscription is active');
  String get purchaseFailed => _t(
    'لم تكتمل العملية. إن خُصم المبلغ فاضغط «استعادة المشتريات».',
    'That did not finish. If you were charged, tap Restore purchases.',
  );
  String get storeUnavailable =>
      _t('تعذّر الوصول إلى المتجر', "Couldn't reach the store");
  String get privacyPolicy => _t('سياسة الخصوصية', 'Privacy policy');
  String get terms => _t('شروط الاستخدام', 'Terms of use');
  String get describeMeal =>
      _t('صف وجبتك أو صوّرها', 'Describe or photograph a meal');
  String get describeMealHint => _t(
    'مثال: صحن كبسة دجاج متوسط وكوب لبن',
    'e.g. a medium plate of chicken kabsa and a cup of laban',
  );
  String get choosePhoto => _t('اختر صورة', 'Choose a photo');
  String get estimate => _t('قدّر السعرات', 'Estimate');
  String get estimateNote => _t(
    'تقدير تقريبي. راجعه قبل الحفظ.',
    'A rough estimate. Check it before saving.',
  );
  String get aiConsentTitle => _t('سيغادر هذا جهازك', 'This leaves your phone');
  String get aiConsentBody => _t(
    'لتقدير الوجبة نرسل الصورة أو النص إلى خادمنا ثم إلى DeepInfra في أمريكا، حيث يعمل الذكاء الاصطناعي. لا نرسل اسمك ولا بقية بياناتك، ولا نحفظ الصورة. وتقول DeepInfra إنها لا تحفظها ولا تدرّب عليها.',
    'To estimate a meal, the photo or text goes to our server and then to DeepInfra in the US, where the AI runs. Your name and other data are not sent, and we don’t keep the photo. DeepInfra says it doesn’t either, and doesn’t train on it.',
  );
  String get aiConsentWeekBody => _t(
    'لكتابة الملخص نرسل متوسطات أسبوعك (العادات والنوم والخطوات والماء والسعرات، ومنها ما يأتي من تطبيق صحة) إلى خادمنا ثم إلى DeepInfra في أمريكا، حيث يعمل الذكاء الاصطناعي، بدون اسمك. وتقول DeepInfra إنها لا تحفظها ولا تدرّب عليها.',
    'To write the summary, your weekly averages (habits, sleep, steps, water and calories, including any from Apple Health) go to our server and then to DeepInfra in the US, where the AI runs, without your name. DeepInfra says it doesn’t keep them or train on them.',
  );
  String get agree => _t('موافق', 'Agree');
  String get aiNoFood => _t('لم نتعرّف على طعام', 'No food was recognised');
  String aiLimit(bool plus) => plus
      ? _t(
          'يكفي لهذا اليوم. جرّب غداً.',
          'That is all for today. Try tomorrow.',
        )
      : _t('انتهت مراتك المجانية', "You've used your free tries");
  String get aiBusy => _t(
    'الخدمة مشغولة اليوم. جرّب غداً أو أدخل القيم بنفسك.',
    'The service is full today. Try tomorrow or enter the values yourself.',
  );
  String get aiFailed => _t(
    'لم ينجح التقدير. حاول مرة أخرى.',
    "That didn't work. Please try again.",
  );
  String get writing => _t('يُكتب الآن…', 'Writing…');
  String get writeLetter => _t('أسبوعك في رسالة', 'Your week as a letter');
  String get readLetter => _t('اقرأ الرسالة', 'Read the letter');
  String get writeAgain => _t('اكتبها من جديد', 'Write it again');
  String get weekInWords => _t('أسبوعك في كلمات', 'Your week, in a few words');
  String get letterNote => _t(
    'الكلمات كتبها الذكاء الاصطناعي، والأرقام أرقامك. وليست نصيحة طبية.',
    'The words are written by AI. The numbers are yours. It is not medical advice.',
  );

  // ── Navigation ──
  String get habits => _t('العادات', 'Habits');
  String get fitness => _t('اللياقة', 'Fitness');
  String get water => _t('الماء', 'Water');

  // ── Habit Tracker ──
  String get today => _t('اليوم', 'Today');
  String get completed => _t('مكتمل', 'Completed');
  String get cancel => _t('إلغاء', 'Cancel');
  String get retry => _t('إعادة المحاولة', 'Retry');
  String get startupLoadFailed =>
      _t('تعذّر تحميل بياناتك', "Couldn't load your data");
  String get add => _t('إضافة', 'Add');
  String get deleteHabit => _t('حذف العادة', 'Delete habit');
  String confirmDeleteHabit(String name) => _t(
    'هل أنت متأكد من حذف "$name"؟',
    'Are you sure you want to delete "$name"?',
  );
  String get delete => _t('حذف', 'Delete');
  String get invalidNumber => _t('أدخل رقماً صحيحاً', 'Enter a valid number');

  // ── Weekday names ──
  List<String> get weekdays => _t(
    'الأحد,الاثنين,الثلاثاء,الأربعاء,الخميس,الجمعة,السبت',
    'Sunday,Monday,Tuesday,Wednesday,Thursday,Friday,Saturday',
  ).split(',');

  List<String> get weekdaysShort => _t(
    'أحد,اثنين,ثلاثاء,أربعاء,خميس,جمعة,سبت',
    'Sun,Mon,Tue,Wed,Thu,Fri,Sat',
  ).split(',');

  /// Where only one letter fits.
  List<String> get weekdayLetters =>
      _t('ح,ن,ث,ر,خ,ج,س', 'S,M,T,W,T,F,S').split(',');

  // ── Month names ──
  List<String> get months => _t(
    'يناير,فبراير,مارس,أبريل,مايو,يونيو,يوليو,أغسطس,سبتمبر,أكتوبر,نوفمبر,ديسمبر',
    'January,February,March,April,May,June,July,August,September,October,November,December',
  ).split(',');

  // ── Statistics ──

  // ── Tell him ──
  List<String> get thingsToSay => [
    _t(
      'شربت 500 مل وأكلت شاورما دجاج',
      'I drank 500 ml and had a chicken shawarma',
    ),
    _t('قرأت 15 دقيقة، بنش 80 في 8', 'Read 15 minutes, bench 80 for 8'),
    _t('كيف أسبوعي؟', 'How is my week going?'),
  ];
  String get orTypeIt => _t('أو اكتبه', 'Or type it');
  String get speak => _t('تكلّم', 'Speak');
  String get sendIt => _t('أرسل', 'Send');
  String get hearingYou => _t('أسمعك', 'Listening');
  String get oneMoment => _t('لحظة', 'One moment');
  String get cantHear => _t(
    'لا أستطيع السماع. اسمح بالميكروفون والتعرّف على الكلام من إعدادات هاتفك، أو اكتبه.',
    'I can’t hear you. Allow the microphone and speech recognition in your phone’s settings, or type it.',
  );
  String get ofWater => _t('ماء', 'of water');
  String get moodToday => _t('مزاج اليوم', 'mood today');
  String get doneAlready => _t('مسجّلة من قبل', 'Done already');
  String thingsLogged(int n) => switch (n) {
    0 => _t('لا جديد.', 'Nothing new.'),
    1 => _t('سجّلتها.', 'Logged.'),
    2 => _t('سجّلت الاثنين.', 'Both logged.'),
    3 => _t('سجّلت الثلاثة.', 'All three logged.'),
    4 => _t('سجّلت الأربعة.', 'All four logged.'),
    _ => _t('سجّلتها كلها.', 'All $n logged.'),
  };
  String leftOut(String words) => _t('تركت «$words».', 'I left out “$words”.');
  String get takenBack => _t('تراجعت عنها.', 'Taken back.');
  String get didntGetThat => _t('لم أفهم هذه.', 'I didn’t get that.');
  String get nothingLoggedPick =>
      _t('لم أسجّل شيئاً. اختر ما كان:', 'Nothing logged. Tap what it was:');
  String get didntWork => _t('لم ينجح.', 'That didn’t work.');
  String get keptYourWords => _t(
    'احتفظت بكلامك. قد يكون الاتصال.',
    'I kept your words. It may be the connection.',
  );
  String get byHand => _t('سجّل باليد', 'Log by hand');
  String allUsed(bool plus) => plus
      ? _t('انتهت مرات اليوم.', 'All used today.')
      : _t('انتهت مراتك المجانية.', 'Your free tries are used.');
  String get busyToday => _t('مشغول اليوم.', 'Full for today.');
  String get byHandIsFree =>
      _t('التسجيل باليد مجاني دائماً:', 'By hand is always free:');
  String get yourDaySoFar => _t('يومك حتى الآن.', 'Your day so far.');
  String get yourWeekButton => _t('أسبوعك', 'Your week');
  String get aiConsentTellBody => _t(
    'يحوّل هاتفك كلامك إلى نص، وقد تفعل ذلك Apple أو Google على خوادمهما. ثم نرسل الجملة مع أسماء عاداتك وتمارينك إلى خادمنا، ومنه إلى DeepInfra في أمريكا، حيث يعمل الذكاء الاصطناعي. لا نرسل اسمك ولا بقية بياناتك. وتقول DeepInfra إنها لا تحفظها ولا تدرّب عليها.',
    'Your phone turns speech into text, and Apple or Google may do that on their servers. The sentence, with the names of your habits and exercises, then goes to our server and on to DeepInfra in the US, where the AI runs. Your name and other data are not sent. DeepInfra says it doesn’t keep it or train on it.',
  );

  // ── Mood & Sleep ──
  String get moodAndSleep => _t('المزاج والنوم', 'Mood & sleep');
  List<String> get moodLabels =>
      _t(',ثقيل,متعب,عادي,جيد,رائع', ',Heavy,Low,Okay,Good,Bright').split(',');
  String get hourLetter => _t('س', 'h');
  String get minuteLetters => _t('د', 'min');
  String get sleepHours => _t('ساعات النوم', 'Sleep hours');
  String get hour => _t('ساعة', 'hour');
  String get average => _t('المعدل', 'Average');
  String get sleep => _t('النوم', 'Sleep');
  String get days => _t('أيام', 'Days');
  String get lastNight => _t('البارحة', 'Last night');
  String get asleep => _t('النوم', 'Asleep');
  String get awake => _t('الاستيقاظ', 'Awake');
  String get howWasIt => _t('كيف كان؟', 'How was it?');
  List<String> get sleepQualities =>
      _t('متقطّع,خفيف,جيد,عميق', 'Broken,Light,Good,Deep').split(',');
  String get sleptLikeThis => _t('نعم، نمت هكذا', 'Yes, like this');
  String get moveTheNight => _t(
    'حرّك القمر والشمس إلى وقتيهما',
    'Move the moon and the sun to their hours',
  );
  String sleepLogged(String amount) =>
      _t('سُجّل النوم: $amount', '$amount of sleep');
  String get andToday => _t('واليوم؟', 'And today?');
  String get andThatDay => _t('وذلك اليوم؟', 'And that day?');
  String get howeverItIs =>
      _t('كيفما كان، لا بأس.', 'However it is, it’s fine.');
  String moodLogged(String mood) => _t('المزاج: $mood', 'Mood: $mood');
  String aNight(String amount) => _t('$amount في الليلة', '$amount a night');
  String get averageThisWeek =>
      _t('متوسط هذا الأسبوع', 'The average this week');
  String get noNights => _t('لا ليالٍ بعد', 'No nights yet');
  String get nightsShowHere =>
      _t('تظهر هنا ليالي أسبوعك', 'The nights of your week show here');

  // ── Week Detail Tabs ──

  String get weight => _t('الوزن', 'Weight');
  String get steps => _t('الخطوات', 'Steps');
  String get assessment => _t('التقييم', 'Assessment');
  String get measurements => _t('القياسات', 'Measurements');

  // ── Nutrition Tab ──
  String get dailyTargets => _t('الأهداف اليومية', 'Daily targets');

  String get calories => _t('السعرات', 'Calories');
  String get protein => _t('بروتين', 'Protein');
  String get carbs => _t('كارب', 'Carbs');
  String get fats => _t('دهون', 'Fats');
  String get macroTargetsNote => _t(
    'هذه الأهداف ثابتة وتنطبق على كل أسبوع',
    'These targets apply to every week',
  );
  String get caloriesField => _t('السعرات الحرارية', 'Calories');
  String get proteinGrams => _t('البروتين (جرام)', 'Protein (g)');
  String get carbsGrams => _t('الكربوهيدرات (جرام)', 'Carbs (g)');
  String get fatsGrams => _t('الدهون (جرام)', 'Fats (g)');
  String get notLogged => _t('لم يتم التسجيل', 'Not logged');
  String get save => _t('حفظ', 'Save');

  // ── Weight Tab ──

  /// Kilos or pounds, whichever is shown.
  String get kg => usUnits ? _t('رطل', 'lb') : _t('كجم', 'kg');

  // ── Steps Tab ──

  String get step => _t('خطوة', 'steps');

  // ── Assessment Tab ──

  String get fluids => _t('السوائل', 'Fluids');

  String get progress => _t('التطور', 'Progress');
  String get fatigue => _t('الإجهاد', 'Fatigue');
  String get saveAssessment => _t('حفظ التقييم', 'Save assessment');

  // ── Water Tracker ──
  String mlLeft(String ml) => _t('باقي $ml مل', '$ml ml to go');
  String get goalReached => _t('وصلت إلى هدفك', 'Goal reached');
  String get customAmount => _t('كمية مخصصة', 'Custom amount');
  String get noWaterYet =>
      _t('لم تشرب شيئاً بعد', "You haven't drunk anything yet");
  String get dailyGoal => _t('هدف الشرب اليومي', 'Daily water goal');
  String get ml => _t('مل', 'ml');
  String mlAmount(int amount) => _t('$amount مل', '$amount ml');

  // ── Notifications ──
  String get notifications => _t('الإشعارات', 'Notifications');
  String get notificationsPermissionDenied =>
      _t('لم يتم منح إذن الإشعارات', 'Notification permission denied');

  // ── The pet ──
  String petMode(String mode) => switch (mode) {
    'full' => _t('كامل', 'Full'),
    'small' => _t('صغير', 'Small'),
    _ => _t('بدونه', 'Off'),
  };
  String petModeShort(String mode) => switch (mode) {
    'full' => _t('موجود دائماً', 'Always there'),
    'small' => _t('صغير على الأطراف', 'Small, at the edges'),
    _ => _t('بعيد عن الشاشة', 'Out of sight'),
  };
  String petModeLine(String mode) => switch (mode) {
    'full' => _t(
      'في المشهد، ويفعل كل شيء معك.',
      'He’s in the scene and does each thing with you.',
    ),
    'small' => _t(
      'يطلّ من الطرف ولا يشغلك.',
      'He looks in from the edge and keeps out of the way.',
    ),
    _ => _t(
      'الكوب والكتاب والبار فقط. كل الشاشات تعمل كما هي.',
      'Just the glass, the book and the bar. Every screen works the same.',
    ),
  };
  String get thePet => _t('الحيوان', 'The pet');
  String get changeName => _t('غيّر الاسم', 'Change the name');
  String get whatsHisName => _t('ما اسمه؟', 'What’s his name?');
  String get name => _t('الاسم', 'Name');

  // ── The day is done ──
  String get todayIsDone => _t('اكتمل يومك.', 'Today is done.');
  String get restIsYours => _t('وبقيته لك.', 'The rest of it is yours.');

  // ── His place ──
  /// [pet] is null when he is switched off.
  String placeOf(String? pet) =>
      pet == null ? _t('مكانك', 'Your place') : _t('بيت $pet', '$pet’s place');
  String get looks => _t('ملابس وبيت وأيقونة', 'Outfits and looks');
  String lookPart(String part) => switch (part) {
    'outfit' => _t('ملابسه', 'Outfit'),
    'den' => _t('بيته', 'His place'),
    _ => _t('الأيقونة', 'App icon'),
  };
  String outfitName(String outfit) => switch (outfit) {
    'none' => _t('بلا شيء', 'Nothing'),
    'scarf' => _t('وشاح', 'Scarf'),
    'glasses' => _t('نظارة', 'Glasses'),
    'headband' => _t('ربطة رأس', 'Headband'),
    'bowtie' => _t('ربطة عنق', 'Bow tie'),
    _ => _t('زهرة', 'Flower'),
  };
  String denName(String den) => switch (den) {
    'clay' => _t('طين', 'Clay'),
    'reeds' => _t('قصب', 'Reeds'),
    'tiles' => _t('بلاط', 'Tiles'),
    _ => _t('نجوم', 'Stars'),
  };
  String iconName(String icon) => switch (icon) {
    'lime' => _t('ليموني', 'Lime'),
    'night' => _t('ليلي', 'Night'),
    'water' => _t('أزرق', 'Blue'),
    'food' => _t('برتقالي', 'Orange'),
    _ => _t('وردي', 'Pink'),
  };
  String get keepWithPlus => _t('احتفظ به مع بلس', 'Keep it with Plus');
  String get lookKept => _t('تم', 'Kept');
  String get iconFailed => _t(
    'لم تتغيّر الأيقونة. حاول مرة أخرى.',
    'The icon did not change. Try again.',
  );
  String get seeThePlace => _t('شاهد البيت', 'See his place');
  String get wholeHome => _t('البيت كله', 'The whole home');
  String get nextRoom => _t('الغرفة التالية', 'Next room');
  String get startAWorkout => _t('ابدأ التمرين', 'Start a workout');
  String roomName(String room) => switch (room) {
    'outside' => _t('في الخارج', 'Outside'),
    'books' => _t('الكتب', 'Books'),
    'gym' => _t('النادي', 'Gym'),
    'water' => water,
    'kitchen' => _t('المطبخ', 'Kitchen'),
    'sleep' => _t('النوم', 'Sleep'),
    _ => _t('العبادة', 'Worship'),
  };

  /// How many things a room holds.
  String roomCount(String room, int n) {
    final (one, two, few, many, none, en, ens) = switch (room) {
      'outside' => (
        'حجر واحد',
        'حجران',
        'أحجار',
        'حجراً',
        'لا أحجار بعد',
        'stone',
        'stones',
      ),
      'books' => (
        'كتاب واحد',
        'كتابان',
        'كتب',
        'كتاباً',
        'لا كتب بعد',
        'book',
        'books',
      ),
      'gym' => (
        'زيارة واحدة',
        'زيارتان',
        'زيارات',
        'زيارة',
        'لا زيارات بعد',
        'visit',
        'visits',
      ),
      _ => (
        'طعام واحد',
        'طعامان',
        'أطعمة',
        'طعاماً',
        'لا شيء بعد',
        'food',
        'foods',
      ),
    };
    final rest = n % 100;
    return _t(switch (n) {
      0 => none,
      1 => one,
      2 => two,
      _ when rest >= 3 && rest <= 10 => '$n $few',
      _ when rest >= 11 => '$n $many',
      _ => '$n ${one.split(' ').first}',
    }, n == 0 ? 'No $ens yet' : '$n ${n == 1 ? en : ens}');
  }

  /// What a room is about. [pet] is false when he is switched off.
  String roomLine(String room, {required bool pet}) => switch (room) {
    'outside' =>
      pet
          ? _t(
              'يلتقط واحداً في كل يوم تمشي فيه. والنخلة تكبر مع أيامك.',
              'He picks one up on every day you walk. The palm grows with '
                  'your days.',
            )
          : _t(
              'واحد من كل يوم مشيت فيه. والنخلة تكبر مع أيامك.',
              'One from every day you walked. The palm grows with your days.',
            ),
    'books' => _t(
      'كتاب لكل يوم قرأت فيه. تبقى هنا مهما حدث.',
      'One for each day you read. They stay, whatever happens next.',
    ),
    'gym' => _t(
      'خط على الجدار لكل يوم تمرّنت فيه.',
      'A mark on the wall for each day you trained.',
    ),
    'water' =>
      pet
          ? _t(
              'في الحوض ما شربته اليوم. وهو فيه طبعاً.',
              'The pool holds what you drank today. He likes it in there.',
            )
          : _t(
              'في الحوض ما شربته اليوم.',
              'The pool holds what you drank today.',
            ),
    'kitchen' => _t(
      'لا شيء على الطاولة اليوم بعد.',
      'Nothing on the table today yet.',
    ),
    _ => _t('الليلة الماضية لم تُسجّل.', 'Last night isn’t logged.'),
  };
  String lastEaten(String name, {required bool pet}) => pet
      ? _t('الأخير: $name. وأكل مثلك.', 'The last was $name. He had the same.')
      : _t('الأخير: $name.', 'The last was $name.');
  String sleptToo({required bool pet}) => pet
      ? _t(
          'نمت ليلة أمس، فنام هو أيضاً.',
          'You slept last night, so he did too.',
        )
      : _t('هذه ليلة أمس.', 'That was last night.');
  String lampLine({required bool lit}) => lit
      ? _t('تم اليوم، والمصباح مضاء.', 'Done today. The lamp is lit.')
      : _t('يضيء المصباح حين يتم.', 'The lamp is lit when it’s done.');

  // ── Settings ──
  String get comesInFromHealth => _t(
    'النوم والتمارين والخطوات والوزن والأكل',
    'Sleep, workouts, steps, weight and food',
  );
  String get fastingDesc =>
      _t('رمضان وأيام القضاء', 'Ramadan, days to make up');
  String get you => _t('أنت', 'You');
  String get none => _t('لا شيء', 'None');
  String get noCopyYet => _t('لا توجد بعد', 'None yet');
  String get seeWhatItDoes => _t('شاهد ما يقدّمه', 'See what it does');
  String get aboutApp => _t('عن التطبيق', 'About');
  String get aboutLine => _t(
    'العادات والماء والأكل والصيام والنسخ الاحتياطي مجانية، وبلا إعلانات.',
    'Habits, water, food, fasting and your backup are free, with no ads.',
  );
  String get aboutNote => _t(
    'الذكاء الاصطناعي والمدرّب يصلهما فقط ما توافق على إرساله. ولا نعدّ ما تفتحه في التطبيق إلا إذا وافقت.',
    'The AI and a coach get only what you agree to send. What you open in the app is counted only if you said yes.',
  );

  // ── Counting what is used ──
  String get helpImprove => _t('ساعد في تحسين دبس', 'Help improve Dibs');
  String get mayWeCount => _t('تساعدنا في تحسين دبس؟', 'Help improve Dibs?');
  String get countWhatIOpen => _t('عدّ ما أفتحه', 'Count what I open');
  String get whatIsCounted => _t(
    'نودّ أن نعدّ أي أجزاء التطبيق تفتح، لنعرف ما نصلحه وما نبنيه بعده.',
    'We would like to count which parts of the app you open, to see what to fix and what to build next.',
  );
  String get whatIsNotCounted => _t(
    'لا نرسل أبداً ما تكتبه أو تأكله أو وزنك، ولا شيئاً عن الصيام أو الصلاة أو النوم أو المزاج.',
    'Never what you write, eat or weigh, and nothing about fasting, prayer, sleep or mood.',
  );
  String get countingOff => _t(
    'يصل العدد إلى خادمنا في الاتحاد الأوروبي مع التاريخ ولغتك وإصدار التطبيق، تحت رقم عشوائي لا اسمك. أوقفه من الإعدادات متى شئت فيُمحى. وهو لمن بلغ 16 سنة فأكثر.',
    'The counts go to our server in the European Union with the date, your language and the app’s version, under a random number and not your name. Switch it off in Settings and they are erased. For people of 16 and over.',
  );
  String get writeToUs => _t('راسلنا', 'Write to us');
  String get version => _t('الإصدار', 'Version');
  String get yourId => _t('معرّفك', 'Your ID');
  String get yourIdNote => _t(
    'اضغط لنسخه إن راسلتنا عن مشترياتك',
    'Tap to copy it, if you write to us about a purchase',
  );
  String get copied => _t('نُسخ', 'Copied');
  String get madeBy => _t('صنعه بهاء نجار', 'Made by Bahaa Najjar');
  String get language => _t('اللغة', 'Language');
  String get languageNote => _t(
    'كل شيء ينقلب معها: الشاشات والرسوم والتذكيرات.',
    'Everything turns around with it: screens, charts and reminders.',
  );

  // ── Apple Health ──
  String get appleHealth => _t('صحة Apple', 'Apple Health');
  String get syncAppleHealth =>
      _t('اربطه بصحة Apple', 'Share with Apple Health');
  String get syncing => _t('جاري المزامنة…', 'Syncing…');
  String get healthIn => _t(
    'يأتي منها: النوم والتمارين والخطوات والوزن والأكل. وفي المرة الأولى سنة كاملة مما مضى.',
    'Comes in: sleep, workouts, steps, weight and food. The first time, your whole last year.',
  );
  String get healthFrom => _t(
    'عندك Whoop أو Oura أو Garmin؟ شغّل صحة Apple من داخل تطبيقه، فيصل ما يسجّله إلى هنا.',
    'Whoop, Oura or Garmin? Switch on Apple Health inside its own app, and what it records comes in here.',
  );
  String get bringItIn => _t('أحضر ما عندك.', 'Bring what you have.');
  String get bringItInNote => _t(
    'عندك ساعة أو Whoop أو Oura أو Garmin؟ يحضر دبس سنتك الأخيرة من صحة Apple، فلا تبدأ من الصفر. شغّل صحة Apple من داخل تطبيقها أولاً.',
    'A watch, Whoop, Oura or Garmin? Dibs brings in your last year from Apple Health, so you don’t start from zero. Switch on Apple Health in their app first.',
  );
  String get connectHealth => _t('اربط صحة Apple', 'Connect Apple Health');
  String get startFresh => _t('ابدأ من جديد', 'Start fresh');

  /// A workout from Apple Health, by the name it has there.
  String activity(String kind) => switch (kind) {
    'running' => _t('جري', 'Running'),
    'walking' => _t('مشي', 'Walking'),
    'hiking' => _t('مشي في الطبيعة', 'Hiking'),
    'biking' => _t('دراجة', 'Cycling'),
    'swimming' => _t('سباحة', 'Swimming'),
    'rowing' => _t('تجديف', 'Rowing'),
    'elliptical' => _t('جهاز الإليبتيكال', 'Elliptical'),
    'stair_climbing' || 'stairs' || 'step_training' => _t('درج', 'Stairs'),
    'traditional_strength_training' ||
    'functional_strength_training' => _t('تمارين قوة', 'Strength training'),
    'core_training' => _t('تمارين البطن', 'Core training'),
    'high_intensity_interval_training' => _t('تمارين متقطعة', 'HIIT'),
    'cross_training' || 'mixed_cardio' => _t('تمارين متنوعة', 'Mixed training'),
    'yoga' => _t('يوغا', 'Yoga'),
    'pilates' => _t('بيلاتس', 'Pilates'),
    'flexibility' => _t('إطالة', 'Stretching'),
    'boxing' || 'kickboxing' => _t('ملاكمة', 'Boxing'),
    'martial_arts' => _t('فنون قتالية', 'Martial arts'),
    'jump_rope' => _t('نط الحبل', 'Jump rope'),
    'soccer' => _t('كرة قدم', 'Football'),
    'basketball' => _t('كرة سلة', 'Basketball'),
    'volleyball' => _t('كرة طائرة', 'Volleyball'),
    'tennis' => _t('تنس', 'Tennis'),
    'badminton' => _t('ريشة', 'Badminton'),
    _ => _t('تمرين', 'Workout'),
  };
  String get healthOut => _t(
    'يذهب إليها: الماء الذي تسجّله هنا.',
    'Goes out: the water you log here.',
  );
  String get healthNote => _t(
    'ما تكتبه بيدك هو الأساس، ولا تستبدله صحة Apple أبداً.',
    'What you type by hand always wins. Health never writes over it.',
  );
  String get healthPermissionDenied =>
      _t('لم يتم منح صلاحيات صحة Apple', 'Apple Health access was not allowed');

  // ── App lock ──
  String get appLock => _t('قفل التطبيق', 'App lock');
  String get askForFace =>
      _t('اطلب وجهي أو بصمتي', 'Ask for my face or finger');
  String get orPasscode => _t('أو رمز هاتفك', 'Or your phone’s passcode');
  String get lockNote => _t(
    'يُقفل بعد نصف دقيقة خارج التطبيق.',
    'It locks after half a minute away from the app.',
  );
  String get appLockUnavailable => _t(
    'فعّل قفل الشاشة في إعدادات جهازك أولاً',
    'Set up a screen lock in your phone settings first',
  );
  String get notLooking => _t('لا أنظر', 'I’m not looking');
  String get locked => _t('مقفل', 'Locked');
  String get unlock => _t('افتح', 'Unlock');
  String get unlockReason =>
      _t('افتح القفل لعرض بياناتك', 'Unlock to see your data');

  // ── Reminders ──
  String thingsRing(int n) => _t(
    switch (n) {
      0 => 'لن يرنّ شيء.',
      1 => 'شيء واحد يرنّ، في وقته.',
      2 => 'شيئان يرنّان، في وقتهما.',
      < 11 => '$n أشياء ترنّ، في وقتها.',
      _ => '$n شيئاً يرنّ، في وقته.',
    },
    switch (n) {
      0 => 'Nothing will ring.',
      1 => 'One thing rings, when you said.',
      < 10 =>
        '${const ['Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'][n - 2]} things ring, when you said.',
      _ => '$n things ring, when you said.',
    },
  );
  String reminderCount(int n) => _t(
    switch (n) {
      0 => 'لا شيء يرنّ',
      1 => 'تذكير واحد',
      2 => 'تذكيران',
      < 11 => '$n تذكيرات',
      _ => '$n تذكيراً',
    },
    switch (n) {
      0 => 'Nothing rings',
      1 => 'One reminder',
      _ => '$n reminders',
    },
  );
  String timesADay(int n) => '$n×';
  String get addOne => _t('أضف واحداً', 'Add one');
  String get remindMeAbout => _t('ذكّرني بـ', 'Remind me about');
  String willNotRing(String what) =>
      _t('لن يرنّ: $what', '$what will not ring');
  String quietFrom(String time) => _t('هدوء من $time', 'Quiet from $time');
  String quietFromLow(String time) => _t('هدوء من $time', 'quiet from $time');
  String untilTime(String time) => _t('حتى $time', 'until $time');
  String get quietUntil => _t('هدوء حتى', 'Quiet until');
  String get quietStarts => _t('بداية وقت الهدوء', 'Quiet hours start');
  String get noQuiet => _t('لا وقت للهدوء', 'No quiet hours');
  String get pullForQuiet =>
      _t('ارفع الليل ليهدأ كل شيء', 'Pull the night up for some quiet');
  String get waterRingsNote => _t(
    'موزّعة على اليوم، وفي الليل إن كنت صائماً. وإذا شربت سكت التالي ساعة.',
    'Spread over the day, or the night when you fast. After a drink, the next one stays quiet for an hour.',
  );

  // ── Backup ──
  String get backup => _t('النسخ الاحتياطي', 'Backup');
  String get everythingInOneFile =>
      _t('كل شيء في ملف واحد.', 'Everything, in one file.');
  String get everythingNote => _t(
    'أيامك وأكلك وتمارينك ووزنك وصورك. وأنت تختار أين يُحفظ.',
    'Your days, food, workouts, weight and photos. You choose where it goes.',
  );
  String get itIsAllInHere => _t('كل شيء هنا.', 'It is all in here.');
  String fileNote(String size) => _t(
    '$size، بلا كلمة سر. فاحفظه في مكان يخصّك، خارج هذا الهاتف.',
    '$size, with no password. Keep it somewhere that is yours, and not on this phone.',
  );
  String get makeTheFile => _t('أنشئ الملف', 'Make the file');
  String get saveItSomewhere => _t('احفظه في مكان', 'Save it somewhere');
  String get bringOneBack => _t('استرجع نسخة', 'Bring one back');
  String get goBackBefore =>
      _t('ارجع إلى ما قبل الاسترجاع', 'Back to before the last one');
  String get startOver => _t('من جديد', 'Start over');
  String get inTheFile => _t('في الملف', 'In the file');
  String get onThisPhone => _t('في هذا الهاتف', 'On this phone');
  String daysIn(int n) => _t(switch (n) {
    0 => 'لا أيام',
    1 => 'يوم واحد',
    2 => 'يومان',
    < 11 => '$n أيام',
    _ => '$n يوماً',
  }, n == 1 ? '1 day' : '$n days');
  String workoutCount(int n) => _t(switch (n) {
    0 => 'لا تمارين',
    1 => 'تمرين واحد',
    2 => 'تمرينان',
    < 11 => '$n تمارين',
    _ => '$n تمريناً',
  }, n == 1 ? '1 workout' : '$n workouts');
  String photoCount(int n) => _t(switch (n) {
    0 => 'لا صور',
    1 => 'صورة واحدة',
    2 => 'صورتان',
    < 11 => '$n صور',
    _ => '$n صورة',
  }, n == 1 ? '1 photo' : '$n photos');
  String get fileReplaces => _t(
    'سيحلّ الملف محلّ كل ما في هذا الهاتف.',
    'The file takes the place of everything on this phone.',
  );
  String fileReplacesNote(int days) => _t(
    '${days == 0 ? 'لا يُدمجان.' : 'لا يُدمجان، و${daysIn(days)} في هذا الهاتف فقط.'} وقبل البدء أحفظ ما لديك الآن، حتى تستطيع الرجوع.',
    '${days == 0 ? 'The two are not mixed.' : 'The two are not mixed, and ${daysIn(days)} ${days == 1 ? 'is' : 'are'} only on this phone.'} Before it starts, what you have now is kept, so you can go back.',
  );
  String get replaceWithFile => _t('استبدل بالملف', 'Replace with the file');
  String get keepWhatIHave => _t('أبقِ ما لدي', 'Keep what I have');
  String get broughtBack => _t('عاد كل شيء', 'It is all back');
  String get makingFile => _t('لحظة…', 'One moment…');
  String exportFailed(String error) =>
      _t('لم يُنشأ الملف: $error', 'The file was not made: $error');
  String importFailed(String error) => _t(
    'لم يتغيّر شيء. لا يمكن قراءة الملف: $error',
    'Nothing changed. That file can’t be read: $error',
  );

  // ── Calculators ──
  String get calculators => _t('الحاسبات', 'Calculators');
  String calcQuestion(String id) => switch (id) {
    'water' => _t('كم أشرب؟', 'How much water?'),
    'calories' => _t('كم سعرة؟', 'How many calories?'),
    'lift' => _t('أقصى وزن لمرة؟', 'My best single lift?'),
    'fat' => _t('نسبة الدهون؟', 'Body fat?'),
    'range' => _t('المدى الصحي؟', 'A healthy range?'),
    _ => _t('كتلة الجسم؟', 'BMI?'),
  };
  String calcInput(String id) => switch (id) {
    'weight' => weight,
    'height' => _t('الطول', 'Height'),
    'age' => _t('العمر', 'Age'),
    'load' => _t('رفعت', 'You lifted'),
    'reps' => _t('مرات', 'Times'),
    'waist' => _t('الخصر', 'Waist'),
    'neck' => _t('الرقبة', 'Neck'),
    'hips' => _t('الورك', 'Hips'),
    'gender' => _t('أنت', 'You are'),
    'heat' => _t('أيامك', 'Your days'),
    'activity' => _t('حركتك', 'You move'),
    _ => _t('هدفك', 'Your aim'),
  };
  List<String> get heatLabels =>
      _t('هادئة,عادية,حارة أو نشطة', 'Easy,Normal,Hot or active').split(',');
  List<String> get activityLabels =>
      _t('قليلة,خفيفة,متوسطة,كثيرة', 'Little,Some,Often,A lot').split(',');
  List<String> get aimLabels =>
      _t('إنقاص,ثبات,زيادة', 'Lose,Stay,Gain').split(',');
  List<String> get genderLabels => _t('رجل,امرأة', 'Man,Woman').split(',');
  String glassesADay(int n) => _t(
    'نحو ${n == 1
        ? 'كوب'
        : n == 2
        ? 'كوبين'
        : n < 11
        ? '$n أكواب'
        : '$n كوباً'} في اليوم، ومنها الشاي والقهوة.',
    'About $n glasses a day, tea and coffee included.',
  );
  String get caloriesSay => _t(
    'نقطة بداية. ووزنك خلال ثلاثة أسابيع أدقّ منها.',
    'A starting point. Your weight over three weeks knows better.',
  );
  String get caloriesFloor => _t(
    'لا نقترح أقل من هذا. إن أردت أقل فاسأل طبيباً.',
    'We don’t suggest less than this. For less, ask a doctor.',
  );
  String get liftSay => _t(
    'بالحساب لا بالرفع. سخّن جيداً واطلب من يراقبك قبل أن تجربه.',
    'Worked out, not lifted. Warm up and have someone spot you if you try it.',
  );
  String fatSay(int from, int to) => _t(
    'بشريط القياس، فقد يخطئ بمقدار 4. أي بين $from و$to.',
    'From a tape, so it can be off by 4. Somewhere from $from to $to.',
  );
  String get fatCheck => _t(
    'يُفترض أن يكون الخصر أعرض من الرقبة. راجع القياسين.',
    'The waist should be wider than the neck. Check the two.',
  );
  String get rangeSay => _t(
    'بحسب طولك. وكثير من الأقوياء فوقه وهم بخير.',
    'For your height. Strong people often sit above it and are well.',
  );
  String get bmiSay => _t(
    'الوزن مقابل الطول لا أكثر. لا يفرّق بين العضل والدهون، ووُضع للمجموعات لا لشخص واحد.',
    'Weight against height, nothing else. It can’t tell muscle from fat, and it was made for groups, not for one person.',
  );
  String get usual => _t('الشائع', 'usual');
  String get makeItMyGoal => _t('اجعله هدفي', 'Make it my goal');
  String get thisIsYourGoal => _t('هذا هو هدفك', 'This is your goal');
  String get newGoalSet => _t('هدف جديد', 'New goal set');
  String get howItWorks => _t('كيف حُسب، ومن أين', 'How it works, and sources');
  String calcHow(String id) => switch (id) {
    'water' => _t(
      'وزنك بالكيلوغرام × 30 أو 33 أو 35 مل، بحسب يومك. قاعدة عامة وليست قياساً.',
      'Your weight in kilos × 30, 33 or 35 ml, depending on your day. A rule of thumb, not a measurement.',
    ),
    'calories' => _t(
      'معادلة Mifflin-St Jeor (1990) لما يحرقه جسمك وهو مرتاح، مضروبة في حركتك: 1.2 أو 1.375 أو 1.55 أو 1.725. للإنقاص نطرح 400، وللزيادة نضيف 300. البروتين 1.6 جم لكل كيلو، والدهون 0.85 جم، والباقي كارب.',
      'The Mifflin-St Jeor equation (1990) for what your body burns at rest, times how much you move: 1.2, 1.375, 1.55 or 1.725. To lose we take away 400, to gain we add 300. Protein is 1.6 g a kilo, fat 0.85 g, and carbs are the rest.',
    ),
    'lift' => _t(
      'متوسط ثلاث معادلات: Epley وBrzycki وLombardi. تقلّ دقتها كلما زادت المرات.',
      'The average of three formulas: Epley, Brzycki and Lombardi. They get less exact with more reps.',
    ),
    'fat' => _t(
      'طريقة البحرية الأمريكية (Hodgdon وBeckett، 1984). الرقبة تحت تفاحة آدم، والخصر عند السرة للرجل وعند أضيق نقطة للمرأة، والورك عند أعرض نقطة. اجعل الشريط مستوياً بلا ضغط.',
      'The US Navy method (Hodgdon and Beckett, 1984). Neck just below the Adam’s apple, waist at the navel for men and at the narrowest point for women, hips at the widest. Keep the tape level and don’t press.',
    ),
    _ => _t(
      'الوزن بالكيلوغرام على مربع الطول بالمتر. وتعدّ منظمة الصحة العالمية ما بين 18.5 و24.9 مدى شائعاً للبالغين.',
      'Weight in kilos over height in metres squared. The World Health Organization calls 18.5 to 24.9 the usual range for adults.',
    ),
  };
  String get notADoctor => _t(
    'للمعرفة فقط، وليست بديلاً عن الطبيب. اسأل طبيبك قبل أي قرار يخصّ صحتك.',
    'For information only, and not a substitute for a doctor. Ask yours before you decide anything about your health.',
  );
  String get readTheSource => _t('اقرأ المصدر', 'Read the source');

  /// Centimetres or inches, whichever is shown.
  String get cm => usUnits ? _t('بوصة', 'in') : _t('سم', 'cm');

  /// 178 cm, or 5 ft 10 in.
  String height(double cm) {
    if (!usUnits) return '${formatNumber(cm, decimals: 1)} ${this.cm}';
    final inches = lengthShown(cm).round();
    final (feet, rest) = (inches ~/ 12, inches % 12);
    return _t('$feet قدم و$rest بوصة', '$feet ft $rest in');
  }

  String get units => _t('الوحدات', 'Units');
  String get unitsNote => _t(
    'الوزن والطول والمقاسات والأثقال. ما سجّلته من قبل يبقى كما هو ويتحوّل في العرض فقط.',
    'For weight, height, measures and lifts. What you logged stays as it is, and is only shown another way.',
  );
  String unitNames(bool us) => us
      ? _t('رطل وقدم', 'Pounds, feet')
      : _t('كيلو وسنتيمتر', 'Kilos, centimetres');
  String get yearUnit => _t('سنة', 'years');

  String get sounds => _t('الأصوات', 'Sounds');

  // ── You ──
  String get youNote => _t(
    'تُستخدم في الحاسبات، وتبقى على هذا الهاتف.',
    'Used by the calculators, and kept on this phone.',
  );
  String get notSaid => _t('غير محدد', 'Not said');
  String get deleteEverything => _t('احذف كل شيء', 'Delete everything');
  String get deleteEverythingAsk => _t('نبدأ من الصفر؟', 'Start from nothing?');
  String get deleteEverythingNote => _t(
    'يُحذف من هذا الهاتف كل ما سجّلته وصورك ووصفاتك وإعداداتك، ولا يمكن التراجع.',
    'Everything you logged, your photos, recipes and settings go from this phone, and nothing brings them back.',
  );
  String get deleteHealthNote =>
      _t('ما في تطبيق صحة يبقى هناك.', 'What is in Apple Health stays there.');
  String get deletePlusNote => _t(
    'اشتراكك لا يتوقف بهذا. أوقفه من المتجر.',
    'This doesn’t stop your subscription. You do that in the store.',
  );
  String get copyFirst => _t('احفظ نسخة أولاً', 'Make a copy first');
  String get yesDeleteIt => _t('نعم، احذف كل شيء', 'Yes, delete it all');
  String get deleteFailed => _t(
    'لم يُحذف كل شيء. حاول مرة أخرى.',
    'Not everything was deleted. Try again.',
  );
  String get clearAll => _t('امسحها كلها', 'Clear all of it');
  String get cleared => _t('مُسحت', 'Cleared');

  // ── Your parts ──
  String get yourParts => _t('أقسامك', 'Your parts');
  String get yourPartsNote => _t(
    'المس ما تريد أن تراه. الباقي يختفي ولا يُحذف شيء.',
    'Tap what you want to see. The rest hides, and nothing is deleted.',
  );
  String partName(AppPart part) => switch (part) {
    AppPart.habits => habits,
    AppPart.water => water,
    AppPart.food => food,
    AppPart.workout => workout,
    AppPart.sleep => moodAndSleep,
    AppPart.body => body,
    AppPart.fasting => fasting,
    AppPart.coach => coach,
  };
  String partsShown(int n, int all) => n == all
      ? _t('كلها ظاهرة', 'All of them are shown')
      : _t('$n من $all ظاهرة', '$n of $all are shown');

  /// [rang] is whether something in it reminded.
  String partHidden(String name, {required bool rang}) => rang
      ? _t(
          'أُخفي: $name. ما سجّلته محفوظ، ولن يصلك منه تذكير.',
          'Hidden: $name. What you logged is kept, and it won’t remind you.',
        )
      : _t(
          'أُخفي: $name. ما سجّلته محفوظ.',
          'Hidden: $name. What you logged is kept.',
        );
  String get coachStays => _t(
    'أنت تشارك أيامك الآن. أوقف المشاركة من صفحة المدرّب أولاً.',
    'You are sharing days right now. Stop that on the Coach page first.',
  );

  // ── First run ──
  String get hello => _t('أهلاً، سعيد بلقائك.', 'Hello. Good to meet you.');
  String get aboutAMinute =>
      _t('نحو دقيقة، وبدون حساب.', 'About a minute. No account.');
  String get pickParts => _t('اختر أقسامك.', 'Pick your parts.');
  String get pickPartsNote => _t(
    'لن ترى غير ما تختاره، ويمكنك تغييره متى شئت.',
    'You only see what you pick, and can change it any time.',
  );
  String get pickOne => _t('اختر واحداً أو أكثر', 'Pick at least one');
  (String, String) firstGoal(String about) => switch (about) {
    'food' => (
      _t('كم تأكل في اليوم؟', 'How much food a day?'),
      _t('رقم تقترب منه، بالسعرات.', 'A number to aim near, in kcal.'),
    ),
    'habits' => (
      _t('كم دقيقة تقرأ؟', 'How long will you read?'),
      _t('عادة صغيرة للبداية.', 'One small habit to begin with.'),
    ),
    _ => (
      _t('كم تشرب في اليوم؟', 'How much water a day?'),
      _t('2,000 مل بداية سهلة.', '2,000 ml is an easy place to start.'),
    ),
  };
  String get whatsYourName => _t('وما اسمك؟', 'And you are?');
  String get yourName => _t('اسمك', 'Your name');
  String get thatsMe => _t('هذا اسمي', 'That’s me');
  String get ratherNot => _t('أفضّل ألا أقول', 'I’d rather not say');
  String get aboutYou => _t('عنك أنت.', 'About you.');
  String get fitsYou => _t(
    'لتناسبك الأرقام. تخطَّ ما لا تريد قوله.',
    'So that the numbers fit you. Leave out what you like.',
  );
  String get howOld => _t('كم عمرك؟', 'How old are you?');
  String get howTall => _t('كم طولك؟', 'How tall are you?');
  String get howHeavy => _t('كم وزنك؟', 'What do you weigh?');
  String get howHeavyNote =>
      _t('رقم للبداية، لا أكثر.', 'A number to start from, that’s all.');
  String get howMuchMoving =>
      _t('كم تتحرك في العادة؟', 'How much do you move?');
  String get whatWeight =>
      _t('ماذا تريد لوزنك؟', 'What should your weight do?');
  String yourPlan(String name) => name.isEmpty
      ? _t('هذا يومك.', 'This is your day.')
      : _t('\u2068$name\u2069، هذا يومك.', '$name, this is your day.');
  String yourPlanNote({required bool workedOut}) => workedOut
      ? _t(
          'محسوب من إجاباتك. اضغط على أي رقم لتغيّره.',
          'Worked out from your answers. Tap a number to change it.',
        )
      : _t(
          'بداية سهلة. اضغط على أي رقم لتغيّره.',
          'An easy place to start. Tap a number to change it.',
        );
  String get thatsMyDay => _t('هذا يومي', 'That’s my day');
  String get weekComesNext => _t('أسبوعك هو التالي', 'Your week comes next');
  String get openMyDay => _t('افتح يومي', 'Open my day');
  String get start => _t('ابدأ', 'Start');
  String get skip => _t('تخطَّ', 'Skip');

  // ── A coach ──
  String get deletePeopleNote => _t(
    'ويُحذف من خادمنا اسمك وكل ما شاركته.',
    'Your name and everything you shared are deleted from our server too.',
  );
  String get deleteNeedsInternet => _t(
    'تعذّر الوصول إلى الخادم لحذف ما عليه، فلم يُحذف شيء. حاول حين يتوفر الإنترنت.',
    'Couldn’t reach the server to delete what is there, so nothing was deleted. Try again with internet.',
  );
  String get coach => _t('المدرّب', 'Coach');
  String get whoIsOnYourSide => _t('من يقف معك؟', 'Who is on your side?');
  String get whoIsNote => _t(
    'صديق أو مدرّب حقيقي، الطريقة واحدة: اطلب رمزاً من هاتف من يتابعك، ثم اكتبه هنا.',
    'A friend, or a real trainer. Ask for a code from their phone and type it here.',
  );
  String get theirCode => _t('الرمز الذي وصلك', 'The code from their phone');
  String get codeHint => 'R7K 4M2';
  String get findThem => _t('ابحث', 'Find them');
  String get codeWrong =>
      _t('الرمز ستة حروف أو أرقام', 'A code has six letters or numbers');
  String get codeGone => _t(
    'لا أحد لديه هذا الرمز الآن. اطلب رمزاً جديداً.',
    'No one has this code now. Ask for a new one.',
  );
  String foundPerson(String name) =>
      _t('وجدنا \u2068$name\u2069', 'Found \u2068$name\u2069');
  String get foundNote => _t(
    'يصل أكلك وماؤك وتمارينك وعاداتك لآخر سبعة أيام، وما يتغيّر فيها. لا يصل وزنك ولا القرآن والصلاة. ولا تُشارَك صورك أبداً. تغيّر هذا متى شئت.',
    'They will see your food, water, workouts and habits of the last seven days, as they change. Not your weight, and never Quran, prayer or your photos. You can change this at any time.',
  );
  String habitsTheySee(String names) =>
      _t('العادات التي تصل: $names', 'The habits they will see: $names');
  String get whichHabits => _t('أي العادات؟', 'Which habits');
  String get connect => _t('موافق، ابدأ', 'Yes, connect');
  String get notThem => _t('شخص آخر', 'Not them');
  String get imTheCoach => _t('أنا من يتابع', 'I’m the coach');
  String get imTheCoachNote =>
      _t('أعطِ رمزاً، وشاهد من أضافك', 'Give a code, and see who added you');
  String get peopleName => _t('ما اسمك؟', 'What is your name?');
  String get peopleNameLabel =>
      _t('الاسم الذي يراه الآخرون', 'The name others see');
  String get peopleRules => _t('قبل أن تبدأ', 'Before you start');
  String get peopleRulesNote => _t(
    'هذا الجزء يعمل عبر خادمنا في أوروبا. يُحفظ عليه اسمك هنا وما تختار مشاركته، ويُحذف حين تتوقف.\n\nلا إساءة ولا إعلانات ولا نصائح تضر. من يفعل ذلك نوقفه، ويمكنك الإبلاغ عنه من هنا.',
    'This part works through our server in Europe. It keeps the name you give here and what you choose to share, and deletes it when you stop.\n\nNo abuse, no adverts and no advice that does harm. We remove people who do that, and you can report them here.',
  );
  String letterFrom(String name) =>
      _t('رسالة من \u2068$name\u2069', 'From \u2068$name\u2069');
  String get nothingYet => _t('لا رسائل بعد.', 'Nothing yet.');
  String nothingYetNote(String name) => _t(
    'حين تصل رسالة من \u2068$name\u2069 تجدها هنا وفي الرئيسية.',
    'When \u2068$name\u2069 writes, it is here and on Home.',
  );
  List<String> get quickReplies => isArabic
      ? ['سأفعل', 'شكراً', 'ليس هذا الأسبوع']
      : ['Will do', 'Thanks', 'Not this week'];
  String get writeBack => _t('اكتب رداً', 'Write back');
  String writeTo(String name) =>
      _t('إلى \u2068$name\u2069', 'To \u2068$name\u2069');
  String get yourWords => _t('كلماتك', 'Your words');
  String get sent => _t('أُرسلت', 'Sent');
  String youSaid(String text) => _t('قلت: $text', 'You said: $text');
  String goalEveryDay(String goal) => switch (goal) {
    'water' => _t('الماء كل يوم', 'Water, every day'),
    'calories' => _t('السعرات كل يوم', 'Calories, every day'),
    'protein' => _t('البروتين كل يوم', 'Protein, every day'),
    _ => _t('الخطوات كل يوم', 'Steps, every day'),
  };
  String goalUnit(String goal) => switch (goal) {
    'water' => ml,
    'calories' => kcal,
    'protein' => gram,
    _ => steps,
  };
  String nowIs(String amount) =>
      _t('هدفك الآن $amount', 'Your goal is $amount now');
  String nowIsTheirs(String amount) =>
      _t('الهدف الآن $amount', 'The goal is $amount now');
  String get accept => _t('أقبل', 'Accept');
  String get keepMine => _t('أبقي هدفي', 'Keep mine');
  String get keepMyProgram => _t('أبقي برنامجي', 'Keep mine');
  String get yoursNow => _t('صار هدفك', 'Yours now');
  String get youKeptYours => _t('أبقيت على هدفك', 'You kept yours');
  String get programForYou => _t('برنامج لك', 'A program for you');
  String get programYours => _t('هذا برنامجك الآن', 'This is your program now');
  String get programKeptOut =>
      _t('أبقيت على برنامجك', 'You kept your own program');
  String get useIt => _t('استخدمه', 'Use it');
  String get lookFirst => _t('أراه أولاً', 'Look first');
  String daysAWeek(int n) => isArabic
      ? 'أيام التمرين في الأسبوع: $n'
      : n == 1
      ? 'One day a week'
      : '$n days a week';
  String lookedAt(String name, String when) => _t(
    'آخر اطّلاع من \u2068$name\u2069: $when',
    '\u2068$name\u2069 last looked: $when',
  );
  String notLooked(String name) => _t(
    'لا اطّلاع من \u2068$name\u2069 بعد',
    '\u2068$name\u2069 has not looked yet',
  );
  String seesOf(int n, int all) =>
      _t('تشارك $n من $all. أنت تختار.', 'You share $n of $all. You choose.');
  String whatTheySee(String name) =>
      _t('ما تشاركه مع \u2068$name\u2069', 'What \u2068$name\u2069 sees');
  String someOf(String some, String all) =>
      _t('$some من $all', '$some of $all');
  String get notShared => _t('غير مُشارَك', 'Not shared');
  String shareName(String share) => switch (share) {
    'food' => _t('الأكل', 'Food'),
    'water' => _t('الماء', 'Water'),
    'workouts' => _t('التمارين', 'Workouts'),
    'habits' => _t('العادات', 'Habits'),
    _ => weight,
  };
  String shareNote(String share) => switch (share) {
    'food' => _t('مجموع سعرات اليوم', 'The calories of each day'),
    'water' => _t('مجموع اليوم', 'How much each day'),
    'workouts' => _t('التمارين والجولات', 'Exercises and sets'),
    'habits' => _t(
      'الأسماء وما أُنجز، دون القرآن والصلاة',
      'Names and ticks, without Quran and prayer',
    ),
    _ => _t('حين تسجّل وزنك', 'When you log it'),
  };
  String get sharingNote => _t(
    'آخر سبعة أيام فقط. ما توقفه يختفي من الخادم فوراً، وصورك لا تُرسل أبداً.',
    'Only the last seven days. What you switch off leaves the server at once, and your photos are never sent.',
  );
  String get stopSharing => _t('أوقف المشاركة', 'Stop sharing');
  String stopSharingAsk(String name) => _t(
    'تتوقف المشاركة مع \u2068$name\u2069، وتُحذف الرسائل بينكما.',
    '\u2068$name\u2069 sees nothing any more, and the letters between you are deleted.',
  );
  String get stopIt => _t('أوقف', 'Stop');
  String get peopleICoach => _t('من أتابعهم', 'People I coach');
  String get nobodyYet => _t('لا أحد بعد.', 'Nobody yet.');
  String get nobodyYetNote => _t(
    'أعطِ رمزاً لمن يطلب متابعتك. يُكتب في الهاتف الآخر، ومنه يُختار ما تراه.',
    'Give a code to someone who wants you along. They type it on their phone and choose what you see.',
  );
  String get giveCode => _t('أعطِ رمزاً', 'Give a code');
  String get codeWorksOnce => _t(
    'يعمل مرة واحدة، خلال سبعة أيام. يُكتب في: الإعدادات، ثم المدرّب.',
    'It works once, within seven days. They type it under Settings, Coach.',
  );
  String get sendCode => _t('أرسل الرمز', 'Send the code');
  String codeMessage(String code) => _t(
    'رمزي في دبس: $code\nاكتبه في الإعدادات، ثم المدرّب.',
    'My code in Dibs: $code\nType it under Settings, Coach.',
  );
  String get wroteBack => _t('وصلك رد', 'Wrote back');
  String lastShared(String when) => _t('آخر تحديث: $when', 'Updated: $when');
  String get nothingShared => _t('لا أرقام بعد', 'No numbers yet');
  String get suggestGoal => _t('اقترح هدفاً', 'Suggest a goal');
  String get sendProgram => _t('أرسل برنامجي', 'Send my program');
  String get noProgramYet => _t(
    'اصنع برنامجاً في صفحة التمارين أولاً',
    'Make a program under Workout first',
  );
  String get noWorkout => _t('لا تمرين', 'No workout');
  String get saidYes => _t('قُبل', 'Accepted');
  String get saidNo => _t('لم يُقبل', 'Not taken');
  String get noAnswer => _t('بلا رد بعد', 'No answer yet');
  String get lettersBetween => _t('الرسائل', 'Letters');
  String get report => _t('أبلغ', 'Report');
  String get reportWhy => _t('ما المشكلة؟', 'What is wrong?');
  String reportReason(String why) => switch (why) {
    'rude' => _t('إساءة', 'Rude or abusive'),
    'unsafe' => _t('نصيحة قد تضر', 'Could do harm'),
    'spam' => _t('إعلان أو تكرار', 'Adverts or spam'),
    _ => _t('شيء آخر', 'Something else'),
  };
  String get reported =>
      _t('وصل البلاغ وسنراجعه. شكراً.', 'Reported. We will look at it.');
  String get reportEndsIt => _t(
    'ينتهي الاتصال بينكما فوراً، وتصلنا آخر الرسائل لنراجعها.',
    'This also ends the connection, and we get the last letters to look at.',
  );
  String get peopleGone =>
      _t('لم يعد هذا موجوداً', 'That is not there any more');
  String get peopleLimit =>
      _t('يكفي لهذا اليوم. جرّب غداً.', 'That is all for today. Try tomorrow.');
  String get peopleBanned =>
      _t('أوقفنا هذا الحساب', 'We have stopped this account');
  String get peopleFailed => _t(
    'تعذّر الوصول إلى الخادم. حاول مرة أخرى.',
    'Couldn’t reach the server. Try again.',
  );
  String coachWrote(String name) =>
      _t('رسالة من $name', '$name left you a letter');
  String get someoneWrote =>
      _t('وصلك رد ممن تتابعهم', 'Someone you coach wrote back');
  String get readIt => _t('اقرأها', 'Read it');

  // ── Recipes for everyone ──
  String get everyonesRecipes => _t('وصفات الجميع', 'Everyone’s recipes');
  String get noSharedYet => _t('لا وصفات هنا بعد.', 'No recipes here yet.');
  String get noSharedNote => _t(
    'شارك وصفتك من قائمتها، فتكون الأولى.',
    'Share one of yours from its menu, and be the first.',
  );
  String recipeBy(String name) =>
      _t('من \u2068$name\u2069', 'By \u2068$name\u2069');
  String get shareRecipe => _t('شاركها مع الجميع', 'Share with everyone');
  String get shareRecipeNote => _t(
    'يراها الجميع باسمك هنا، مع صورتها الأولى إن كانت لها صورة. نراجعها أولاً، فقد تظهر بعد يوم أو أكثر. ويمكنك سحبها متى شئت.',
    'Everyone can see it, with the name you use here and its first photo, if it has one. We look at it first, so it can take a day or more. You can take it back at any time.',
  );
  String get shareAgain => _t('أرسل التعديلات', 'Send the changes');
  String get takeBack => _t('اسحبها', 'Take it back');
  String get recipeTakenBack => _t('سُحبت الوصفة', 'Taken back');
  String postStatus(String status) => switch (status) {
    'up' => _t('يراها الجميع', 'Everyone can see it'),
    'down' => _t('لم تُقبل', 'Not accepted'),
    _ => _t('قيد المراجعة', 'Waiting to be looked at'),
  };
  String get recipeSent => _t(
    'أُرسلت. تظهر بعد مراجعتها.',
    'Sent. It shows once we have looked at it.',
  );
  String get addToMine => _t('أضفها إلى وصفاتي', 'Add to mine');
  String addedToMine(String name) =>
      _t('أُضيفت إلى وصفاتك: $name', '$name is with yours now');
  String get hidePerson =>
      _t('أخفِ وصفات هذا الشخص', 'Hide this person’s recipes');
  String get hidden =>
      _t('لن ترى وصفات هذا الشخص بعد الآن', 'Hidden from now on');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  /// The words hold units, so they are made again when those change.
  final bool us;

  const _AppLocalizationsDelegate(this.us);

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => old.us != us;
}
