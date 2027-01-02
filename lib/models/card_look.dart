import 'package:shared_preferences/shared_preferences.dart';
import '../utils/habit_icons.dart';
import '../utils/world.dart';

// The names of these three are stored: add, never rename.

/// What fills the middle of the card.
enum CardArt { muscles, lift, total, list, pet, photo }

/// The height of a card that is 360 wide: a story, a post or a square.
enum CardShape {
  story(640),
  post(450),
  square(360);

  final double height;
  const CardShape(this.height);
}

/// What can be left out.
enum CardPart { weight, time, sets, records, date }

/// The keys are those of `AppLocalizations.colorName`.
const cardWorlds = {7: World.done, ...habitWorlds, 8: World.night};

/// How somebody likes their card. It stays for the next workout.
class CardLook {
  final int color;
  final CardArt art;
  final CardShape shape;
  final Set<CardPart> hidden;

  const CardLook({
    this.color = 7,
    this.art = CardArt.muscles,
    this.shape = CardShape.story,
    this.hidden = const {},
  });

  static const _key = 'share_card';

  World get world => cardWorlds[color] ?? World.done;

  CardLook copyWith({
    int? color,
    CardArt? art,
    CardShape? shape,
    Set<CardPart>? hidden,
  }) => CardLook(
    color: color ?? this.color,
    art: art ?? this.art,
    shape: shape ?? this.shape,
    hidden: hidden ?? this.hidden,
  );

  static Future<CardLook> load() async {
    final saved = (await SharedPreferences.getInstance()).getStringList(_key);
    if (saved == null || saved.length < 3) return const CardLook();
    final art = CardArt.values.asNameMap()[saved[1]];
    return CardLook(
      color: int.tryParse(saved[0]) ?? 7,
      // A photo is of one workout only.
      art: art == null || art == CardArt.photo ? CardArt.muscles : art,
      shape: CardShape.values.asNameMap()[saved[2]] ?? CardShape.story,
      hidden: {
        for (final name in saved.skip(3)) ?CardPart.values.asNameMap()[name],
      },
    );
  }

  Future<void> save() async =>
      (await SharedPreferences.getInstance()).setStringList(_key, [
        '$color',
        art.name,
        shape.name,
        for (final part in hidden) part.name,
      ]);
}
