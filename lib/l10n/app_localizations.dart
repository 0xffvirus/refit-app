import 'dart:math';
import 'package:flutter/material.dart';
import '../figure/muscles.dart';
import '../models/program.dart';
import '../utils/number_input.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  String slideToOne({required bool tell}) => tell
      ? _t('مرّر إلى واحدة، أو قلها لدبس', 'Slide to one, or just tell Dibs')
      : _t('اضغط واحدة أو مرّر إليها', 'Tap one, or slide to it');
  String dropName(String drop) => switch (drop) {
    'water' => water,
    'food' => food,
    'tell' => _t('قل لدبس', 'Tell Dibs'),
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
  String get yesDone => _t('نعم، تم', 'Yes, done');
  String get later => _t('لاحقاً', 'Later');
  String get somethingElse => _t('شيء آخر', 'Something else');
  String get askWater => _t('تشرب ماء؟', 'Some water?');
  String get askStart => _t('بماذا تبدأ؟', 'Where do we start?');
  String get askStartBody =>
      _t('اختر عادة واحدة تكفي', 'One habit is enough for now');
  String get pickHabit => _t('اختر عادة', 'Pick a habit');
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
  String get petTitle => _t('دبس', 'Dibs');
  String get petDesc =>
      _t('كم يظهر اليربوع في التطبيق', 'How much of the jerboa you see');
  String petMode(String mode) => switch (mode) {
    'full' => _t('كامل', 'Full'),
    'small' => _t('صغير', 'Small'),
    _ => _t('مخفي', 'Off'),
  };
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

  String dayName(DayKind day) => _t(
    'راحة,دفع,سحب,أرجل,علوي,سفلي,كل الجسم,صدر وظهر,أكتاف وذراع',
    'Rest,Push,Pull,Legs,Upper,Lower,Full body,Chest and back,Arms',
  ).split(',')[day.index];
  String dayShort(DayKind day) => _t(
    'راحة,دفع,سحب,أرجل,علوي,سفلي,كامل,صدر,ذراع',
    'Rest,Push,Pull,Legs,Upper,Lower,Full,Chest,Arms',
  ).split(',')[day.index];

  /// What a workout is called: one without a day of the program has no name.
  String workoutName(DayKind? day) => day == null || day == DayKind.rest
      ? _t('تمرين', 'Workout')
      : dayName(day);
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

  String startDay(DayKind day) =>
      _t('ابدأ ${dayName(day)}', 'Start ${dayName(day).toLowerCase()}');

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
    'الكل,بار,دمبل,أجهزة,بدون أدوات',
    'All,Barbell,Dumbbells,Machines,No equipment',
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
  String get showWeight => _t('أظهر الوزن', 'Show the weight');
  String get setRemoved => _t('حُذفت الجولة', 'Set removed');
  String get records => _t('أرقامك', 'Your records');
  String oneRepEstimate(String kg) =>
      _t('نحو $kg كجم لتكرار واحد', 'about $kg kg for one rep');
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
    'بالسنتيمتر، مع الفرق عن المرة السابقة',
    'In cm, with the change since last time',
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

  // ── Refit Plus ──
  String get plus => 'Refit Plus';
  String get plusDesc =>
      _t('سجّل وجبتك بصورة أو جملة', 'Log a meal from a photo or a sentence');
  String get plusTitle => _t(
    'صوّر وجبتك أو صفها، وRefit يقدّر سعراتها',
    'Photograph or describe a meal and Refit estimates it',
  );
  List<String> get plusPoints => [
    _t(
      'تقدير الوجبات من صورة أو جملة',
      'Meal estimates from a photo or a sentence',
    ),
    _t('ملخص أسبوعي مكتوب لأرقامك', 'A written summary of your week'),
  ];
  String get plusFree => _t(
    'كل ما هو مجاني اليوم يبقى مجانياً، وبلا إعلانات.',
    'Everything that is free today stays free, with no ads.',
  );
  String perYear(String price) =>
      _t('\u2068$price\u2069 في السنة', '$price a year');
  String get subscribe => _t('اشترك', 'Subscribe');
  String get renewNote => _t(
    'يتجدد كل سنة إلى أن تلغيه من إعدادات حسابك في المتجر.',
    'Renews every year until you cancel in your store account settings.',
  );
  String get plusLimits => _t(
    'حتى 50 مرة في الشهر. وبدون اشتراك 5 مرات في الشهر مجاناً.',
    'Up to 50 times a month. Without a subscription, 5 a month are free.',
  );
  String get tryAgain => _t('حاول مرة أخرى', 'Try again');
  String get supporter => _t('ادعم التطبيق مرة واحدة', 'Support the app once');
  String supporterPrice(String price) =>
      _t('\u2068$price\u2069، بلا اشتراك', '$price, no subscription');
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
    'لتقدير الوجبة نرسل الصورة أو النص إلى خادمنا ثم إلى Anthropic. لا نرسل اسمك ولا بقية بياناتك، ولا نحفظ الصورة، وقد تحتفظ بها Anthropic حتى 30 يوماً.',
    'To estimate a meal, the photo or text goes to our server and then to Anthropic. Your name and other data are not sent, and we don’t keep the photo. Anthropic may keep it for up to 30 days.',
  );
  String get aiConsentWeekBody => _t(
    'لكتابة الملخص نرسل متوسطات أسبوعك (العادات والنوم والخطوات والماء والسعرات، ومنها ما يأتي من تطبيق صحة) إلى خادمنا ثم إلى Anthropic، بدون اسمك. وقد تحتفظ بها Anthropic حتى 30 يوماً.',
    'To write the summary, your weekly averages (habits, sleep, steps, water and calories, including any from Apple Health) go to our server and then to Anthropic, without your name. Anthropic may keep them for up to 30 days.',
  );
  String get agree => _t('موافق', 'Agree');
  String get aiNoFood => _t('لم نتعرّف على طعام', 'No food was recognised');
  String get aiLimit =>
      _t('وصلت إلى حدّ هذا الشهر', "You've reached this month's limit");
  String get aiBusy => _t(
    'الخدمة مشغولة اليوم. جرّب غداً أو أدخل القيم بنفسك.',
    'The service is full today. Try tomorrow or enter the values yourself.',
  );
  String get aiFailed => _t(
    'لم ينجح التقدير. حاول مرة أخرى.',
    "That didn't work. Please try again.",
  );
  String get writing => _t('يُكتب الآن…', 'Writing…');
  String get writeSummary => _t('اكتب ملخصاً لأسبوعي', 'Summarise my week');

  // ── Navigation ──
  String get habits => _t('العادات', 'Habits');
  String get fitness => _t('اللياقة', 'Fitness');
  String get water => _t('الماء', 'Water');
  String get tools => _t('الأدوات', 'Tools');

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

  // ── Month names ──
  List<String> get months => _t(
    'يناير,فبراير,مارس,أبريل,مايو,يونيو,يوليو,أغسطس,سبتمبر,أكتوبر,نوفمبر,ديسمبر',
    'January,February,March,April,May,June,July,August,September,October,November,December',
  ).split(',');

  // ── Statistics ──
  String get remaining => _t('متبقي', 'Remaining');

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

  String get kg => _t('كجم', 'kg');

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

  // ── Settings / Calculators ──
  String get calculators => _t('الحاسبات', 'Calculators');
  String get calculatorsDesc => _t(
    'الماء والسعرات وكتلة الجسم وأقصى رفعة',
    'Water, calories, BMI, 1RM and more',
  );
  String get waterIntakeCalc =>
      _t('حاسبة شرب الماء', 'Water intake calculator');
  String get waterIntakeDesc =>
      _t('احسب احتياجك اليومي حسب وزنك', 'Your daily needs, by weight');
  String get macroCalc =>
      _t('حاسبة السعرات والماكروز', 'Calorie and macro calculator');
  String get macroCalcDesc =>
      _t('احسب سعراتك وتوزيع الماكروز', 'Calories, protein, carbs and fats');
  String get bmiCalc => _t('حاسبة كتلة الجسم BMI', 'BMI calculator');
  String get bmiCalcDesc =>
      _t('اعرف تصنيف وزنك حسب طولك', 'Your weight for your height');
  String get oneRmCalc => _t('حاسبة أقصى رفعة 1RM', '1RM calculator');
  String get oneRmCalcDesc =>
      _t('احسب أقصى وزن تقدر ترفعه', 'Estimate your max lift');
  String get bodyFatCalc => _t('حاسبة نسبة الدهون', 'Body fat calculator');
  String get bodyFatCalcDesc => _t('طريقة البحرية الأمريكية', 'US Navy method');
  String get idealWeightCalc =>
      _t('حاسبة الوزن المثالي', 'Ideal weight calculator');
  String get idealWeightCalcDesc =>
      _t('اعرف وزنك المثالي حسب طولك', 'Find your ideal weight by height');

  // ── Apple Health ──
  String get syncAppleHealth => _t('مزامنة صحة Apple', 'Sync Apple Health');
  String get syncing => _t('جاري المزامنة...', 'Syncing…');
  String get healthSyncData =>
      _t('التغذية، الوزن، النوم، الخطوات', 'Nutrition, weight, sleep, steps');
  String get healthPermissionDenied =>
      _t('لم يتم منح صلاحيات صحة Apple', 'Apple Health access was not allowed');

  // ── App lock ──
  String get appLock => _t('قفل التطبيق', 'App lock');
  String get appLockDesc => _t(
    'افتح Refit ببصمتك أو وجهك أو رمز الجهاز',
    'Open Refit with your face, fingerprint or passcode',
  );
  String get appLockUnavailable => _t(
    'فعّل قفل الشاشة في إعدادات جهازك أولاً',
    'Set up a screen lock in your phone settings first',
  );
  String get appLocked => _t('التطبيق مقفل', 'Refit is locked');
  String get unlock => _t('فتح القفل', 'Unlock');
  String get unlockReason =>
      _t('افتح القفل لعرض بياناتك', 'Unlock to see your data');

  // ── Backup ──
  String get backup => _t('النسخ الاحتياطي', 'Backup');
  String get exportBackup => _t('تصدير النسخة الاحتياطية', 'Export backup');
  String get exportBackupDesc => _t(
    'حفظ جميع البيانات والصور في ملف واحد',
    'Save all data and photos in one file',
  );
  String get importBackup => _t('استيراد نسخة احتياطية', 'Import backup');
  String get importBackupDesc =>
      _t('استعادة البيانات من ملف محفوظ', 'Restore data from a saved file');
  String get backupNote => _t(
    'احفظ النسخة الاحتياطية في مكان آمن (iCloud, Google Drive) حتى تقدر تسترجع بياناتك لو حذفت التطبيق.',
    'Save your backup in a safe place (iCloud, Google Drive) so you can restore your data if you delete the app.',
  );
  String get exporting => _t('جاري التصدير...', 'Exporting…');
  String exportFailed(String error) =>
      _t('فشل التصدير: $error', 'Export failed: $error');
  String get importConfirmTitle => _t('استيراد نسخة احتياطية', 'Import backup');
  String get importConfirmBody => _t(
    'سيتم استبدال جميع البيانات الحالية بالبيانات من الملف المختار.\n\nهل أنت متأكد؟',
    'All current data will be replaced with data from the selected file.\n\nAre you sure?',
  );
  String get confirmImport => _t('متأكد، استيراد', 'Yes, import');
  String get importing => _t('جاري الاستيراد...', 'Importing…');
  String get importSuccess =>
      _t('تم استيراد النسخة الاحتياطية بنجاح', 'Backup imported successfully');
  String importFailed(String error) =>
      _t('فشل الاستيراد: $error', 'Import failed: $error');

  // ── Water Intake Calculator ──
  String get consumptionRate => _t('معدل الاستهلاك', 'Consumption rate');
  String get lowRate => _t('منخفض', 'Low');
  String get mediumRate => _t('متوسط', 'Medium');
  String get highRate => _t('مرتفع', 'High');
  String get highRateNote => _t(
    'المعدل المرتفع للنشاط البدني العالي أو الطقس الحار',
    'Higher rate for intense physical activity or hot weather',
  );
  String get dailyNeeds => _t('احتياجك اليومي', 'Your daily needs');
  String get setAsDailyGoal => _t('تعيين كهدف يومي', 'Set as daily goal');
  String get waterGoalUpdated =>
      _t('تم تحديث هدف شرب الماء', 'Water goal updated');

  // ── Notifications ──
  String get notifications => _t('الإشعارات', 'Notifications');
  String get waterReminders => _t('تذكير شرب الماء', 'Water reminders');
  String get waterRemindersDesc => _t(
    'خلال اليوم، أو ليلاً وقت الصيام',
    'Through the day, or at night while fasting',
  );
  String get notificationsPermissionDenied =>
      _t('لم يتم منح إذن الإشعارات', 'Notification permission denied');
  String get waterFormula => _t(
    'المعادلة: الوزن (كجم) × المعدل (مل/كجم) = الاحتياج اليومي',
    'Formula: Weight (kg) x rate (ml/kg) = daily needs',
  );

  // ── Macro Calculator ──
  String get male => _t('ذكر', 'Male');
  String get female => _t('أنثى', 'Female');
  String get weightField => _t('الوزن', 'Weight');
  String get heightField => _t('الطول', 'Height');
  String get ageField => _t('العمر', 'Age');
  String get leanBodyMass => _t('الكتلة العضلية الصافية', 'Lean body mass');
  String get bmrFormula => _t('معادلة BMR', 'BMR formula');
  String get mifflinAccuracy =>
      _t('الأدق لعامة الناس', 'Most accurate for general population');
  String get katchAccuracy => _t(
    'الأدق للرياضيين (تحتاج نسبة الدهون)',
    'Most accurate for athletes (needs body fat %)',
  );
  String get activityLevel => _t('مستوى النشاط', 'Activity level');
  List<String> get activityLabels => _t(
    'خامل (مكتبي),نشاط خفيف (1-3 أيام),نشاط متوسط (3-5 أيام),نشاط عالي (6-7 أيام),نشاط مكثف (تمرين + عمل بدني)',
    'Sedentary (desk job),Light activity (1-3 days),Moderate activity (3-5 days),High activity (6-7 days),Intense activity (training + physical work)',
  ).split(',');
  Map<String, String> get goalLabels => {
    'aggressive': _t('تنشيف قوي', 'Aggressive cut'),
    'cut': _t('خسارة دهون', 'Fat loss'),
    'maintain': _t('ثبات', 'Maintain'),
    'lean': _t('بناء عضل', 'Lean bulk'),
  };
  String get proteinPerKg => _t('البروتين (جم/كجم)', 'Protein (g/kg)');
  List<String> get proteinLabels => _t(
    'خامل (0.8-1.0),نشط (1.4-1.8),بناء عضل (1.6-2.2),تنشيف (2.0-2.4)',
    'Sedentary (0.8-1.0),Active (1.4-1.8),Muscle building (1.6-2.2),Cutting (2.0-2.4)',
  ).split(',');
  String get fatPerKg => _t('الدهون (جم/كجم)', 'Fats (g/kg)');
  List<String> get fatLabels => _t(
    'تنشيف (0.7),خسارة دهون (0.85),متوازن (1.0),بناء عضل (1.2)',
    'Cutting (0.7),Fat loss (0.85),Balanced (1.0),Muscle building (1.2)',
  ).split(',');
  String get carbsNote => _t(
    'الكاربوهيدرات = باقي السعرات بعد البروتين والدهون',
    'Carbs = remaining calories after protein and fats',
  );

  String get targetCalories => _t('السعرات المستهدفة', 'Target calories');
  String get caloriesPerDay => _t('سعرة في اليوم', 'kcal a day');
  String get setAsDailyTargets =>
      _t('تعيين كأهداف يومية', 'Set as daily targets');
  String get macroTargetsUpdated =>
      _t('تم تحديث أهداف الماكروز', 'Macro targets updated');

  // ── BMI Calculator ──
  String get bmiTitle => _t('حاسبة كتلة الجسم BMI', 'BMI calculator');
  String get bodyMassIndex => _t('مؤشر كتلة الجسم', 'Body mass index');
  String get categories => _t('التصنيفات', 'Categories');
  String get underweight => _t('نقص في الوزن', 'Underweight');
  String get normalWeight => _t('وزن طبيعي', 'Normal weight');
  String get overweight => _t('وزن زائد', 'Overweight');
  String get obese => _t('سمنة', 'Obese');
  String get bmiDisclaimer => _t(
    'مؤشر كتلة الجسم لا يأخذ بعين الاعتبار الكتلة العضلية أو توزيع الدهون. يُنصح باستشارة طبيب مختص قبل اتخاذ أي قرارات صحية.',
    'BMI does not account for muscle mass or fat distribution. Consult a healthcare professional before making health decisions.',
  );
  String get bmiSource => _t(
    'المصدر: منظمة الصحة العالمية (WHO) — تصنيف مؤشر كتلة الجسم',
    'Source: World Health Organization (WHO) — BMI Classification',
  );
  String get sources => _t('المصادر العلمية', 'Scientific sources');
  String get medicalDisclaimer => _t(
    'هذه الأداة للأغراض التعليمية فقط وليست بديلاً عن الاستشارة الطبية. يُنصح بمراجعة طبيب مختص قبل اتخاذ أي قرارات صحية بناءً على هذه النتائج.',
    'This tool is for educational purposes only and is not a substitute for medical advice. Consult a healthcare professional before making health decisions based on these results.',
  );
  String get cm => _t('سم', 'cm');
  String get yearUnit => _t('سنة', 'years');

  // ── 1RM Calculator ──
  String get oneRmTitle => _t('حاسبة أقصى رفعة 1RM', '1RM calculator');
  String get liftedWeight => _t('الوزن المرفوع', 'Lifted weight');
  String get repsCount => _t('عدد التكرارات (1-12)', 'Reps (1-12)');
  String get estimatedMax => _t('أقصى رفعة مقدّرة', 'Estimated 1RM');
  String get formulaBreakdown => _t('تفصيل المعادلات', 'Formula breakdown');
  String get percentageTable =>
      _t('جدول الأوزان حسب النسبة', 'Percentage weight table');
  String get rep => _t('تكرار', 'rep');
  String get oneRmDisclaimer => _t(
    'هذا تقدير فقط. لا تحاول رفع الوزن الأقصى بدون إحماء كافي ومساعد. الدقة تقل عند أكثر من 10 تكرارات.',
    'This is an estimate only. Do not attempt max lifts without proper warm-up and a spotter. Accuracy decreases above 10 reps.',
  );

  // ── Ideal Weight Calculator ──
  String get idealWeightTitle =>
      _t('حاسبة الوزن المثالي', 'Ideal weight calculator');
  String get estimatedIdealWeight =>
      _t('الوزن المثالي المقدّر', 'Estimated ideal weight');
  String get healthyRange =>
      _t('النطاق الصحي (BMI 18.5-24.9)', 'Healthy range (BMI 18.5-24.9)');
  String get wristCircumference =>
      _t('محيط المعصم (اختياري)', 'Wrist circumference (optional)');
  String get wristHint => _t(
    'محيط المعصم لتحديد حجم الهيكل العظمي وتعديل النتيجة',
    'Wrist circumference to determine frame size and adjust results',
  );
  String frameAdjusted(String size) =>
      _t('معدّل لهيكل $size', 'Adjusted for $size frame');
  Map<String, String> get frameSizeLabels => {
    'small': _t('صغير', 'Small'),
    'medium': _t('متوسط', 'Medium'),
    'large': _t('كبير', 'Large'),
  };
  String get idealWeightDisclaimer => _t(
    'الوزن المثالي يختلف حسب الكتلة العضلية وتركيب الجسم والجينات. هذه المعادلات مرجع عام وليست هدف ثابت. يُنصح باستشارة طبيب مختص قبل اتخاذ أي قرارات صحية.',
    'Ideal weight varies by muscle mass, body composition, and genetics. These formulas are general references, not fixed targets. Consult a healthcare professional before making health decisions.',
  );
  String get idealWeightSources => _t(
    '• Devine BJ (1974) — معادلة Devine للوزن المثالي\n• Robinson JD et al. (1983) — معادلة Robinson\n• Miller DR et al. (1983) — معادلة Miller\n• Hamwi GJ (1964) — معادلة Hamwi\n• منظمة الصحة العالمية (WHO) — نطاق BMI الصحي 18.5-24.9',
    '• Devine BJ (1974) — Devine ideal body weight formula\n• Robinson JD et al. (1983) — Robinson formula\n• Miller DR et al. (1983) — Miller formula\n• Hamwi GJ (1964) — Hamwi formula\n• World Health Organization (WHO) — Healthy BMI range 18.5-24.9',
  );

  // ── Body Fat Calculator ──
  String get bodyFatTitle => _t('حاسبة نسبة الدهون', 'Body fat calculator');
  String get estimatedBodyFat =>
      _t('نسبة الدهون المقدّرة', 'Estimated body fat');
  String get neckCircumference => _t('محيط الرقبة', 'Neck circumference');
  String get waistCircumference => _t('محيط الخصر', 'Waist circumference');
  String get hipCircumference => _t('محيط الأرداف', 'Hip circumference');
  String get essentialFat => _t('دهون أساسية', 'Essential fat');
  String get athlete => _t('رياضي', 'Athlete');
  String get athleteFemale => _t('رياضية', 'Athlete');
  String get fitnessCategory => _t('لياقة', 'Fitness');
  String get averageCategory => _t('متوسط', 'Average');
  String get obeseCategory => _t('سمنة', 'Obese');
  String get neckMeasure =>
      _t('قس تحت تفاحة آدم مباشرة', 'Measure just below the Adam\'s apple');
  String get waistMeasureMale =>
      _t('قس عند مستوى السرة', 'Measure at navel level');
  String get waistMeasureFemale =>
      _t('قس عند أضيق نقطة', 'Measure at the narrowest point');
  String get hipMeasure =>
      _t('قس عند أعرض نقطة', 'Measure at the widest point');
  String get measurementTip => _t(
    'شد الشريط بشكل مستوي بدون ضغط على الجلد. قس في الصباح قبل الأكل للحصول على أدق نتيجة.',
    'Keep the tape level without pressing into skin. Measure in the morning before eating for best accuracy.',
  );
  String get bodyFatDisclaimer => _t(
    'هذا تقدير بهامش خطأ ±3-4%. للدقة العالية، يُنصح بعمل فحص DEXA. يُنصح باستشارة طبيب مختص قبل اتخاذ أي قرارات صحية.',
    'This is an estimate with ±3-4% error margin. For high accuracy, a DEXA scan is recommended. Consult a healthcare professional before making health decisions.',
  );
  String get bodyFatSources => _t(
    '• Hodgdon JA, Beckett MB (1984) — معادلة البحرية الأمريكية لنسبة الدهون\n• Naval Health Research Center, San Diego\n• American Council on Exercise (ACE) — تصنيفات نسبة الدهون',
    '• Hodgdon JA, Beckett MB (1984) — U.S. Navy body fat formula\n• Naval Health Research Center, San Diego\n• American Council on Exercise (ACE) — Body fat categories',
  );

  // ── Language ──
  String get language => _t('اللغة', 'Language');
  String get arabic => _t('العربية', 'Arabic');

  // ── Measurement body parts for guide ──
  String get neck => _t('الرقبة', 'Neck');

  // ── Tutorial ──
  String get tutorialSkip => _t('تخطّي', 'Skip');
  String get tutorialNext => _t('التالي', 'Next');
  String get tutorialDone => _t('تمام', 'Got it');
  String get tutorialReplayTitle => _t('إعادة عرض الشرح', 'Replay tutorial');
  String get tutorialReplayConfirmSnack => _t(
    'سيظهر الشرح من جديد عند فتح كل شاشة',
    'The tour shows again as you open each screen',
  );

  // Habits tab

  // Fitness tab
  String get tutorialFitnessOpenTitle =>
      _t('أسبوع تمرينك', 'Your week of training');
  String get tutorialFitnessOpenBody => _t(
    'ابدأ من هنا. في كل جولة ترى ما رفعته في المرة الماضية.',
    'Start here. Every set shows what you lifted last time.',
  );

  // Water tab
  String get tutorialWaterLogTitle => _t('سجّل الماء بسرعة', 'Log water fast');
  String get tutorialWaterLogBody => _t(
    'اضغط على زجاجة لإضافة كمية الماء فوراً',
    'Tap a bottle to instantly add water',
  );
  String get tutorialWaterGoalTitle =>
      _t('حدّد هدفك اليومي', 'Set your daily goal');
  String get tutorialWaterGoalBody => _t(
    'اضبط كمية الماء المطلوبة كل يوم من هنا',
    'Adjust your daily water target here',
  );

  // Tools tab
  String get tutorialToolsCalculatorsTitle =>
      _t('حاسبات جاهزة', 'Built-in calculators');
  String get tutorialToolsCalculatorsBody => _t(
    '6 حاسبات تساعدك: الماء، الماكروز، BMI، 1RM، نسبة الدهون، والوزن المثالي',
    '6 calculators to help you: water, macros, BMI, 1RM, body fat, and ideal weight',
  );
  String get tutorialToolsHealthTitle =>
      _t('مزامنة Apple Health', 'Apple Health sync');
  String get tutorialToolsHealthBody => _t(
    'فعّل المزامنة لاستيراد وزنك وخطواتك تلقائياً',
    'Enable to auto-import your weight and steps',
  );
  String get tutorialToolsBackupTitle =>
      _t('احفظ بياناتك', 'Back up your data');
  String get tutorialToolsBackupBody => _t(
    'صدّر نسخة احتياطية حتى لا تفقد تقدّمك أبداً',
    'Export a backup so you never lose your progress',
  );

  // ── Profile ──
  String get profileTitle => _t('الملف الشخصي', 'Profile');
  String get setupProfile => _t('إعداد الملف الشخصي', 'Set up your profile');
  String get welcomeTitle => _t('قليل عنك', 'A little about you');
  String get welcomeSubtitle => _t(
    'تُستخدم في الحاسبات وتبقى على جهازك',
    'Used by the calculators, and kept on this phone',
  );
  String get profileName => _t('الاسم', 'Name');
  String get profileAge => _t('العمر', 'Age');
  String get profileHeight => _t('الطول (سم)', 'Height (cm)');
  String get profileWeight => _t('الوزن (كجم)', 'Weight (kg)');
  String get start => _t('ابدأ', 'Start');
  String get skip => _t('تخطي', 'Skip');
  String get profileSaved => _t('تم حفظ الملف الشخصي', 'Profile saved');
  String get profileYears => _t('سنة', 'years');
  String get profileCm => _t('سم', 'cm');
  String get profileKg => _t('كجم', 'kg');
  String get gender => _t('الجنس', 'Gender');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
