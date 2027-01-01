import 'dishes.dart';

final _drawings = [
  for (final (words, drawing) in const [
    ('معمول|maamoul', 'maamoul'),
    ('شكشوك|shakshuka', 'shakshuka'),
    ('شوربه|soup', 'soup'),
    ('جريش|هريس|مرقوق|jareesh|harees|margoog', 'jareesh'),
    ('سمبوس|كبه |samb|samosa|kibbeh', 'samboosa'),
    ('فتوش|تبول|سلط|fattoush|tabbouleh|salad', 'fattoush'),
    ('موز|banana', 'banana'),
    ('تمر|date', 'dates'),
    ('شاورما|ساندوي|shawarma|sandwich|wrap|burger|برجر', 'shawarma'),
    ('فول|\\bful\\b|foul', 'ful'),
    ('حمص|متبل|hummus|mutabbal', 'hummus'),
    ('بيضه|بيضتان|^بيض|egg|omelet', 'eggs'),
    ('زبادي|لبنه|yogh?urt|labneh', 'yoghurt'),
    ('لبن|حليب|laban|milk\$', 'laban'),
    ('تونه|tuna', 'tin'),
    ('قهوه|شاي|coffee|tea\\b|latte', 'cup'),
    (
      'كبس|مندي|برياني|مقلوب|مجبوس|رز|kabsa|mandi|biryani|maqluba|'
          'machboos|rice',
      'kabsa',
    ),
    ('سمك|هامور|fish|hammour|salmon', 'hammour'),
    ('دجاج|طاووق|chicken|tawook', 'chicken'),
    ('خبز|مناقيش|bread|pita|manakish|toast', 'bread'),
  ])
    (RegExp(words), drawing),
];

/// The drawing closest to a food with this [name]. A pot stands for the rest.
String foodArt(String name) {
  final text = normalizeArabic(name);
  for (final (words, drawing) in _drawings) {
    if (words.hasMatch(text)) return drawing;
  }
  return 'pot';
}
