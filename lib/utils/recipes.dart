import '../models/recipe.dart';
import 'pantry.dart';
import 'world.dart';

/// The recipes that come with the app. Their values are added up from the
/// pantry like everybody's, so none are typed here.
List<Recipe> appRecipes({required bool arabic}) => [
  for (final (id, name, portions, minutes, ingredients, steps) in _recipes)
    Recipe(
      id: id,
      name: _in(name, arabic),
      portions: portions,
      minutes: minutes,
      ingredients: [
        for (final (key, amount, unit, name) in ingredients)
          pantryItem(key)?.take(amount, name: _in(name, arabic), unit: unit) ??
              // Spices: too little to count.
              Ingredient(name: _in(name, arabic), amount: amount, unit: unit),
      ],
      steps: [
        for (final (text, minutes, uses) in steps)
          RecipeStep(_in(text, arabic), minutes: minutes, uses: uses),
      ],
    ),
];

String _in((String, String) text, bool arabic) => arabic ? text.$1 : text.$2;

/// The colours a recipe fills its screens with.
World recipeWorld(Recipe recipe) => switch (recipe.id) {
  'shakshuka' || 'ful' => World.calm,
  'samboosa' || 'soup' => World.wine,
  'hammour' => World.night,
  _ => World.food,
};

const List<
  (
    String id,
    (String, String) name,
    int portions,
    int minutes,
    List<(String? key, double amount, String unit, (String, String) name)>,
    List<((String, String) text, int minutes, List<int> uses)>,
  )
