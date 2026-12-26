# Milestones: a finished unit

A grown-up puts lessons together into a unit. When a child has done all of them for the first time, there is one
small celebration, a ribbon and a keepsake. In preview, behind the same gate as the [orchard](ORCHARD_PROTOTYPE.md).

## What happens

1. The last lesson ends as every lesson does. **Nothing opens by itself.**
2. A small present waits at the edge of the screen, and on the orchard's card. It waits for good; it never blinks or counts.
3. Tapped, it opens the celebration: a neighbour (or the family), a few words about the work, what was done, a
   ribbon and a keepsake. "Done" leaves it at any moment.
4. "Put it in my room" stands the keepsake on the shelf over the bed. It can be taken down again.
5. The page in the scrapbook, *My ribbons*, opens the celebration again as often as a child likes. The trees where the
   work grew have a bow.

## What it never does

- It never comes twice. The unit is remembered in `learning.units_done`, the page in the journal by the unit's name.
  Doing the work again gives nothing more.
- It is never lost. If the garden closed between the two, `Milestones.settle()` writes the missing page the next time it opens.
  A copy of a garden brings its pages with it, under the names the units have on that device. A deleted unit leaves its page whole.
- It never ranks, counts days or hurries. No child sees another's.
- **It never rewards faith.** Bible stories and prayers have no part in it: a unit of nothing else ends without a ribbon, and
  in a mixed one it is the other work that has it.

## For Astra

`content/curriculum/milestones.json` holds the designs. The first one that fits a unit's lessons is used, `home` for the rest.

| Field | What it is |
| --- | --- |
| `topic`, `subject` | what a unit has to be about |
| `who` | the neighbour who comes, or empty for the family |
| `words` | what they say: about the work, never about being good or better than anyone |
| `ribbon` | its colour |
| `keepsake` | `name`, and `picture`, one of the game's own |
| `art` | a painting of the keepsake. It is used everywhere instead of `picture` |
| `scene` | a painting behind the whole celebration |

The card is `scripts/ui/milestone_card.gd`, the shelf `scripts/world/keepsake_shelf.gd`, the bows `orchard_paint.gd`.

## Where it is kept

One journal entry of the kind `milestone`: `unit:<id>`, the title, the lessons, the design's name, whether it was opened and
whether it stands in the room. The scrapbook, the room, the orchard and the Parent Academy all read that entry. There is no other list.

`tests/milestones.gd` holds every line of this page.
