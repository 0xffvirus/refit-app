part of 'exercises.dart';

// How to stand, the way out and the way back. Lifts that are done the same
// way share theirs.

const _freeSquat = [
  (
    'القدمان بعرض الكتف والأصابع للخارج قليلًا',
    'Feet shoulder width, toes slightly out',
  ),
  ('اجلس للخلف والصدر مرفوع', 'Sit back with your chest up'),
  ('ادفع الأرض بكامل القدم', 'Push the floor away with the whole foot'),
];
const _frontSquat = [
  ('البار على الكتف والكوع مرتفع', 'Bar on your shoulders, elbows high'),
  ('انزل مستقيمًا والصدر مرفوع', 'Straight down, chest tall'),
  ('اصعد والكوع مرتفع كما كان', 'Stand up, elbows still high'),
];
const _gobletSquat = [
  ('الوزن ملاصق للصدر', 'Hold the weight against your chest'),
  (
    'انزل بين ركبتيك والكوع للداخل',
    'Sit between your knees, elbows inside them',
  ),
  ('قف والصدر مرفوع', 'Stand up with a tall chest'),
];
const _smithSquat = [
  ('القدمان أمام البار قليلًا', 'Feet a little ahead of the bar'),
  ('انزل حتى يستوي الفخذ', 'Lower until the thighs are level'),
  ('ادفع دون أن تقفل الركبة', 'Push up without locking the knees'),
];
const _pauseSquat = [
  ('خذ نفسًا وشدّ البطن', 'Take a breath and brace'),
  ('انزل وتوقف ثانيتين في الأسفل', 'Go down and stop for two seconds'),
  ('اصعد بقوة دون ارتداد', 'Drive up without a bounce'),
];
const _boxSquat = [
  ('الصندوق خلفك والقدمان واسعتان', 'Box behind you, feet wide'),
  ('اجلس عليه بهدوء دون أن ترتخي', 'Sit on it gently, stay tight'),
  ('اندفع للأعلى دون تأرجح', 'Drive up without rocking'),
];
const _beltSquat = [
  ('الحزام على الورك والجسم مستقيم', 'Belt on your hips, body upright'),
  ('انزل والركبة في اتجاه الأصابع', 'Lower with the knees over your toes'),
  ('ادفع بكامل القدم', 'Push through the whole foot'),
];
const _overheadSquat = [
  ('قبضة واسعة والذراع ممدودة فوق الرأس', 'Wide grip, arms locked overhead'),
  ('انزل والبار فوق منتصف القدم', 'Go down, bar over the middle of your feet'),
  ('اصعد وأنت تدفع البار للأعلى', 'Stand up while you push the bar up'),
];
const _zercherSquat = [
  (
    'البار في ثنية الكوع وقريب من الجسم',
    'Bar in the crook of your elbows, close to you',
  ),
  (
    'انزل حتى يقترب الكوع من الفخذ',
    'Lower until the elbows come near the thighs',
  ),
  ('اصعد والصدر مرفوع', 'Stand up with your chest high'),
];
const _hackSquat = [
  ('الظهر ملاصق للمسند', 'Back flat on the pad'),
  ('انزل ببطء حتى يستوي الفخذ', 'Lower slowly until the thighs are level'),
  (
    'ادفع بكامل القدم ولا تقفل الركبة',
    'Push with the whole foot, do not lock the knees',
  ),
];
const _sissySquat = [
  (
    'أمسك بشيء ثابت وارتفع على أصابعك',
    'Hold something steady and rise on your toes',
  ),
  ('الركبة للأمام والجسم خط واحد', 'Knees forward, body in one line'),
  ('ارجع بقوة أمامية الفخذ', 'Come back with the front of your thighs'),
];
const _pistolSquat = [
  (
    'قف على قدم والأخرى ممدودة أمامك',
    'Stand on one foot, the other straight ahead',
  ),
  ('انزل ببطء والكعب على الأرض', 'Go down slowly, heel on the floor'),
  ('ادفع بكامل القدم', 'Push up with the whole foot'),
];
const _sumoSquat = [
  ('وقفة واسعة والأصابع للخارج', 'Wide stance, toes out'),
  ('انزل والركبة في اتجاه الأصابع', 'Lower with the knees over your toes'),
  ('اعصر الأرداف وأنت تصعد', 'Squeeze the glutes as you stand'),
];
const _wallSit = [
  ('الظهر كله ملاصق للجدار', 'Your whole back against the wall'),
  ('الفخذ مستوٍ، وتنفّس', 'Thighs level, and breathe'),
  ('اصعد ببطء بيديك على الجدار', 'Slide up slowly, hands on the wall'),
];
const _squatJump = [
  ('القدمان بعرض الكتف', 'Feet shoulder width'),
  ('انزل قليلًا ثم اقفز لأعلى ما تستطيع', 'Dip, then jump as high as you can'),
  ('اهبط بلطف والركبة مثنية', 'Land softly with bent knees'),
];
const _boxJump = [
  ('قف على بعد خطوة قصيرة من الصندوق', 'Stand a short step from the box'),
  ('اقفز واهبط بكامل القدم فوقه', 'Jump and land on it with the whole foot'),
  ('قف ثم انزل خطوة خطوة', 'Stand up, then step down'),
];
const _lungeBar = [
  ('البار ثابت والبطن مشدود', 'Bar steady, stomach tight'),
  (
    'خطوة واسعة والركبة الخلفية قريبة من الأرض',
    'A long step, back knee just above the floor',
  ),
  ('ادفع بكعب القدم الأمامية', 'Push back through the front heel'),
];
const _lungeWalk = [
  ('قف مستقيمًا وانظر أمامك', 'Stand tall and look ahead'),
  ('خطوة واسعة وانزل بشكل مستقيم', 'A long step, then straight down'),
  (
    'ادفع بالقدم الأمامية وأكمل للخطوة التالية',
    'Push with the front foot into the next step',
  ),
];
const _lungeBack = [
  ('قف مستقيمًا والقدمان بعرض الورك', 'Stand tall, feet hip width'),
  (
    'خطوة للخلف حتى تقترب الركبة من الأرض',
    'Step back until the knee is near the floor',
  ),
  ('ادفع بكعب القدم الأمامية', 'Push through the front heel'),
];
const _curtsyLunge = [
  ('القدمان بعرض الورك', 'Feet hip width'),
  ('خطوة للخلف خلف الساق الأخرى', 'Step back and behind the other leg'),
  ('ارجع بقوة الأرداف', 'Come back with your glutes'),
];
const _splitSquat = [
  ('معظم الوزن على القدم الأمامية', 'Most of the weight on the front foot'),
  (
    'انزل مستقيمًا والركبة الخلفية للأسفل',
    'Straight down, back knee to the floor',
  ),
  ('ادفع بكعب القدم الأمامية', 'Push through the front heel'),
];
const _jumpLunge = [
  ('ابدأ من وضع الطعن', 'Start in a lunge'),
  ('اقفز وبدّل الساقين في الهواء', 'Jump and change legs in the air'),
  ('اهبط بلطف وانزل مباشرة', 'Land softly and go straight down'),
];
const _sideLunge = [
  ('القدمان متوازيتان', 'Feet parallel'),
  (
    'اجلس على جانب والساق الأخرى ممدودة',
    'Sit to one side, the other leg straight',
  ),
  ('ادفع بكامل القدم لترجع', 'Push back with the whole foot'),
];
const _stepUp = [
  ('القدم كلها فوق الصندوق', 'The whole foot on the box'),
  ('اصعد بقوة الساق العليا', 'Rise with the leg on the box'),
  ('انزل ببطء دون أن تسقط', 'Come down slowly, do not drop'),
];
const _deadlift2 = [
  ('الظهر مستقيم والوزن قريب من الساق', 'Flat back, weight close to your legs'),
  ('ادفع الأرض وقف باستقامة', 'Push the floor away and stand tall'),
  ('أنزله قريبًا من ساقيك', 'Lower it close to your legs'),
];
const _trapDeadlift = [
  (
    'قف في منتصف البار وامسك المقابض',
    'Stand in the middle and take the handles',
  ),
  ('ادفع الأرض والصدر مرفوع', 'Push the floor away, chest up'),
  ('أنزله بالورك والركبة معًا', 'Lower with hips and knees together'),
];
const _sumoDeadlift = [
  ('وقفة واسعة واليدان بين الركبتين', 'Wide stance, hands between your knees'),
  ('افتح الركبتين وادفع الأرض', 'Spread the knees and push the floor away'),
  ('أنزل البار مستقيمًا', 'Lower the bar straight down'),
];
const _rackPull = [
  ('البار عند الركبة والظهر مستقيم', 'Bar at the knees, flat back'),
  ('ادفع الورك للأمام', 'Push your hips forward'),
  ('أنزله بتحكم على الحوامل', 'Lower it onto the rack with control'),
];
const _highPull = [
  ('الظهر مستقيم والبار قريب', 'Flat back, bar close'),
  ('قف بسرعة واسحب الكوع للأعلى', 'Stand up fast and pull the elbows high'),
  ('أنزله قريبًا من جسمك', 'Lower it close to your body'),
];
const _hinge = [
  ('ثنية خفيفة في الركبة والوزن قريب', 'Knees soft, weight close to your legs'),
  ('ادفع الورك للخلف والظهر مستقيم', 'Push your hips back, back flat'),
  ('قف بقوة الأرداف', 'Stand up with your glutes'),
];
const _hingeOne = [
  ('قف على ساق وثنية خفيفة في الركبة', 'Stand on one leg, knee soft'),
  (
    'انحنِ والساق الخلفية في خط الظهر',
    'Bend over, back leg in line with your back',
  ),
  ('قف والورك مستوٍ', 'Stand up with level hips'),
];
const _goodMorning = [
  ('البار على أعلى الظهر والركبة مرتخية', 'Bar on your upper back, knees soft'),
  ('ادفع الورك للخلف والظهر مستقيم', 'Push your hips back, back flat'),
  ('قف بقوة الأرداف', 'Stand up with your glutes'),
];
const _pullThrough = [
  (
    'الكيبل خلفك والحبل بين الساقين',
    'Cable behind you, rope between your legs',
  ),
  ('ادفع الورك للأمام وقف', 'Push your hips forward and stand'),
  ('ارجع بالورك للخلف ببطء', 'Let the hips go back slowly'),
];
const _swing = [
  (
    'الورك للخلف والكيتل بل بين الساقين',
    'Hips back, kettlebell between your legs',
  ),
  ('ادفع الورك بقوة والذراع مرتخية', 'Snap the hips, arms loose'),
  ('دعه يرجع بين ساقيك', 'Let it fall back between your legs'),
];
const _bridge = [
  ('الكعب قريب من الأرداف', 'Heels close to your glutes'),
  ('ارفع الورك حتى يستقيم مع الركبة', 'Lift the hips in line with the knees'),
  ('انزل ببطء دون أن ترتاح', 'Lower slowly, do not rest'),
];
const _frogPump = [
  ('باطن القدمين متلاصق والركبة للخارج', 'Soles together, knees out'),
  ('ارفع الورك واعصر الأرداف', 'Lift the hips and squeeze the glutes'),
  ('انزل قليلًا ثم كرر', 'Lower a little, then again'),
];
const _hipThrust = [
  ('أعلى الظهر على المقعد والذقن للأسفل', 'Upper back on the bench, chin down'),
  (
    'ادفع الورك حتى يستوي مع الكتف',
    'Push the hips up, level with the shoulders',
  ),
  ('انزل ببطء', 'Lower slowly'),
];
const _nordicCurl = [
  ('الكعب مثبت والجسم خط واحد', 'Heels held, body in one line'),
  ('انزل للأمام بأبطأ ما تستطيع', 'Fall forward as slowly as you can'),
  ('ادفع بيديك وارجع', 'Push off with your hands and come back'),
];
const _gluteHam = [
  ('القدمان مثبتتان والركبة على المسند', 'Feet held, knees on the pad'),
  ('ارفع الجسم بخلفية الفخذ', 'Lift your body with the back of the thighs'),
  ('انزل ببطء والظهر مستقيم', 'Lower slowly, back straight'),
];
const _reverseHyper = [
  ('البطن على المقعد وامسك الحافة', 'Stomach on the bench, hold its edge'),
  ('ارفع الساقين حتى تستويا مع الظهر', 'Lift the legs in line with your back'),
  ('أنزلهما دون تأرجح', 'Lower them without a swing'),
];
const _backExtension = [
  ('المسند تحت عظمة الورك', 'The pad just below your hip bones'),
  (
    'ارتفع حتى يستقيم الجسم، لا أكثر',
    'Rise until the body is straight, no higher',
  ),
  ('انزل ببطء والظهر مستقيم', 'Lower slowly, back flat'),
];
const _machineBack = [
  ('الورك في آخر المقعد', 'Hips at the back of the seat'),
  ('ادفع المسند للخلف بأسفل الظهر', 'Push the pad back with your lower back'),
  ('ارجع للأمام ببطء', 'Come forward slowly'),
];
const _legPress2 = [
  ('أسفل الظهر ملاصق للمسند', 'Lower back stays on the pad'),
  ('الركبة في اتجاه الأصابع', 'Knees follow your toes'),
  ('ادفع ولا تقفل الركبة', 'Push back, do not lock the knees'),
];
const _legExtension = [
  (
    'الركبة عند طرف المقعد والمسند فوق القدم',
    'Knees at the edge, pad above the feet',
  ),
  ('مدّ الساق وتوقف لحظة', 'Straighten the legs and hold a moment'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _legCurl2 = [
  ('المسند فوق الكعب مباشرة', 'Pad just above the heels'),
  ('اسحب الكعب نحو الأرداف', 'Pull the heels towards your glutes'),
  ('ارجع ببطء', 'Let it back slowly'),
];
const _hipOpen = [
  ('الظهر على المسند', 'Back against the pad'),
  ('افتح الركبتين وتوقف لحظة', 'Open the knees and hold a moment'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _hipClose = [
  ('الظهر على المسند', 'Back against the pad'),
  ('اضغط الركبتين معًا', 'Press the knees together'),
  ('افتح ببطء', 'Open slowly'),
];
const _legSide = [
  ('قف مستقيمًا وامسك بشيء ثابت', 'Stand tall and hold something steady'),
  ('حرّك الساق والجسم ثابت', 'Move the leg, keep the body still'),
  ('ارجع ببطء دون تأرجح', 'Come back slowly, no swinging'),
];
const _bandWalk = [
  ('الشريط فوق الركبة وانزل قليلًا', 'Band above the knees, sit a little'),
  ('خطوة واسعة للجانب', 'A wide step to the side'),
  (
    'اتبعها بالقدم الأخرى والشريط مشدود',
    'Follow with the other foot, band tight',
  ),
];
const _clamshell = [
  ('على جانبك والركبتان مثنيتان', 'On your side, knees bent'),
  ('افتح الركبة العليا والقدمان معًا', 'Open the top knee, feet together'),
  ('أغلق ببطء والورك ثابت', 'Close slowly, hips still'),
];
const _fireHydrant = [
  (
    'اليدان تحت الكتف والركبة تحت الورك',
    'Hands under shoulders, knees under hips',
  ),
  ('ارفع الركبة للجانب والظهر ثابت', 'Lift the knee to the side, back still'),
  ('أنزلها ببطء', 'Lower it slowly'),
];
const _kickback = [
  ('البطن مشدود والظهر ثابت', 'Stomach tight, back still'),
  ('ادفع الكعب للخلف والأعلى', 'Push the heel back and up'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _calves = [
  ('مقدمة القدم على الحافة', 'The ball of your foot on the edge'),
  ('ارتفع لأعلى ما تستطيع ثم توقف لحظة', 'Rise as high as you can, then pause'),
  ('انزل ببطء حتى تشعر بالشد', 'Lower slowly until you feel a stretch'),
];
const _benchIncline = [
  ('المقعد بميل 30 درجة تقريبًا', 'Bench at about 30 degrees'),
  ('أنزل إلى أعلى الصدر', 'Lower to the upper chest'),
  ('ادفع للأعلى فوق الكتف', 'Press up, over the shoulders'),
];
const _benchBells = [
  (
    'القدمان ثابتتان ولوحا الكتف للخلف',
    'Feet flat, shoulder blades pulled back',
  ),
  ('أنزل الدمبل بجانب الصدر', 'Lower the dumbbells beside your chest'),
  ('ادفع حتى تمتد الذراع', 'Press until the arms are straight'),
];
const _benchSmith = [
  ('البار فوق أسفل الصدر', 'The bar over your lower chest'),
  ('أنزله ببطء حتى يلمس الصدر', 'Lower slowly to the chest'),
  ('ادفع والساعد عمودي', 'Press up, forearms upright'),
];
const _benchClose = [
  ('اليدان بعرض الكتف', 'Hands shoulder width'),
  ('أنزل والكوع قريب من الجسم', 'Lower with the elbows close to you'),
  ('ادفع بالترايسبس', 'Press up with the triceps'),
];
const _benchWide = [
  ('قبضة أوسع من الكتف بكف', 'Grip a hand wider than the shoulders'),
  ('أنزل ببطء إلى منتصف الصدر', 'Lower slowly to the middle of the chest'),
  ('ادفع ولوحا الكتف ثابتان', 'Press, shoulder blades stay back'),
];
const _benchFeetUp = [
  ('القدمان مرفوعتان والظهر ملاصق للمقعد', 'Feet up, back flat on the bench'),
  ('أنزل البار إلى أسفل الصدر', 'Lower to the lower chest'),
  ('ادفع دون أن يتحرك الورك', 'Press without moving the hips'),
];
const _benchDecline = [
  (
    'ثبّت القدمين قبل أن تحمل الوزن',
    'Lock your feet before you take the weight',
  ),
  ('أنزل إلى أسفل الصدر', 'Lower to the lower chest'),
  ('ادفع مستقيمًا للأعلى', 'Press straight up'),
];
const _floorPress = [
  ('الظهر على الأرض والركبة مثنية', 'Back on the floor, knees bent'),
  ('أنزل حتى يلمس العضد الأرض', 'Lower until the upper arms touch the floor'),
  ('توقف لحظة ثم ادفع', 'Stop a moment, then press'),
];
const _hexPress = [
  ('الدمبلان متلاصقان فوق الصدر', 'Dumbbells pressed together over the chest'),
  ('أنزلهما وأنت تضغطهما معًا', 'Lower while you squeeze them together'),
  ('ادفع ولا تدعهما يفترقان', 'Press up, never let them part'),
];
const _chestMachine = [
  ('المقابض بمستوى منتصف الصدر', 'Handles level with the middle of your chest'),
  ('ادفع ولوحا الكتف للخلف', 'Press, shoulder blades back'),
  ('ارجع ببطء حتى تشعر بالشد', 'Come back slowly until you feel a stretch'),
];
const _chestCable = [
  ('خطوة للأمام والبطن مشدود', 'One step ahead, stomach tight'),
  ('ادفع للأمام حتى تلتقي اليدان', 'Press forward until the hands meet'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _flyBells = [
  ('ثنية خفيفة وثابتة في الكوع', 'A slight bend in the elbows that stays'),
  ('افتح الذراعين حتى تشعر بالشد', 'Open the arms until you feel a stretch'),
  ('أغلقهما كأنك تحتضن شيئًا', 'Close them as if you hug something'),
];
const _flyClose = [
  ('ثنية خفيفة وثابتة في الكوع', 'A slight bend in the elbows that stays'),
  ('قرّب اليدين واعصر الصدر', 'Bring the hands together, squeeze the chest'),
  ('افتح ببطء', 'Open slowly'),
];
const _flyStraps = [
  ('الجسم خط واحد والذراع أمامك', 'Body in one line, arms in front'),
  ('افتح الذراعين وانزل للأمام', 'Open the arms and lean forward'),
  ('أغلقهما لترتفع', 'Close them to come up'),
];
const _pullover = [
  (
    'الوزن فوق الصدر وثنية خفيفة في الكوع',
    'Weight over your chest, elbows soft',
  ),
  (
    'أنزله خلف رأسك حتى تشعر بالشد',
    'Lower it behind your head until you feel a stretch',
  ),
  ('أرجعه بالقوس نفسه', 'Bring it back on the same arc'),
];
const _platePress = [
  ('اضغط القرص بين كفيك', 'Squeeze the plate between your palms'),
  ('ادفعه للأمام وأنت تضغط', 'Push it forward while you squeeze'),
  ('أرجعه ببطء إلى الصدر', 'Bring it back slowly to the chest'),
];
const _pushUpHigh = [
  ('اليدان على الحافة والجسم خط واحد', 'Hands on the edge, body in one line'),
  ('انزل حتى يقترب الصدر منها', 'Lower your chest to the edge'),
  ('ادفع حتى تمتد الذراع', 'Push until the arms are straight'),
];
const _pushUpLow = [
  ('القدمان مرفوعتان والبطن مشدود', 'Feet raised, stomach tight'),
  ('انزل والورك لا يهبط', 'Lower without letting the hips sag'),
  ('ادفع حتى تمتد الذراع', 'Push until the arms are straight'),
];
const _pushUpKnees = [
  (
    'الركبتان على الأرض والجسم خط واحد منهما',
    'Knees down, one line from them up',
  ),
  ('انزل والصدر قريب من الأرض', 'Chest close to the floor'),
  ('ادفع والورك في خط واحد', 'Push up, hips in line'),
];
const _pushUpClose = [
  ('اليدان متقاربتان تحت الصدر', 'Hands close together under your chest'),
  ('انزل والكوع قريب من الجسم', 'Lower, elbows close to you'),
  ('ادفع بالترايسبس', 'Push up with the triceps'),
];
const _pushUpRings = [
  ('الحلقتان ثابتتان بجانب الصدر', 'Rings steady beside the chest'),
  ('انزل ببطء دون أن تتحرك', 'Lower slowly, rings still'),
  ('ادفع ولفّ الكف للأمام', 'Push and turn the palms forward'),
];
const _pushUpClap = [
  ('ابدأ من أعلى الضغط', 'Start at the top of a push-up'),
  ('انزل بتحكم', 'Lower with control'),
  ('ادفع بقوة وصفّق ثم اهبط بلطف', 'Push hard, clap and land softly'),
];
const _pushUpOne = [
  ('القدمان واسعتان والبطن مشدود', 'Feet wide, stomach tight'),
  ('انزل ببطء والكوع قريب', 'Lower slowly, elbow close'),
  ('ادفع دون أن يدور الجسم', 'Push without letting the body turn'),
];
const _pikePushUp = [
  ('الورك مرتفع والجسم كحرف V مقلوب', 'Hips high, like an upside-down V'),
  ('أنزل الرأس أمام اليدين', 'Lower your head ahead of your hands'),
  ('ادفع الأرض بعيدًا', 'Push the floor away'),
];
const _handstandPushUp = [
  (
    'اليدان بعرض الكتف والكعب على الجدار',
    'Hands shoulder width, heels on the wall',
  ),
  ('أنزل الرأس ببطء نحو الأرض', 'Lower your head slowly to the floor'),
  ('ادفع حتى تمتد الذراع', 'Push until the arms are straight'),
];
const _handstand = [
  ('اليدان بعرض الكتف والأصابع مفتوحة', 'Hands shoulder width, fingers spread'),
  ('ادفع الأرض والجسم خط واحد', 'Push the floor away, body in one line'),
  ('أنزل قدمًا ثم الأخرى', 'Bring down one foot, then the other'),
];
const _burpee = [
  ('قف والقدمان بعرض الكتف', 'Stand with feet shoulder width'),
  ('انزل للضغط ثم اقفز عاليًا', 'Down to a push-up, then jump high'),
  ('اهبط بلطف وابدأ من جديد', 'Land softly and go again'),
];
const _dipChest = [
  ('الذراع ممدودة والصدر مائل للأمام', 'Arms straight, chest leaning forward'),
  ('انزل حتى يستوي العضد', 'Lower until the upper arms are level'),
  ('ادفع دون تأرجح', 'Push up without a swing'),
];
const _dipTriceps = [
  ('الجسم مستقيم والكوع للخلف', 'Body upright, elbows back'),
  ('انزل حتى يستوي العضد', 'Lower until the upper arms are level'),
  ('ادفع حتى تمتد الذراع', 'Push until the arms are straight'),
];
const _benchDip = [
  ('اليدان على الحافة والورك قريب منها', 'Hands on the edge, hips close to it'),
  (
    'انزل حتى يصل الكوع إلى 90 درجة',
    'Lower until the elbows are at 90 degrees',
  ),
  ('ادفع بكفيك', 'Push up through your palms'),
];
const _dipMachine = [
  ('الظهر على المسند والكتف للأسفل', 'Back on the pad, shoulders down'),
  ('ادفع المقابض للأسفل', 'Push the handles down'),
  ('ارجع ببطء', 'Let them rise slowly'),
];
const _shoulderBells = [
  (
    'الدمبل بمستوى الأذن والبطن مشدود',
    'Dumbbells at ear height, stomach tight',
  ),
  ('ادفع للأعلى دون أن يتقوس الظهر', 'Press up without arching your back'),
  ('أنزل ببطء إلى مستوى الأذن', 'Lower slowly to your ears'),
];
const _arnoldPress = [
  ('الدمبل أمام الكتف والكف نحوك', 'Dumbbells in front, palms to you'),
  ('ادفع وأنت تدير الكف للأمام', 'Press while you turn the palms out'),
  ('أنزل وأرجع الكف نحوك', 'Lower and turn them back'),
];
const _shoulderSeat = [
  ('الظهر على المسند والبطن مشدود', 'Back on the pad, stomach tight'),
  ('ادفع مستقيمًا فوق الرأس', 'Press straight up over your head'),
  ('أنزل ببطء إلى مستوى الذقن', 'Lower slowly to chin height'),
];
const _pushPress = [
  (
    'الوزن على الكتف والقدمان بعرض الورك',
    'Weight on the shoulders, feet hip width',
  ),
  ('انزل قليلًا ثم ادفع بساقيك', 'Dip a little, then drive with your legs'),
  ('استقبله على الكتف بركبة مرنة', 'Catch it on your shoulders, knees soft'),
];
const _landminePress = [
  ('طرف البار عند الكتف', 'The end of the bar at your shoulder'),
  ('ادفع للأمام والأعلى', 'Press forward and up'),
  ('أرجعه ببطء والبطن مشدود', 'Bring it back slowly, stomach tight'),
];
const _sideRaise = [
  ('ثنية خفيفة في الكوع', 'Elbows slightly bent'),
  ('ارفع إلى مستوى الكتف فقط', 'Lift to shoulder height, no higher'),
  ('أنزل أبطأ مما ترفع', 'Lower slower than you lift'),
];
const _sideMachine = [
  ('الكوع ملاصق للمسند', 'Elbows against the pads'),
  ('ارفع بالكوع إلى مستوى الكتف', 'Lift with the elbows to shoulder height'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _frontRaise = [
  ('الجسم ثابت والذراع شبه ممدودة', 'Body still, arms almost straight'),
  ('ارفع أمامك إلى مستوى الكتف', 'Lift in front to shoulder height'),
  ('أنزل ببطء دون تأرجح', 'Lower slowly, no swinging'),
];
const _overheadRaise = [
  ('أمسك القرص من جانبيه', 'Hold the plate by its sides'),
  ('ارفعه أمامك حتى فوق الرأس', 'Lift it in front of you, all the way up'),
  ('أنزله بالطريق نفسه', 'Lower it the same way'),
];
const _strapsRaise = [
  ('الجسم مائل للخلف وخط واحد', 'Lean back, body in one line'),
  ('ارفع الذراعين ممدودتين للأعلى', 'Lift the arms up, straight'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _aroundWorld = [
  ('قف ثابتًا والبطن مشدود', 'Stand still, stomach tight'),
  ('دائرة واسعة وبطيئة حتى فوق الرأس', 'A wide, slow circle up over your head'),
  ('ارجع بالطريق نفسه', 'Come back the same way'),
];
const _aroundBody = [
  ('قف ثابتًا والقدمان بعرض الورك', 'Stand still, feet hip width'),
  (
    'مرّر الوزن حول خصرك من يد إلى يد',
    'Pass the weight around your waist, hand to hand',
  ),
  ('الورك لا يتحرك', 'Keep the hips still'),
];
const _uprightRow = [
  ('القبضة بعرض الكتف', 'Grip shoulder width'),
  (
    'اسحب الكوع للأعلى حتى مستوى الكتف',
    'Lead with the elbows up to shoulder height',
  ),
  ('أنزل ببطء قريبًا من الجسم', 'Lower slowly, close to your body'),
];
const _pushdown2 = [
  ('الكوع ملاصق للجسم وثابت', 'Elbows by your sides and still'),
  ('ادفع حتى تمتد الذراع', 'Press until the arms are straight'),
  ('ارجع ببطء إلى مستوى الصدر', 'Come back slowly to the chest'),
];
const _overheadTriceps = [
  (
    'الكوع قريب من الرأس والبطن مشدود',
    'Elbows close to your head, stomach tight',
  ),
  ('مدّ الذراع للأعلى', 'Straighten the arms up'),
  ('أنزل خلف الرأس ببطء', 'Lower slowly behind your head'),
];
const _tricepsMachine = [
  ('العضد ثابت على المسند', 'Upper arms still on the pad'),
  ('مدّ الذراع حتى آخرها', 'Straighten the arms all the way'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _tricepsStraps = [
  ('الجسم خط واحد مائل للأمام', 'Body in one line, leaning forward'),
  ('مدّ الذراع وادفع نفسك للأعلى', 'Straighten the arms and push yourself up'),
  ('انزل والكوع ثابت', 'Lower with the elbows still'),
];
const _skullCrusher = [
  ('الوزن فوق الكتف والكوع ثابت', 'Weight over the shoulders, elbows still'),
  ('أنزله ببطء نحو الجبين', 'Lower it slowly to your forehead'),
  ('مدّ الذراع دون أن يفتح الكوع', 'Straighten the arms, elbows stay in'),
];
const _jmPress = [
  (
    'قبضة بعرض الكتف والبار فوق الصدر',
    'Shoulder-width grip, bar over the chest',
  ),
  ('أنزله نحو الذقن والكوع للأمام', 'Lower towards the chin, elbows forward'),
  ('ادفع بالترايسبس', 'Press up with the triceps'),
];
const _wideElbow = [
  (
    'الدمبل فوق الصدر والكف نحو القدمين',
    'Dumbbells over the chest, palms to your feet',
  ),
  ('افتح الكوع وأنزل نحو الصدر', 'Elbows out, lower to the chest'),
  ('مدّ الذراع للأعلى', 'Straighten the arms up'),
];
const _tricepsKick = [
  ('الظهر مستقيم والعضد ملاصق للجسم', 'Flat back, upper arm by your side'),
  ('مدّ الذراع للخلف حتى آخرها', 'Straighten the arm back all the way'),
  ('ارجع والكوع ثابت', 'Come back, elbow still'),
];
const _pullUpHelped = [
  ('القبضة أوسع قليلًا من الكتف', 'Grip a little wider than the shoulders'),
  (
    'اسحب الكوع للأسفل حتى يعلو ذقنك البار',
    'Drive the elbows down, chin over the bar',
  ),
  ('انزل ببطء حتى تمتد الذراع', 'Come down slowly to straight arms'),
];
const _chinUp = [
  ('الكف نحوك والقبضة بعرض الكتف', 'Palms to you, grip shoulder width'),
  ('اسحب حتى يعلو ذقنك البار', 'Pull until your chin is over the bar'),
  ('انزل ببطء حتى تمتد الذراع', 'Come down slowly to straight arms'),
];
const _negativePullUp = [
  ('ابدأ وذقنك فوق البار', 'Start with your chin over the bar'),
  ('انزل في أربع ثوانٍ أو أكثر', 'Take four seconds or more to come down'),
  ('اصعد على صندوق وابدأ من جديد', 'Step back up on a box'),
];
const _scapularPullUp = [
  ('تعلّق والذراع ممدودة', 'Hang with straight arms'),
  ('أنزل الكتف دون ثني الكوع', 'Pull the shoulders down, elbows straight'),
  ('ارجع ببطء', 'Let them rise slowly'),
];
const _kippingPullUp = [
  ('تأرجح من الكتف والبطن مشدود', 'Swing from the shoulders, stomach tight'),
  ('ادفع الورك للأعلى واسحب', 'Drive the hips up and pull'),
  ('ابتعد عن البار وابدأ التأرجح التالي', 'Push away into the next swing'),
];
const _sternumPullUp = [
  ('قبضة بعرض الكتف والصدر مرفوع', 'Shoulder-width grip, chest up'),
  ('مِل للخلف واسحب الصدر إلى البار', 'Lean back, bring your chest to the bar'),
  ('انزل ببطء حتى تمتد الذراع', 'Come down slowly to straight arms'),
];
const _muscleUp = [
  ('تعلّق بقبضة قوية', 'Hang with a strong grip'),
  (
    'اسحب بقوة إلى الصدر ثم مرّ فوق البار',
    'Pull hard to the chest, then over the bar',
  ),
  ('انزل بتحكم', 'Come down with control'),
];
const _deadHang = [
  ('قبضة كاملة بعرض الكتف', 'Full grip, shoulder width'),
  ('تعلّق والكتف ثابت، وتنفّس', 'Hang with steady shoulders, and breathe'),
  ('انزل بقدميك على الأرض', 'Put your feet down gently'),
];
const _frontLever = [
  ('تعلّق والذراع ممدودة', 'Hang with straight arms'),
  (
    'ارفع الجسم حتى يستوي، خطًا واحدًا',
    'Lift the body until it is level, one line',
  ),
  ('انزل ببطء', 'Come down slowly'),
];
const _pulldownClose = [
  ('ثبّت الفخذين تحت المسند', 'Thighs firm under the pads'),
  ('اسحب إلى أعلى الصدر والكوع قريب', 'Pull to the upper chest, elbows close'),
  ('أرجعه ببطء حتى تمتد الذراع', 'Let it rise slowly to straight arms'),
];
const _pulldownOne = [
  ('اجلس مستقيمًا وثبّت الفخذين', 'Sit tall, thighs firm under the pads'),
  ('اسحب الكوع نحو خصرك', 'Pull the elbow to your waist'),
  ('أرجعه ببطء', 'Let it rise slowly'),
];
const _pulldownBand = [
  ('الشريط مثبت فوقك جيدًا', 'The band tied firmly above you'),
  ('اسحب الكوع للأسفل حتى الصدر', 'Pull the elbows down to the chest'),
  ('ارجع ببطء', 'Let it rise slowly'),
];
const _straightArm = [
  ('الذراع شبه ممدودة والظهر مستقيم', 'Arms almost straight, back flat'),
  ('اسحب من الأعلى حتى الفخذ', 'Sweep down to your thighs'),
  ('ارجع ببطء حتى تشعر بالشد', 'Come back slowly until you feel a stretch'),
];
const _rowBells = [
  ('الظهر مستقيم والجسم مائل للأمام', 'Flat back, leaning forward'),
  ('اسحب الكوع نحو الورك', 'Pull the elbows towards your hips'),
  ('أنزل ببطء حتى تمتد الذراع', 'Lower slowly to straight arms'),
];
const _rowPendlay = [
  ('الظهر موازٍ للأرض والبار عليها', 'Back level, bar on the floor'),
  ('اسحب بقوة إلى أسفل الصدر', 'Pull hard to the lower chest'),
  ('أرجعه إلى الأرض كل مرة', 'Back to the floor every time'),
];
const _rowChest = [
  ('الصدر ملاصق للمسند', 'Chest stays on the pad'),
  ('اسحب الكوع للخلف واعصر الظهر', 'Pull the elbows back, squeeze your back'),
  ('أنزل ببطء حتى تمتد الذراع', 'Lower slowly to straight arms'),
];
const _rowOne = [
  ('الظهر مستقيم والورك مستوٍ', 'Flat back, level hips'),
  ('اسحب الكوع نحو الورك', 'Pull the elbow to your hip'),
  ('أنزل ببطء دون أن يدور الجسم', 'Lower slowly, do not turn the body'),
];
const _rowGorilla = [
  ('وقفة واسعة والوزنان على الأرض', 'Wide stance, both weights on the floor'),
  (
    'اسحب واحدًا وادفع الآخر في الأرض',
    'Pull one, press the other into the floor',
  ),
  ('أنزله وبدّل', 'Lower it and change sides'),
];
const _rowRenegade = [
  ('وضع الضغط والقدمان واسعتان', 'Push-up position, feet wide'),
  ('اسحب دمبلًا والورك ثابت', 'Pull one dumbbell, hips still'),
  ('أنزله وبدّل', 'Lower it and change sides'),
];
const _rowSeated = [
  ('الصدر مرفوع والركبة مثنية قليلًا', 'Chest up, knees slightly bent'),
  ('اسحب إلى البطن والكوع للخلف', 'Pull to your stomach, elbows back'),
  ('أرجعه ببطء دون أن ينحني الظهر', 'Let it out slowly, back stays flat'),
];
const _rowBody = [
  ('الجسم خط واحد من الرأس إلى الكعب', 'One line from head to heels'),
  ('اسحب الصدر نحو يديك', 'Pull your chest to your hands'),
  ('انزل ببطء', 'Lower slowly'),
];
const _rowSquat = [
  ('انزل في السكوات والذراع ممدودة', 'Sit in a squat, arms straight'),
  ('قف واسحب إلى البطن', 'Stand up and pull to your stomach'),
  ('ارجع إلى السكوات ببطء', 'Sit back down slowly'),
];
const _rearFly = [
  ('الظهر مستقيم وثنية خفيفة في الكوع', 'Flat back, elbows slightly bent'),
  ('افتح الذراعين حتى مستوى الكتف', 'Open the arms to shoulder height'),
  ('أنزل ببطء دون تأرجح', 'Lower slowly, no swinging'),
];
const _rearPull = [
  ('الذراع بمستوى الكتف', 'Arms at shoulder height'),
  ('افتح للخلف واعصر لوحي الكتف', 'Open back, squeeze the shoulder blades'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _facePull = [
  ('الكيبل بمستوى الوجه', 'Cable at face height'),
  (
    'اسحب الحبل نحو عينيك والكوع مرتفع',
    'Pull the rope to your eyes, elbows high',
  ),
  ('أرجعه ببطء', 'Let it out slowly'),
];
const _yRaise = [
  ('الإبهام للأعلى والكتف للأسفل', 'Thumbs up, shoulders down'),
  ('ارفع الذراعين على شكل حرف Y', 'Lift the arms into a Y'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _shrug = [
  ('الذراع مرتخية وممدودة', 'Arms long and loose'),
  (
    'ارفع الكتف نحو الأذن وتوقف لحظة',
    'Lift the shoulders to your ears and hold',
  ),
  ('أنزل ببطء ولا تدوّر الكتف', 'Lower slowly, do not roll them'),
];
const _jumpShrug = [
  ('الورك للخلف والبار عند الفخذ', 'Hips back, bar at your thighs'),
  ('اقفز وارفع الكتف والذراع ممدودة', 'Jump and shrug, arms straight'),
  ('اهبط بركبة مرنة', 'Land with soft knees'),
];
const _curl = [
  ('الكوع ثابت بجانب الجسم', 'Elbows still by your sides'),
  ('ارفع دون أن يتأرجح الجسم', 'Lift without swinging your body'),
  ('أنزل ببطء حتى تمتد الذراع', 'Lower slowly to straight arms'),
];
const _curl21 = [
  ('سبع من الأسفل إلى المنتصف', 'Seven from the bottom to halfway'),
  ('ثم سبع من المنتصف إلى الأعلى', 'Then seven from halfway to the top'),
  ('ثم سبع كاملة دون راحة', 'Then seven full ones, no rest'),
];
const _hammerCurl = [
  ('الكف نحو الجسم والكوع ثابت', 'Palms face in, elbows still'),
  ('ارفع والإبهام للأعلى', 'Lift with the thumbs up'),
  ('أنزل ببطء حتى تمتد الذراع', 'Lower slowly to straight arms'),
];
const _crossCurl = [
  ('الكف نحو الجسم', 'Palms face in'),
  ('ارفع نحو الكتف المقابل', 'Lift towards the opposite shoulder'),
  ('أنزل ببطء وبدّل', 'Lower slowly and change arms'),
];
const _overheadCurl = [
  ('الذراع مفتوحة بمستوى الكتف', 'Arms out at shoulder height'),
  ('اثنِ الكوع نحو الأذن', 'Curl your hands to your ears'),
  ('افتح ببطء والعضد ثابت', 'Open slowly, upper arms still'),
];
const _behindCurl = [
  ('الكيبل خلفك والذراع للخلف', 'Cable behind you, arm back'),
  ('ارفع والكوع خلف الجسم', 'Curl with the elbow behind you'),
  ('أنزل ببطء حتى تشعر بالشد', 'Lower slowly until you feel a stretch'),
];
const _strapsCurl = [
  ('الجسم خط واحد مائل للخلف', 'Body in one line, leaning back'),
  (
    'اثنِ الكوع وقرّب اليد من الجبين',
    'Bend the elbows, hands to your forehead',
  ),
  ('ارجع ببطء والكوع مرتفع', 'Come back slowly, elbows high'),
];
const _zottmanCurl = [
  ('ارفع والكف للأعلى', 'Lift with the palms up'),
  ('لفّ الكف للأسفل في القمة', 'Turn the palms down at the top'),
  ('أنزل ببطء والكف للأسفل', 'Lower slowly, palms down'),
];
const _waiterCurl = [
  ('احمل رأس الدمبل بكفيك', 'Hold one end of the dumbbell on your palms'),
  ('ارفع والكف مستوٍ طوال الطريق', 'Lift with the palms flat all the way'),
  ('أنزل ببطء والكوع ثابت', 'Lower slowly, elbows still'),
];
const _dragCurl = [
  ('البار ملاصق للجسم', 'Bar touching your body'),
  ('اسحبه للأعلى والكوع للخلف', 'Drag it up, elbows going back'),
  ('أنزله بالطريق نفسه', 'Lower it the same way'),
];
const _concentrationCurl = [
  ('العضد على باطن الفخذ', 'Upper arm against your inner thigh'),
  ('ارفع نحو الكتف وتوقف لحظة', 'Lift to the shoulder and hold a moment'),
  ('أنزل ببطء حتى تمتد الذراع', 'Lower slowly to a straight arm'),
];
const _inclineCurl = [
  ('الظهر على المسند والذراع متدلية', 'Back on the pad, arms hanging'),
  ('ارفع والعضد ثابت', 'Lift with the upper arms still'),
  ('أنزل ببطء حتى تشعر بالشد', 'Lower slowly until you feel a stretch'),
];
const _preacherCurl = [
  ('العضد كله على المسند', 'The whole upper arm on the pad'),
  ('ارفع حتى يقف الساعد', 'Lift until the forearm is upright'),
  (
    'أنزل ببطء ولا تقفل الكوع بقوة',
    'Lower slowly, do not snap the elbow straight',
  ),
];
const _spiderCurl = [
  ('الصدر على المسند والذراع متدلية', 'Chest on the pad, arms hanging'),
  ('ارفع والكوع ثابت', 'Lift with the elbows still'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _reverseCurl = [
  ('الكف للأسفل والمعصم مستقيم', 'Palms down, wrists straight'),
  ('ارفع والكوع ثابت', 'Lift with the elbows still'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _wristUp = [
  ('الساعد على الفخذ والكف للأعلى', 'Forearms on your thighs, palms up'),
  ('ارفع بالمعصم فقط', 'Lift with the wrists only'),
  ('أنزل ببطء حتى تشعر بالشد', 'Lower slowly until you feel a stretch'),
];
const _wristDown = [
  ('الساعد على الفخذ والكف للأسفل', 'Forearms on your thighs, palms down'),
  ('ارفع ظهر اليد نحوك', 'Lift the back of the hands to you'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _wristBehind = [
  ('البار خلفك والكف للخلف', 'Bar behind you, palms back'),
  ('ارفع بالمعصم فقط', 'Lift with the wrists only'),
  ('أنزل ببطء ودعه يتدحرج للأصابع', 'Lower slowly, let it roll to the fingers'),
];
const _wristRoller = [
  ('الذراع ممدودة أمامك', 'Arms straight in front'),
  (
    'لفّ الحبل بالمعصم حتى يرتفع الوزن',
    'Roll the wrists until the weight is up',
  ),
  ('أنزله بالطريقة نفسها ببطء', 'Unroll it slowly the same way'),
];
const _clean = [
  ('البار فوق القدم والظهر مستقيم', 'Bar over your feet, flat back'),
  ('قف بقوة ثم انزل تحت البار', 'Stand up hard, then drop under the bar'),
  ('قف والكوع مرتفع', 'Stand up, elbows high'),
];
const _cleanPull = [
  ('البار فوق القدم والظهر مستقيم', 'Bar over your feet, flat back'),
  (
    'قف بقوة وارفع الكتف والذراع ممدودة',
    'Stand up hard and shrug, arms straight',
  ),
  ('أنزله قريبًا من ساقيك', 'Lower it close to your legs'),
];
const _cleanPress = [
  ('البار فوق القدم والظهر مستقيم', 'Bar over your feet, flat back'),
  ('إلى الكتف ثم ادفع فوق الرأس', 'To the shoulders, then over your head'),
  ('أنزله إلى الكتف ثم الأرض', 'Down to the shoulders, then the floor'),
];
const _jerk = [
  ('انزل قليلًا والصدر مرفوع', 'A short dip, chest up'),
  (
    'ادفع بساقيك وانزل تحت البار بساقين متباعدتين',
    'Drive with the legs and split under the bar',
  ),
  (
    'القدم الأمامية ترجع أولًا ثم الخلفية',
    'Front foot back first, then the other',
  ),
];
const _pressUnder = [
  ('البار على الكتف بقبضة واسعة', 'Bar on your shoulders, wide grip'),
  ('ادفع نفسك تحته إلى السكوات', 'Push yourself under it into a squat'),
  ('قف والذراع ممدودة', 'Stand up with locked arms'),
];
const _snatch = [
  ('قبضة واسعة والظهر مستقيم', 'Wide grip, flat back'),
  (
    'قف بقوة ثم انزل تحت البار بذراع ممدودة',
    'Stand up hard, then drop under with locked arms',
  ),
  ('قف والبار فوق الرأس', 'Stand up, bar over your head'),
];
const _snatchOne = [
  ('الوزن بين القدمين والظهر مستقيم', 'Weight between your feet, flat back'),
  (
    'قف بقوة واسحبه قريبًا حتى فوق الرأس',
    'Stand up hard, pull it close and overhead',
  ),
  ('أنزله بتحكم', 'Bring it down with control'),
];
const _bellClean = [
  ('الورك للخلف والوزن بين الساقين', 'Hips back, weight between your legs'),
  ('ادفع الورك واستقبله على الساعد', 'Snap the hips, catch it on your forearm'),
  ('دعه يرجع بين ساقيك', 'Let it fall back between your legs'),
];
const _thruster = [
  ('الوزن على الكتف والكوع مرتفع', 'Weight on the shoulders, elbows up'),
  ('قف بقوة وادفع فوق الرأس', 'Stand up hard and press overhead'),
  ('أنزله إلى الكتف وانزل مباشرة', 'Back to the shoulders and straight down'),
];
const _wallBall = [
  (
    'الكرة عند الصدر وخطوة عن الجدار',
    'Ball at your chest, a step from the wall',
  ),
  ('قف بقوة وارمها عاليًا', 'Stand up hard and throw it high'),
  ('التقطها وانزل مباشرة', 'Catch it and go straight down'),
];
const _getUp = [
  ('الذراع ممدودة وعينك على الوزن', 'Arm locked, eyes on the weight'),
  (
    'إلى الكوع ثم اليد ثم الركبة ثم قف',
    'To the elbow, the hand, the knee, then stand',
  ),
  ('ارجع بالخطوات نفسها', 'Go back through the same steps'),
];
const _carry = [
  ('الكتف للخلف والبطن مشدود', 'Shoulders back, stomach tight'),
  ('خطوات قصيرة وثابتة، وعدّها', 'Short, steady steps, and count them'),
  (
    'أنزل الوزن بالركبة لا بالظهر',
    'Put it down with your knees, not your back',
  ),
];
const _carryOne = [
  ('الوزن في يد والجسم مستقيم', 'Weight in one hand, body upright'),
  (
    'امشِ دون أن تميل، وعدّ خطواتك',
    'Walk without leaning, and count your steps',
  ),
  ('بدّل اليد في الجولة التالية', 'Change hands for the next round'),
];
const _sledPush = [
  ('الذراع ثابتة والجسم مائل', 'Arms firm, body leaning in'),
  ('ادفع الأرض بخطوات قوية، وعدّها', 'Strong steps, and count them'),
  ('توقف تدريجيًا', 'Slow down step by step'),
];
const _sledPull = [
  ('اجلس للخلف والظهر مستقيم', 'Sit back, back flat'),
  ('اسحب الحبل بيد بعد يد', 'Pull the rope hand over hand'),
  ('ارجع خطوة وابدأ من جديد', 'Step back and start again'),
];
const _crunch = [
  (
    'أسفل الظهر على الأرض والذقن بعيد عن الصدر',
    'Lower back on the floor, chin off your chest',
  ),
  ('ارفع الكتف عن الأرض بالبطن', 'Lift the shoulders with your abs'),
  ('انزل ببطء ولا ترتح', 'Lower slowly, do not rest'),
];
const _crunchMachine = [
  ('الظهر على المسند وامسك المقابض', 'Back on the pad, hold the handles'),
  ('قرّب الصدر من الورك', 'Bring your chest to your hips'),
  ('ارجع ببطء', 'Come back slowly'),
];
const _crunchCable = [
  ('اركع والحبل بجانب الرأس', 'Kneel with the rope beside your head'),
  (
    'لفّ الصدر نحو الركبة والورك ثابت',
    'Curl your chest to your knees, hips still',
  ),
  ('اصعد ببطء', 'Rise slowly'),
];
const _crunchLow = [
  ('القدمان مثبتتان', 'Feet locked in'),
  ('ارفع الصدر نحو الركبة', 'Curl your chest to your knees'),
  ('انزل ببطء', 'Lower slowly'),
];
const _crunchReverse = [
  (
    'الركبة فوق الورك والذراع على الأرض',
    'Knees over your hips, arms on the floor',
  ),
  ('ارفع الورك نحو الصدر', 'Curl the hips towards your chest'),
  ('أنزلهما ببطء', 'Lower them slowly'),
];
const _crunchSide = [
  ('يد خلف الرأس والركبة مثنية', 'One hand behind your head, knees bent'),
  ('قرّب الكتف من الركبة المقابلة', 'Bring the shoulder to the opposite knee'),
  ('انزل ببطء ثم بدّل', 'Lower slowly, then change sides'),
];
const _bicycle = [
  ('الكتف مرفوع ويداك بجانب الرأس', 'Shoulders up, hands beside your head'),
  ('الكوع نحو الركبة المقابلة', 'Elbow to the opposite knee'),
  ('بدّل ببطء دون أن تشد رقبتك', 'Change slowly, do not pull your neck'),
];
const _sitUp = [
  ('القدمان على الأرض والركبة مثنية', 'Feet on the floor, knees bent'),
  ('اصعد حتى تجلس', 'Come all the way up'),
  ('انزل ببطء فقرة فقرة', 'Lower slowly, one bone at a time'),
];
const _vUp = [
  ('ممدد والذراع خلف الرأس', 'Lie long, arms behind your head'),
  ('ارفع الصدر والساقين معًا', 'Lift chest and legs together'),
  ('انزل ببطء ولا تلمس الأرض بكعبك', 'Lower slowly, heels off the floor'),
];
const _toeTouch = [
  ('الساقان للأعلى والذراع نحوهما', 'Legs up, arms towards them'),
  ('ارفع الكتف والمس أصابع قدمك', 'Lift the shoulders and reach for your toes'),
  ('انزل ببطء', 'Lower slowly'),
];
const _heelTaps = [
  ('الكتف مرفوع والركبة مثنية', 'Shoulders up, knees bent'),
  ('انحنِ للجانب والمس الكعب', 'Bend to the side and touch your heel'),
  ('بدّل الجانب والكتف مرفوع', 'Change sides, shoulders stay up'),
];
const _kicks = [
  ('أسفل الظهر ملاصق للأرض', 'Lower back pressed to the floor'),
  ('حركات صغيرة والساق ممدودة', 'Small moves with straight legs'),
  ('القدمان لا تلمسان الأرض', 'Feet never touch the floor'),
];
const _twist = [
  ('مِل للخلف والصدر مرفوع', 'Lean back, chest up'),
  ('لفّ الكتف لا اليدين فقط', 'Turn the shoulders, not only the hands'),
  (
    'مرّ بالمنتصف ببطء إلى الجانب الآخر',
    'Go slowly through the middle to the other side',
  ),
];
const _legRaise = [
  ('أسفل الظهر ملاصق للأرض', 'Lower back pressed to the floor'),
  ('ارفع الساقين حتى تقفا', 'Lift the legs until they are upright'),
  ('أنزلهما ببطء ولا تلمس الأرض', 'Lower slowly, do not touch the floor'),
];
const _hangingRaise = [
  ('تعلّق والكتف ثابت', 'Hang with steady shoulders'),
  ('ارفع بالبطن لا بالتأرجح', 'Lift with your abs, not a swing'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _toesToBar = [
  ('تعلّق والكتف مشدود', 'Hang with tight shoulders'),
  ('ارفع القدمين حتى تلمسا البار', 'Bring your feet up to the bar'),
  ('أنزل بتحكم دون تأرجح', 'Lower with control, no swinging'),
];
const _captainRaise = [
  ('الظهر على المسند والساعد ثابت', 'Back on the pad, forearms firm'),
  ('ارفع حتى يستوي الفخذ أو أعلى', 'Lift until the thighs are level or higher'),
  ('أنزل ببطء', 'Lower slowly'),
];
const _dragonFlag = [
  ('أمسك المقعد خلف رأسك', 'Hold the bench behind your head'),
  ('أنزل الجسم خطًا واحدًا ببطء', 'Lower the body slowly, in one line'),
  ('ارفعه دون أن ينثني الورك', 'Lift it without bending the hips'),
];
const _hollow = [
  (
    'أسفل الظهر ملاصق للأرض والذراع ممدودة',
    'Lower back pressed down, arms long',
  ),
  ('تأرجح كقطعة واحدة', 'Rock as one piece'),
  ('الكتف والقدم لا يلمسان الأرض', 'Shoulders and feet stay off the floor'),
];
const _lSit = [
  (
    'ادفع الكتف للأسفل والذراع ممدودة',
    'Push the shoulders down, arms straight',
  ),
  ('مدّ الساقين أمامك، وتنفّس', 'Straighten the legs ahead, and breathe'),
  ('أنزل القدمين بهدوء', 'Put your feet down gently'),
];
const _sidePlank = [
  ('الكوع تحت الكتف والقدمان معًا', 'Elbow under the shoulder, feet together'),
  (
    'ارفع الورك، خط مستقيم، وتنفّس',
    'Lift the hips, one straight line, and breathe',
  ),
  ('انزل بلطف وبدّل', 'Come down gently and change sides'),
];
const _reversePlank = [
  ('اليدان خلفك والساق ممدودة', 'Hands behind you, legs straight'),
  ('ارفع الورك حتى يستقيم الجسم', 'Lift the hips until the body is straight'),
  ('انزل بلطف', 'Come down gently'),
];
const _plankPushUp = [
  ('ابدأ على الكوع والبطن مشدود', 'Start on your elbows, stomach tight'),
  ('اصعد على يد ثم الأخرى', 'Up on one hand, then the other'),
  ('انزل على كوع ثم الآخر', 'Down on one elbow, then the other'),
];
const _shoulderTaps = [
  ('وضع الضغط والقدمان واسعتان', 'Push-up position, feet wide'),
  ('المس الكتف المقابل والورك ثابت', 'Touch the opposite shoulder, hips still'),
  ('أرجع اليد وبدّل', 'Put the hand back and change'),
];
const _spiderman = [
  ('وضع الضغط والجسم خط واحد', 'Push-up position, body in one line'),
  ('انزل وقرّب الركبة من الكوع', 'Lower and bring the knee to the elbow'),
  ('ادفع وأرجع الساق ثم بدّل', 'Push up, leg back, then change'),
];
const _climber = [
  ('اليدان تحت الكتف والورك منخفض', 'Hands under your shoulders, hips low'),
  ('اسحب الركبة نحو الصدر', 'Drive a knee to your chest'),
  ('بدّل بسرعة والورك ثابت', 'Change fast, hips still'),
];
const _bearCrawl = [
  ('الركبتان قريبتان من الأرض لا تلمسانها', 'Knees just off the floor'),
  ('اليد مع القدم المقابلة', 'Move a hand with the opposite foot'),
  ('خطوات صغيرة والظهر مستوٍ', 'Small steps, back flat'),
];
const _birdDog = [
  (
    'اليدان تحت الكتف والركبة تحت الورك',
    'Hands under shoulders, knees under hips',
  ),
  ('مدّ ذراعًا والساق المقابلة', 'Reach an arm and the opposite leg'),
  ('ارجع ببطء وبدّل', 'Come back slowly and change'),
];
const _deadBug = [
  ('الذراع للأعلى والركبة فوق الورك', 'Arms up, knees over your hips'),
  ('أنزل ذراعًا والساق المقابلة', 'Lower an arm and the opposite leg'),
  ('ارجع والظهر ملاصق للأرض', 'Come back, lower back still down'),
];
const _superman = [
  ('ممدد على بطنك والذراع أمامك', 'Lie on your stomach, arms ahead'),
  ('ارفع الصدر والساقين قليلًا وتوقف', 'Lift chest and legs a little and hold'),
  ('انزل ببطء', 'Lower slowly'),
];
const _downDog = [
  ('ابدأ من وضع الضغط', 'Start in a push-up position'),
  ('ارفع الورك وادفع الكعب نحو الأرض', 'Lift the hips, push the heels down'),
  ('ارجع ببطء، وتنفّس', 'Come back slowly, and breathe'),
];
const _strapsTuck = [
  (
    'القدمان في الحبال واليدان تحت الكتف',
    'Feet in the straps, hands under shoulders',
  ),
  ('اسحب الركبتين نحو الصدر', 'Pull the knees to your chest'),
  ('ارجع والورك لا يهبط', 'Go back without letting the hips sag'),
];
const _abWheel = [
  ('اركع والظهر مدوّر قليلًا', 'Kneel with your back slightly round'),
  (
    'تقدّم بقدر ما تستطيع دون أن يتقوس الظهر',
    'Roll out as far as your back stays flat',
  ),
  ('ارجع بالبطن', 'Pull back with your abs'),
];
const _sideBend = [
  ('قف مستقيمًا والقدمان بعرض الورك', 'Stand tall, feet hip width'),
  ('انحنِ للجانب لا للأمام', 'Bend to the side, not forward'),
  ('ارجع بقوة الخاصرة', 'Come up with the side of your waist'),
];
const _pallof = [
  ('الكيبل بجانبك واليدان على الصدر', 'Cable beside you, hands at your chest'),
  ('ادفع للأمام ولا تدع الجسم يدور', 'Press forward, do not let it turn you'),
  ('أرجع اليدين ببطء', 'Bring the hands back slowly'),
];
const _cableTwist = [
  (
    'قف بجانب الكيبل والذراع شبه ممدودة',
    'Stand beside the cable, arms almost straight',
  ),
  (
    'لفّ الكتف والورك معًا إلى الجهة الأخرى',
    'Turn shoulders and hips to the other side',
  ),
  ('ارجع ببطء', 'Come back slowly'),
];
const _landmineTwist = [
  (
    'طرف البار أمامك والذراع شبه ممدودة',
    'The end of the bar ahead, arms almost straight',
  ),
  ('قوس كبير من ورك إلى ورك', 'A big arc from hip to hip'),
  ('تحكم به ولا ترمه', 'Control it, do not throw it'),
];
const _torsoTwist = [
  ('اجلس مستقيمًا والصدر ثابت', 'Sit tall, chest still'),
  ('لفّ ببطء إلى الجانب', 'Turn slowly to one side'),
  ('ارجع بتحكم ثم بدّل', 'Come back with control, then change'),
];
const _neckUp = [
  ('الرأس خارج طرف المقعد', 'Head off the end of the bench'),
  ('قرّب الذقن من الصدر', 'Bring your chin to your chest'),
  ('أنزل ببطء وبمدى مريح', 'Lower slowly, only as far as is comfortable'),
];
const _neckBack = [
  (
    'على بطنك والرأس خارج طرف المقعد',
    'On your stomach, head off the end of the bench',
  ),
  ('ارفع الرأس حتى يستوي مع الظهر', 'Lift your head in line with your back'),
  ('أنزل ببطء وبمدى مريح', 'Lower slowly, only as far as is comfortable'),
];
const _slam = [
  ('الكرة فوق الرأس والجسم ممدود', 'Ball over your head, body long'),
  ('ارمها أرضًا بالبطن والذراعين', 'Slam it down with abs and arms'),
  ('ارفعها بساقيك', 'Pick it up with your legs'),
];
const _ropes = [
  ('اجلس قليلًا والبطن مشدود', 'Sit a little, stomach tight'),
  ('موجات سريعة بالتناوب', 'Fast waves, one arm after the other'),
  ('تنفّس ولا توقف الحبل', 'Breathe and keep the ropes moving'),
];
const _jack = [
  ('قف والذراع بجانبك', 'Stand with your arms by your sides'),
  ('اقفز وافتح الساقين والذراعين', 'Jump and open arms and legs'),
  ('ارجع واهبط بلطف', 'Jump back and land softly'),
];
const _skipRope = [
  ('الكوع قريب واللف من المعصم', 'Elbows close, turn from the wrists'),
  ('قفزات صغيرة على مقدمة القدم', 'Small jumps on the balls of your feet'),
  ('ركبة مرنة وإيقاع ثابت', 'Soft knees, steady rhythm'),
];
const _highKnees = [
  ('الجسم مستقيم والنظر للأمام', 'Stand tall, look ahead'),
  ('ارفع الركبة إلى مستوى الورك', 'Knees up to hip height'),
  ('اهبط بلطف على مقدمة القدم', 'Land softly on the ball of your foot'),
];
const _run = [
  ('ابدأ بخطوات سهلة لتسخن', 'Start easy to warm up'),
  ('خطوات قصيرة والكتف مرتخٍ', 'Short steps, loose shoulders'),
  ('خفف السرعة في الدقائق الأخيرة', 'Slow down for the last minutes'),
];
const _sprint = [
  ('سخّن جيدًا أولًا', 'Warm up well first'),
  ('انطلق بكامل قوتك والركبة عالية', 'Go all out, knees high'),
  ('توقف تدريجيًا وخذ راحتك', 'Slow down gradually and rest'),
];
const _walk = [
  ('الكتف مرتخٍ والنظر للأمام', 'Loose shoulders, look ahead'),
  ('خطوات سريعة والذراع تتحرك', 'Quick steps, arms swinging'),
  ('اهبط بالكعب أولًا', 'Land on your heel first'),
];
const _bike = [
  ('المقعد بارتفاع الورك', 'Saddle at hip height'),
  ('ركبة مثنية قليلًا في الأسفل', 'Knee slightly bent at the bottom'),
  ('ادفع واسحب بإيقاع ثابت', 'Push and pull at a steady pace'),
];
const _airBike = [
  ('المقعد بارتفاع الورك', 'Saddle at hip height'),
  ('ادفع بساقيك وذراعيك معًا', 'Work with legs and arms together'),
  ('خفف السرعة ولا تتوقف فجأة', 'Ease off, do not stop at once'),
];
const _recumbent = [
  ('الظهر على المسند', 'Back against the seat'),
  (
    'ركبة مثنية قليلًا عند آخر الدفع',
    'Knee slightly bent at the end of each push',
  ),
  ('إيقاع ثابت', 'Keep a steady pace'),
];
const _elliptical = [
  ('قف مستقيمًا والكعب على الدواسة', 'Stand tall, heels down'),
  ('ادفع بساقيك واسحب بذراعيك', 'Push with the legs, pull with the arms'),
  ('حركة ناعمة دون توقف', 'Smooth, without stops'),
];
const _rower = [
  (
    'الساق مثنية والذراع ممدودة والظهر مستقيم',
    'Legs bent, arms straight, back flat',
  ),
  ('ادفع بالساقين ثم مِل ثم اسحب', 'Push with the legs, lean back, then pull'),
  ('الذراع أولًا ثم الجسم ثم الركبة', 'Arms first, then body, then knees'),
];
const _skiErg = [
  ('الذراع فوق الرأس والقدمان بعرض الورك', 'Arms up, feet hip width'),
  ('اسحب للأسفل بالبطن والظهر', 'Pull down with your abs and back'),
  ('قف وارفع ذراعيك من جديد', 'Stand up and reach again'),
];
const _stairs = [
  ('قف مستقيمًا ولا تتكئ على المقابض', 'Stand tall, do not lean on the rails'),
  ('القدم كلها على الدرجة', 'The whole foot on the step'),
  ('إيقاع يمكنك الكلام معه', 'A pace you can still talk at'),
];
