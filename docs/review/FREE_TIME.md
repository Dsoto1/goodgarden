# Free time around the valley

Built on 24 December 2026 from the owner's notes after a play session, on top of `6c6b323`. On `main` since 25 December.

## The room games finish in the room

A finished game says so, tells back what the child did, and the big button leads **Back to the room**. The scrapbook is a small picture in the corner now, for whoever wants it. **Another one!** starts a new round.

Every game has three rounds, and each one asks a little more:

| Game | First | Second | Third |
| --- | --- | --- | --- |
| Pack a basket | one of each | a number for each kind | bigger numbers |
| Find the pairs | 3 pairs | 4 | 6 |
| Who is hiding? | 3 of 6 places | 4 of 8 | 5 of 12 |
| Follow the trail | golden lights | numbers 1 to 8 | count by twos, fives or tens |
| Ring the bells | 3 bells | a song of 5 | a song of 4 that hides |

A child at the older level starts one round further, and so does anyone who has played that room before. The mills, the quiet prayer corners and the sewing are the same for everyone.

![The river game: lights, numbers, counting by twos](free-time/rounds.jpg)

## What the child sews is really there

Seven rooms have a sewing table: quilt, scarf, flag, pocket, blanket, pillow and bookmark. The page shows the thing itself, and each touch colours one part of it at once. The same drawing makes the object in the valley, so the two always match.

- It stands in its own room afterwards.
- The quilt and the pillow also lie on the child's own bed. The flag flies by the harbour.
- **Change the colors** opens the piece as it is now. New colours reach the bed at once.
- The scrapbook shows the child's piece, not a fixed picture.

![On the table, finished, and on the bed](free-time/sewing.jpg)

![The scarf in the Wool Cottage and the flag by the harbour](free-time/flag.jpg)

`scripts/ui/needlework.gd` holds the seven patterns, for the page and for the valley. `scripts/world/sewn_thing.gd` puts one anywhere: `SewnThing.place(parent, number, where, width)`. Each is one surface with under 6,000 corners.

## The guide bird has a name

**Backpack → My pets → My guide bird.** Name it (with pictures or letters), choose one of six kinds of feathers, and a scarf. It changes in mid-air, and the line at the start of the way says "Follow Pebble!". A name the child typed is shown but never read aloud. The bird never takes a pet's place at the child's side.

![Choosing its looks, and the bird on its way](free-time/bird.jpg)

## Any day of the year, for grown-ups

**On the title page: Whose garden is it? → Try any day…** or **For grown-ups → Settings → Try any day or season**. Both are behind the grown-ups' question.

Choose one of the 18 chapters, then a day, then morning (the letter is waiting) or evening (the work is done). A **trial garden** opens with all the days before it done. It takes along the child's look, settings and bird. The child's own garden is not touched. The trial garden keeps its own place in the list, so you can go on with it later, and choosing another day replaces it.

![The chapters and the days](free-time/picker.jpg)

`scripts/trial_garden.gd` lives through the days on paper, with the same rules as the game. All 252 days take about 0.2 seconds (measured in the container).

## No more hearts in the scrapbook

The favourite is gone from pages and pictures. Pause shows the newest picture. A favourite in an older save does no harm.

## Checks

`tests/free_time.gd`: every round of every game can be finished; six parts to touch on each sewing table; new colours reach the bed; the bird's name stays private; all 252 mornings have fresh work and all 252 evenings are done; the child's garden file is the same, letter for letter, before and after a trial.

## To try on a real tablet

1. Does a child of 5 see that **Another one!** is a new, harder round?
2. Are the small parts of the pocket and the scarf easy to touch?
3. Does the child notice the quilt on the bed without being told?

The growth of the lessons through the year is a separate question: [Ages and levels](../design/AGES.md).