>
_recipes = [
  (
    'kabsa',
    ('كبسة الجمعة', 'Friday kabsa'),
    4,
    60,
    [
      (
        'chicken',
        600,
        'g',
        ('دجاج بلا عظم، مقطّع', 'boneless chicken, in pieces'),
      ),
      ('rice', 400, 'g', ('أرز بسمتي', 'basmati rice')),
      ('onion', 2, '', ('بصل', 'onions')),
      ('tomato', 3, '', ('طماطم', 'tomatoes')),
      (null, 2, 'tbsp', ('بهارات كبسة', 'kabsa spice')),
      ('raisins', 40, 'g', ('زبيب', 'raisins')),
      ('oil', 2, 'tbsp', ('زيت', 'oil')),
    ],
    [
      (
        (
          'شوّح البصل في الزيت حتى يصبح ذهبيًا.',
          'Soften the onions in the oil until golden.',
        ),
        8,
        [2, 6],
      ),
      (
        (
          'أضف الدجاج والبهارات وقلّبه حتى يتلوّن من كل جهة.',
          'Add the chicken and the spice. Turn it until it has colour on every '
              'side.',
        ),
        10,
        [0, 4],
      ),
      (
        (
          'أضف الطماطم ولتر ماء. غطِّ القدر على نار هادئة.',
          'Add the tomatoes and a litre of water. Lid on, low heat.',
        ),
        25,
        [3],
      ),
      (
        (
          'أخرج الدجاج وضع الأرز المغسول في المرق. غطِّه على أهدأ نار.',
          'Lift the chicken out. Put the washed rice in the broth, lid on, '
              'lowest heat.',
        ),
        15,
        [1],
      ),
      (
        (
          'الأرز في الصحن، والدجاج فوقه، والزبيب على الوجه.',
          'Rice on the plate, chicken on top, raisins over it.',
        ),
        0,
        [5],
      ),
    ],
  ),
  (
    'shakshuka',
    ('شكشوكة لشخصين', 'Shakshuka for two'),
    2,
    20,
    [
      ('eggs', 4, '', ('بيض', 'eggs')),
      ('tomato', 4, '', ('طماطم ناضجة', 'ripe tomatoes')),
      ('onion', 1, '', ('بصلة', 'onion')),
      (null, 1, 'tsp', ('كمون', 'cumin')),
      ('oil', 1, 'tbsp', ('زيت زيتون', 'olive oil')),
      ('herbs', 10, 'g', ('بقدونس', 'parsley')),
    ],
    [
      (
        (
          'شوّح البصل مع الكمون في الزيت حتى يلين.',
          'Soften the onion and the cumin in the oil.',
        ),
        5,
        [2, 3, 4],
      ),
      (
        (
          'أضف الطماطم المقطّعة واتركها حتى تثخن.',
          'Add the chopped tomatoes and let them thicken.',
        ),
        8,
        [1],
      ),
      (
        (
          'افتح أربع حفر واكسر البيض فيها. غطِّ المقلاة.',
          'Make four hollows, crack the eggs in, and put the lid on.',
        ),
        5,
        [0],
      ),
      (('انثر البقدونس وكُلها ساخنة.', 'Parsley over it. Eat it hot.'), 0, [5]),
    ],
  ),
  (
    'samboosa',
    ('سمبوسة دجاج بالفرن', 'Baked chicken samboosa'),
    6,
    45,
    [
      ('sheets', 18, '', ('ورق سمبوسة', 'samboosa sheets')),
      ('chicken', 400, 'g', ('دجاج مفروم', 'minced chicken')),
      ('onion', 2, '', ('بصل', 'onions')),
      (null, 1, 'tsp', ('فلفل أسود', 'black pepper')),
      ('herbs', 20, 'g', ('كزبرة', 'coriander')),
      ('oil', 3, 'tbsp', ('زيت للدهن', 'oil, for brushing')),
    ],
    [
      (
        (
          'اطبخ الدجاج مع البصل والفلفل حتى يجف، ثم اتركه يبرد.',
          'Cook the chicken with the onion and pepper until dry. Let it cool.',
        ),
        12,
        [1, 2, 3],
      ),
      (
        (
          'أضف الكزبرة. ملعقة على كل ورقة ثم لفّها مثلثًا.',
          'Stir in the coriander. One spoon on each sheet, fold into a '
              'triangle.',
        ),
        0,
        [4, 0],
      ),
      (
        (
          'ادهنها بالزيت واخبزها على حرارة 200° حتى تتحمر.',
          'Brush with oil and bake at 200° until golden.',
        ),
        18,
        [5],
      ),
    ],
  ),
  (
    'jareesh',
    ('جريش بالبصل', 'Jareesh with onions'),
    6,
    90,
    [
      ('wheat', 400, 'g', ('قمح مجروش', 'crushed wheat')),
      ('yoghurt', 500, 'g', ('زبادي', 'yoghurt')),
      ('onion', 4, '', ('بصل', 'onions')),
      (null, 1, 'tsp', ('كمون', 'cumin')),
      ('oil', 3, 'tbsp', ('سمن', 'ghee')),
    ],
    [
      (
        (
          'اغسل القمح واتركه يغلي بهدوء في لترين من الماء مع التحريك.',
          'Rinse the wheat and simmer it in two litres of water. Stir now and '
              'then.',
        ),
        60,
        [0],
      ),
      (
        (
          'أضف الزبادي والكمون على أهدأ نار.',
          'Stir in the yoghurt and the cumin. Lowest heat.',
        ),
        15,
        [1, 3],
      ),
      (
        (
          'اقلِ البصل في السمن حتى يصبح بنيًا داكنًا.',
          'Fry the onions in the ghee until dark brown.',
        ),
        15,
        [2, 4],
      ),
      (
        (
          'البصل على الوجه، ويُقدَّم طريًا.',
          'Onions over the top, and serve it loose.',
        ),
        0,
        [],
      ),
    ],
  ),
  (
    'ful',
    ('فول حجازي', 'Hijazi ful'),
    3,
    15,
    [
      ('tin', 2, '', ('علب فول', 'tins of fava beans')),
      ('tomato', 1, '', ('طماطم', 'tomato')),
      ('onion', 1, '', ('بصلة صغيرة', 'small onion')),
      ('lemon', 1, '', ('ليمونة', 'lemon')),
      ('oil', 2, 'tbsp', ('زيت زيتون', 'olive oil')),
      ('bread', 3, '', ('أرغفة خبز', 'loaves of bread')),
    ],
    [
      (
        (
          'سخّن الفول مع قليل من مائه واهرس نصفه.',
          'Warm the beans with a little of their water and crush half of them.',
        ),
        8,
        [0],
      ),
      (
        (
          'قطّع الطماطم والبصل ناعمًا جدًا.',
          'Chop the tomato and the onion very small.',
        ),
        0,
        [1, 2],
      ),
      (
        (
          'الليمون والزيت والطماطم والبصل على الوجه، والخبز بجانبه.',
          'Lemon, oil, tomato and onion on top. Bread beside it.',
        ),
        0,
        [3, 4, 5],
      ),
    ],
  ),
  (
    'hammour',
    ('هامور مشوي', 'Grilled hammour'),
    2,
    30,
    [
      ('fish', 500, 'g', ('شرائح هامور', 'hammour fillets')),
      ('lemon', 1, '', ('ليمونة', 'lemon')),
      ('herbs', 15, 'g', ('كزبرة', 'coriander')),
      (null, 1, 'tsp', ('كركم', 'turmeric')),
      ('oil', 2, 'tbsp', ('زيت زيتون', 'olive oil')),
    ],
    [
      (
        (
          'ادهن السمك بالزيت والكركم ونصف الليمونة، واتركه قليلًا.',
          'Rub the fish with oil, turmeric and half the lemon. Let it rest.',
        ),
        10,
        [0, 4, 3, 1],
      ),
      (
        (
          'اشوِه على نار عالية واقلبه مرة واحدة.',
          'Grill on high heat and turn it once.',
        ),
        12,
        [],
      ),
      (
        (
          'بقية الليمون والكزبرة على الوجه.',
          'The rest of the lemon and the coriander on top.',
        ),
        0,
        [2],
      ),
    ],
  ),
  (
    'fattoush',
    ('فتوش مقرمش', 'Crisp fattoush'),
    3,
    15,
    [
      ('bread', 2, '', ('أرغفة خبز', 'loaves of bread')),
      ('tomato', 3, '', ('طماطم', 'tomatoes')),
      ('herbs', 60, 'g', ('نعناع وبقدونس', 'mint and parsley')),
      ('lemon', 1, '', ('ليمونة', 'lemon')),
      (null, 1, 'tbsp', ('سماق', 'sumac')),
      ('oil', 3, 'tbsp', ('زيت زيتون', 'olive oil')),
    ],
    [
      (
        (
          'قطّع الخبز وحمّصه حتى يقرمش.',
          'Tear the bread and toast it until crisp.',
        ),
        8,
        [0],
      ),
      (
        (
          'قطّع الطماطم والأعشاب قطعًا كبيرة.',
          'Chop the tomatoes and the herbs large.',
        ),
        0,
        [1, 2],
      ),
      (
        (
          'الليمون والسماق والزيت، والخبز في آخر لحظة.',
          'Lemon, sumac and oil, then the bread at the very end.',
        ),
        0,
        [3, 4, 5],
      ),
    ],
  ),
  (
    'soup',
    ('شوربة عدس للإفطار', 'Iftar lentil soup'),
    4,
    35,
    [
      ('lentils', 250, 'g', ('عدس أحمر', 'red lentils')),
      ('onion', 1, '', ('بصلة', 'onion')),
      ('carrot', 1, '', ('جزرة', 'carrot')),
      (null, 1, 'tsp', ('كمون', 'cumin')),
      ('oil', 1, 'tbsp', ('زيت زيتون', 'olive oil')),
      ('lemon', 1, '', ('ليمونة', 'lemon')),
    ],
    [
      (
        (
          'شوّح البصل والجزر في الزيت.',
          'Soften the onion and the carrot in the oil.',
        ),
        6,
        [1, 2, 4],
      ),
      (
        (
          'أضف العدس والكمون ولترًا ونصف اللتر من الماء.',
          'Add the lentils, the cumin and a litre and a half of water.',
        ),
        25,
        [0, 3],
      ),
      (
        (
          'اخلطها حتى تنعم، والليمون على المائدة.',
          'Blend it smooth. Lemon at the table.',
        ),
        0,
        [5],
      ),
    ],
  ),
];
