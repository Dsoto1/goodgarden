# UI / UX

## Principle
The world is the child's main menu. Do not expose Math / Reading / Science / Bible as the primary navigation.

## Exploration HUD
Keep minimal:
- contextual interaction prompt
- subtle current Invitation/Journal access
- Map access after unlocked
- optional accessibility/help control

Avoid persistent quest clutter, minimap overload, currencies, XP bars, streaks, and notification badges.

The corner note, letter and guide bird share the first unfinished step. The note pairs one picture with its action and place. Tap it to open the letter again and call the bird. When the letter is waiting at the child's feet, the big action button is enough. While a task is active, walking past a different activity leaves it quiet. A pause reveals its action and a direct tap always works. Keep the objects, people and discoveries in the world even when their direction arrows are hidden.

## Camera Modes
- Exploration: elevated three-quarter third-person, controlled follow.
- Conversation: gentle contextual framing.
- Activity: close-up work surface.
- Chapel/Atrium: intimate tabletop/presentation framing.
- Calendar: `CalendarPanel`, from the page on the cottage's back wall, the backpack or the day in the corner. A road through the four seasons with the child on it, this week in full, next week faint, nothing beyond. Days gone by show what the child did, never what they didn't.
- Map: illustrated overhead view, after the concept art's "World Map (Fast Travel)". `MapPanel` renders the real valley from high above (a SubViewport sharing the world), warmed and edged like parchment, so it always matches the world. Each place in the valley has a picture card standing where it really is (tap to travel if visited, "?" if not). The wide view names only the places that have opened, and faintly the next one once its road is on the calendar. Landmarks have small badges (hold to hear their names), and a marker shows where the child is.

## Input
Design interaction abstraction for mouse, touch, keyboard/gamepad. Touch targets must be generous. Dragging should include snap tolerance and undo/reset where appropriate.

## Reading Support
Optional read-aloud, highlighted text, adjustable text size, reduced text density, repeat narration, and icon support without infantilizing older children.

The youngest players (5) are beginning readers, so nothing may depend on reading:

- Read-aloud starts off. Use pictures and visual clues for activities involving words. Families can enable a local voice in Settings.
- With reading on, hold a button briefly, rest the pointer on it or focus it with keys or a gamepad to hear its name (`SpokenButton`).
- Buttons carry a picture beside their words (`UiStyle.button(text, primary, icon)`; icons in `Icon.draw`): a tick for yes, an arrow back for "not yet", a speaker for "Hear it".
- The safe answer starts selected on every question (`ConfirmCard`), and leaving an activity or the game asks first.
- Story trays and book covers carry pictures. A child using a local voice can hear the action after pausing beside it.
- Small pieces can be picked up from a little around them (`DragPiece.MIN_TOUCH`), and a tap that wobbles doesn't move a piece.
- Lines for children stay short: one idea per sentence, about 20 words at most, everyday words (a Bible word such as "sheepfold" or "leaven" is explained the first time).
