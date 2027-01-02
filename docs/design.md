# Design

One question at a time, asked by a friend. Dibs, a lime jerboa, asks, does it with you, and never complains.

- **Signature:** the pet. He acts in the same tap as the answer. He is never sad or hungry, there are no coins, and he can be made small or turned off. Quran and prayer have their own place, without him. Nothing he says judges a body or a weight.
- **Colour:** each part of the day is a world with its own flat colour: water blue, food orange, move pink, calm sand, done lime, fasting wine, and night for lists. Flat means flat: no gradients, glow, blobs or borders.
- **Type:** Zain for both languages, 400, 700 and 800. It is a small face, so text starts at 17. One line or number leads each screen and is far larger than the rest. Arabic gets more line height and no letter spacing.
- **Shape:** cards and sheets 40, buttons 26 to 28. Rows that belong together are separate shapes 3 apart, 8 on the inner corners and 26 on the outer ones. Tap targets of at least 44.
- **Objects:** drawn in `lib/art`, never emoji or stock photos. A recipe keeps its drawn dish until a person adds photos of their own.
- **Exercises:** a drawn athlete, never a video or a photo. The finger moves the lift, and the muscles it trains are lit, strongest first.
- **Programs:** the name of the one in use is a pill on top of Workout. It opens all of them as cards with their week, and a tap on a card changes to it, with Undo.
- **The card to share:** the day, what was lifted and how long it took, in one world. People choose the colour, the picture, the size and what it says. Words are never put over their photo.
- **Numbers:** a wheel for counts, a ruler for weights. Both start where last time ended.
- **Charts:** one story per screen, said as a sentence first. Columns start at zero, a weight is a hill with a real scale, and touching it reads the day. Each story has its world.
- **Words:** short, friendly and plain. No exclamation marks, no emoji, no hype.
- **Logging:** one tap, then a message with Undo. Nothing asks "are you sure" when it can be taken back.
- **Celebrating:** once, when the last habit of the day is done. The joy is about what was done, so the cards are the day itself. No points, no confetti.
- **His place:** a home under the dune that fills with what you did. Things are only added, never lost after a day off.
- **Telling him:** the sentence fills the screen. The words that count turn into the colour of their part of the day and drop under his feet as the real thing, each with its own Undo. What was not understood is said, not guessed. What AI wrote says so.
- **Coach:** a visit. Their pet, in saffron, brings the letter to yours, and it goes over once answered. Nothing they suggest changes before it is accepted. What they see is the top of the screen that sets it. No scores, and no order of best to worst.
- **Your parts:** tiles in the colour of their part, lit when shown. What is off is gone from every screen, never greyed out, and comes back as it was.
- **Tabs:** only those of the shown parts, with the + at the end, under the thumb.
- **Widgets and lock screen:** the same flat worlds, one question and one tap. He is there when there is room.
- **Sound:** short, soft and low, on what was logged or finished, never on moving around alone except the quiet tap of a tab. None with prayer or Quran.
- **Settings:** each says in one line how it is set now. A change that replaces data shows both sides first.
- **Motion:** springs for what the finger moves, 200 to 400 ms for the rest. With reduced motion everything jumps to its end.

Shared parts are in `lib/widgets/ui.dart`, `dock.dart` and `wheel.dart`, worlds in `lib/utils/world.dart`, text styles in `lib/utils/app_theme.dart`.

## The brand

- The name is Dibs, دبس in Arabic. People may still call their pet something else.
- The symbol is the Ears: his face in one colour, with the eyes as holes. Dark on lime, or lime on near black. No outline, shadow or gradient, and never a second colour.
- Opening: about a second. He opens his eyes, glances, his ears spring up, he hops, and the app opens from the middle. Nothing waits for it longer than the app needs itself, and nobody sees it with reduced motion.
- App Store pictures: one question, one world, him doing it, and the answer to tap. Numbers in them are ones the app itself has.
