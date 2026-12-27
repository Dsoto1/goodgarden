# The Learning Orchard: the child's page, in preview

The child's side of the [Learning Orchard](LEARNING_ORCHARD.md): ten subjects and the Bible, everything the game has
work for. **It is a preview.** `scripts/learning/orchard_gate.gd` holds the one gate: it is open in the grown-ups'
trial garden and shut in every child's garden, where nothing of this can be seen. `tests/orchard.gd` holds that too.
After the creative review that one function is the only thing to change.

## Trying it

- **On a tablet:** Parent Academy → This device → *Learning Orchard (preview)*, or the same button on the trial
  garden's own page. It opens a trial garden on a day in autumn, with four of Astra's six keepsakes
  in the case. Choose *Reading → Sharing* or *Numbers → Sharing*. **Share bread** and **Read together** bring the [other two](MILESTONES.md#astras-six-pieces).
- **In the trial garden** turn left outside the cottage. Tap the bluebird behind the sign bench on the way to the pond.
  *My orchard* is also under the backpack’s pockets.
- **On a desk:** `godot --path . res://tools/orchard_preview.tscn -- --who=begun` (`new`, `begun`, `grown`; `--level=older`,
  `--level=oldest`, `--text=1.6`, `--out=/folder` for pictures).

See the [painted clearings and garden tree](../review/ORCHARD_TREES.md) and the [original prototype](../review/orchard-prototype).

## What a child finds

**Four painted clearings.** Tap a tree, the object beneath it or its name. **More trees** turns the page.
The first clearing has Numbers, Reading and Bible stories. The next three hold Spelling, Writing and Maps and places,
then Music, Art and Helping hands, then How things work and Nature. **Back** goes one clearing back. On the
first page it leaves the orchard.

**On the bough.** Ten subjects have picture choices, up to five at once. The bluebird perches over the chosen
picture. **Try it** opens the existing activity. **Where is it?** opens the card for something found out in the
village or at home. **Sharing** pairs bread with John 6 on both the Reading and Numbers branches. The olive tree
opens the Bible arbour directly. **Keep growing** starts with the subject of the most recent work and follows
the child's choice of tree while the Orchard is open. It offers a blossom in that subject when one is ready.

**Keepsakes** opens the case of what was earned, and a present waits in the corner when somebody has brought one.
**All the trees**, or the name of a skill on the bough, leads on to the wide orchard.

**In the yard.** Between the rain tub and the fig tree, the little bluebird lives under an open book. It hops when a child comes
close, unless reduced motion is on. The tree grows up to twelve apples for distinct activities and five bows
for learning units. Stories and prayer have no score. The same gate covers the yard, backpack and all painted pages.

**All the trees.** One tree for each subject and an arbour for the Bible, all on one screen. Fruit and
blossom show from afar, without a number. Paths in the grass join subjects that really lean on one another. A
bluebird sits where the child was last. A tap, or two fingers that spread, goes in.

**Among one subject's trees.** One tree for each strand, its places from the roots up.

| In the orchard | What it means | A tap opens |
| --- | --- | --- |
| A place in a wreath of oak, with fruit | Something here was finished. One fruit for each lesson, five drawn at most | The lessons done, to do again, and more of the same |
| A place in blossom, in a soft light | New, and a good time to begin | Lessons to choose from |
| A paler place, further along | Something to look forward to | What it is, where it grows from, and lessons that can be tried now all the same |
| Buds on a twig | Work nobody has built yet | Nothing. It is only a tree that is still growing |
| A painting in a frame, in the arbour | A story of the Bible. A ribbon if it was opened | The painting, its first words, stories that go well with it |
| A bow | A finished unit had this in it | The same card |

- One finger pulls, two fingers come closer or stand back, and further back leads to all the trees again.
- **My orchard** goes back to the painted meadow, **All the trees** to the whole of it. **Where I was** goes to the last work done. **Something new** goes round what is
  in blossom.
- A card says what comes next and what goes with it in other subjects, and leads there.
- A lesson's card shows **its own board, small and still**. Then "Let's do it" or "Do it again". The child comes back to
  the same place, and the new fruit ripens there.

What it never says: a level, a number of things done or left, a percentage, a lock, "not yet". Scripture has no fruit, no
blossom, no order and no milestone. Work done with help is fruit like any other: how well something is known is for the
[Parent Academy](PARENT_ACADEMY.md).

## How it is made

One curriculum, one record. The page keeps nothing.

- `scripts/learning/orchard.gd` works out what a child may see from the map (`curriculum.gd`), the judgement
  (`learner.gd`) and the suggestions (`lessons.gd`), which are the parents' own. A subject is only worked out when its trees are looked at.
- `scripts/ui/orchard/painted_orchard.gd` is the painted front. It only shows and asks: the page behind it opens the work and
  owns everything that is saved. The wide orchard is not built until a child goes there.
- `scripts/ui/orchard/orchard_page.gd` is the page: fingers, buttons, opening work and coming back. Work opens with
  `ActivityRunner.practise()`, so the village stays as it was and the record and a parent's plan know of it.
- `orchard_meadow.gd` (all the trees), `orchard_grove.gd` (a subject) and `orchard_arbour.gd` (the Bible) lay out places and draw
  them. Only places in sight have a button (`orchard_spot.gd`); the rest is drawn once. From far away there are none.
- `orchard_card.gd` is the paper beside the tree, `board_peek.gd` the small board.
- The page opens in steps, the way back first (`planted` says when all of it stands there).

## Where Astra's work goes in

Nothing below needs a change in the learning code.

- **Another painted bough or book** belongs in `painted_orchard.gd`. Keep `TREES`, `REACH`, `SIGNS` and the portraits in `orchard_portraits.gd` in step.
- **A picture for each skill:** `"art"` on the skill in `content/curriculum/skills/*.json`. Until then `PICTURES` in
  `orchard_spot.gd` borrows from the game's paintings.
- **The words:** `"child_name"` and `"child"` on a skill, a subject or a Bible book. Every place has a sentence now.
- **Trees and ribbons** use `orchard_meadow.gd` and `orchard_paint.gd`. The yard model lives in `scripts/world/orchard_sapling.gd`.
- **Ribbons, keepsakes and who brings them:** [MILESTONES.md](MILESTONES.md).
