# Design

Refit is a private daily log on your phone: exact, physical and calm. It borrows from the gym scoreboard and the training notebook, not from fitness marketing.

- **Signature:** the day line on Today. The day is one track with a lime mark for now, drinks above it, food below, a fast as a band. It mirrors in Arabic. Use it nowhere else.
- **Colour:** neutral graphite surfaces and one accent, `#CDFF00`, for the main action, what is done, and now. Blue is always water, orange is always food. Red, amber and green only carry meaning.
- **Type:** IBM Plex Sans Arabic for both languages, 400 to 600, never below 12. Figures are large, their units small and quiet.
- **Layout:** 4 px grid, cards with a 16 radius, controls 10 to 12, tap targets of at least 44.
- **Words:** sentence case, short labels, no exclamation marks, no emoji, no hype. Say what happened and what to do next.
- **Icons:** Material outlined, one size, in the colour of the text beside them.
- **Motion:** 150 to 300 ms ease-out, only to explain a change. Nothing loops.

Shared parts are in `lib/widgets/ui.dart`, colours and text styles in `lib/utils/app_theme.dart`.

References (principles only): the unslop passes, Impeccable and taste-skill for restraint and defaults, libraries.dev for motion.
