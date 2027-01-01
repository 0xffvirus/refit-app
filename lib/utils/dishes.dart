import '../models/food_entry.dart';

/// Common dishes with rough values for one ordinary portion. These are
/// estimates, not lab values, and the app says so where it shows them.
const _dishes =
    <(String ar, String en, double kcal, double p, double c, double f)>[
      ('كبسة دجاج (صحن)', 'Chicken kabsa (plate)', 700, 38, 85, 22),
      ('كبسة لحم (صحن)', 'Lamb kabsa (plate)', 820, 38, 85, 36),
      ('مندي دجاج (صحن)', 'Chicken mandi (plate)', 720, 40, 88, 22),
      ('برياني دجاج (صحن)', 'Chicken biryani (plate)', 720, 34, 90, 24),
      ('مقلوبة دجاج (صحن)', 'Chicken maqluba (plate)', 680, 32, 80, 25),
      ('مجبوس دجاج (صحن)', 'Chicken machboos (plate)', 700, 37, 86, 22),
      ('جريش (صحن)', 'Jareesh (bowl)', 380, 14, 55, 12),
      ('هريس (صحن)', 'Harees (bowl)', 360, 20, 45, 11),
      ('مرقوق (صحن)', 'Margoog (bowl)', 480, 24, 62, 15),
      ('ملوخية بالدجاج ورز', 'Molokhia with chicken and rice', 600, 36, 70, 19),
      ('محشي (6 حبات)', 'Stuffed vegetables (6 pieces)', 330, 8, 50, 11),
      ('ورق عنب (6 حبات)', 'Stuffed vine leaves (6 pieces)', 210, 4, 28, 9),
      ('كشري (صحن متوسط)', 'Koshari (medium plate)', 700, 23, 125, 13),
      ('شوربة عدس (صحن)', 'Lentil soup (bowl)', 190, 11, 28, 4),
      ('فول مدمس بالزيت (صحن)', 'Ful medames with oil (bowl)', 330, 16, 38, 13),
      ('حمص (نصف كوب)', 'Hummus (half cup)', 210, 9, 18, 12),
      ('متبل (نصف كوب)', 'Mutabbal (half cup)', 150, 4, 10, 11),
      ('تبولة (كوب)', 'Tabbouleh (cup)', 190, 4, 18, 12),
      ('فتوش (صحن)', 'Fattoush (bowl)', 210, 4, 21, 13),
      ('فلافل (4 حبات)', 'Falafel (4 pieces)', 230, 9, 22, 12),
      ('ساندويتش فلافل', 'Falafel sandwich', 450, 14, 58, 18),
      ('شاورما دجاج', 'Chicken shawarma wrap', 520, 30, 46, 24),
      ('شاورما لحم', 'Beef shawarma wrap', 580, 28, 45, 32),
      ('شيش طاووق (سيخان)', 'Shish tawook (2 skewers)', 300, 44, 5, 11),
      ('كباب لحم (سيخان)', 'Lamb kebab (2 skewers)', 420, 32, 5, 30),
      (
        'صدر دجاج مشوي (150 غ)',
        'Grilled chicken breast (150 g)',
        250,
        46,
        0,
        5,
      ),
      ('سمك مشوي (150 غ)', 'Grilled fish (150 g)', 210, 36, 0, 7),
      ('شكشوكة ببيضتين', 'Shakshuka with 2 eggs', 280, 15, 15, 18),
      ('بيضة مسلوقة', 'Boiled egg', 75, 6, 1, 5),
      ('رز أبيض مطبوخ (كوب)', 'Cooked white rice (cup)', 205, 4, 45, 0),
      ('خبز عربي (رغيف متوسط)', 'Pita bread (medium)', 165, 6, 33, 1),
      ('خبز تميس (نصف رغيف)', 'Tamees bread (half)', 380, 12, 76, 3),
      ('سمبوسة لحم (حبتان)', 'Meat sambousek (2 pieces)', 260, 9, 24, 14),
      ('كبة مقلية (حبتان)', 'Fried kibbeh (2 pieces)', 290, 13, 22, 17),
      ('مطبق (قطعة)', 'Mutabbaq (piece)', 400, 17, 38, 20),
      ('مناقيش زعتر', "Za'atar manakish", 430, 10, 56, 19),
      ('لبنة (ملعقتان)', 'Labneh (2 tbsp)', 60, 3, 2, 5),
      ('لبن (كوب)', 'Laban (cup)', 100, 8, 11, 3),
      ('زبادي (كوب)', 'Plain yoghurt (cup)', 150, 9, 12, 8),
      ('تمر (3 حبات)', 'Dates (3 pieces)', 70, 1, 18, 0),
      ('موزة', 'Banana', 105, 1, 27, 0),
      ('تفاحة', 'Apple', 95, 0, 25, 0),
      ('كنافة (قطعة)', 'Kunafa (piece)', 420, 8, 52, 20),
      ('بسبوسة (قطعة)', 'Basbousa (piece)', 310, 5, 48, 11),
      ('لقيمات (5 حبات)', 'Luqaimat (5 pieces)', 280, 4, 44, 10),
      ('قهوة عربية (فنجان)', 'Arabic coffee (small cup)', 2, 0, 0, 0),
      ('شاي بالحليب والسكر', 'Milk tea with sugar', 110, 3, 16, 4),
    ];

List<Food> dishes({required bool arabic, String query = ''}) {
  final q = normalizeArabic(query);
  return [
    for (final (ar, en, kcal, p, c, f) in _dishes)
      if (normalizeArabic('$ar $en').contains(q))
        Food(
          name: arabic ? ar : en,
          calories: kcal,
          protein: p,
          carbs: c,
          fat: f,
        ),
  ];
}

/// Lower case, and without the letter variants people type interchangeably:
/// أ إ آ, ى, ة.
String normalizeArabic(String text) => text
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp('[\u064B-\u0652]'), '');

const _usual = {
  'breakfast': ['Ful medames', 'Boiled egg', 'Plain yoghurt'],
  'lunch': ['Chicken kabsa', 'Grilled fish', 'Lentil soup'],
  'dinner': ['Chicken shawarma', 'Shakshuka', 'Lentil soup'],
  'iftar': ['Dates', 'Lentil soup', 'Chicken kabsa'],
};

/// At least three foods to offer for [meal]: those eaten before, then dishes
/// that are common at that hour.
List<Food> withUsual(List<Food> known, String meal, {required bool arabic}) {
  final foods = [...known];
  for (final name in _usual[meal] ?? _usual['breakfast']!) {
    final dish = dishes(arabic: arabic, query: name).first;
    if (foods.length < 3 && foods.every((f) => f.name != dish.name)) {
      foods.add(dish);
    }
  }
  return foods;
}
