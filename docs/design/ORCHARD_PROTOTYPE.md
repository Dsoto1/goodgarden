# The Learning Orchard: the child's page, a prototype

A working first version of the child's side of the [Learning Orchard](LEARNING_ORCHARD.md). It has one
branch of mathematics (sharing, groups and pieces, with the counting they grow from: 13 places) and one
book of the Bible (the five stories of Mark that are in the chapel). **Nothing in the game opens it.** A test
fails if anything ever does without this page being changed too.

Pictures: [docs/review/orchard-prototype](../review/orchard-prototype).

## Trying it

```
godot --path . res://tools/orchard_preview.tscn -- --who=begun
```

`--who` is a made-up child: `new`, `begun` (a first week) or `grown` (a season). Add `--level=older` or
`--level=oldest`, `--text=1.6` for the largest words, or `--out=/folder` to save pictures. It plays in a throwaway
garden, never in a family's.

## What a child finds

| In the orchard | What it means | A tap opens |
| --- | --- | --- |
| A place in a wreath of oak, with fruit | Something here was finished. One fruit for each lesson, five drawn at most | The lessons done, to do again, and more of the same |
| A place in blossom, in a soft light | New, and a good time to begin | Lessons to choose from |
| A paler place, further along | Something to look forward to | What it is, where it grows from, and lessons that can be tried now all the same |
| A painting in a frame | A story of the book. A ribbon if it was opened | The painting, its first words, stories that go well with it |
| A round sign on a garland | One thing that is in the work and in the stories: seeds, the sea | Both, side by side |

- A lesson's card shows **its own board, small and still**, with the pieces the child will get, whose work it is
  and the first thing that is said. Then "Let's do it" or "Do it again".
- After the work the child comes back to the same place, and the new fruit ripens there.
- "Something new" goes round everything in blossom. "My basket" holds everything done. "See it all" shows the whole
  orchard on one screen.
- A finger pulls the orchard about, a tap opens, a finger that rests hears the name. Keyboard and gamepad work too.

What it never says: a level, a number of things done or left, a percentage, a lock, "not yet". Scripture has
no fruit, no blossom and no order. A child sees no place that has no work built for it; those are in the parents' pages.
`tests/orchard.gd` holds all of this.

## How it is made

One curriculum, one record. The page keeps nothing.

- `scripts/learning/orchard_branch.gd` works out what a child may see from the map (`curriculum.gd`), the
  judgement (`learner.gd`) and the suggestions (`lessons.gd`), which are the parents' own. Another branch or book is
  `Branch.new(["reading.words"], "luke")`.
- `scripts/ui/orchard/orchard_page.gd` is the page: fingers, buttons, opening work and coming back.
  Work opens with `ActivityRunner.practise()`, so the village stays as it was and the record and a parent's plan know of it.
- It opens in steps: the meadow and the way back at once, the trees over the next frames (`planted` says when they stand).
  Whatever opens it in the game should read its scripts ahead, as `academy_ahead.gd` does, or the first opening waits for them.
- `orchard_land.gd` draws the tree and the arbour, once. `orchard_spot.gd` is one place. `orchard_card.gd` is the paper
  beside the tree. `board_peek.gd` is the small board.

## Where Astra's work goes in

Nothing below needs a change in the learning code.

- **A picture for each skill:** `"art"` on the skill in `content/curriculum/skills/*.json`. Until then
  `PICTURES` in `orchard_spot.gd` borrows from the game's paintings.
- **The words:** `"child_name"` (a name, where the parents' one is no word for a child) and `"child"` (one sentence)
  on a skill or a Bible book. All 13 places have a sentence.
- **The tree, the wreaths, the arbour:** all in `orchard_land.gd` (`PLACES`, `STORIES`, `TOPICS` say where things
  sit) and `_skill()`, `_story()`, `_topic()` in `orchard_spot.gd`. The meadow is the painting the menus use.
- **The moment a fruit ripens:** `_ripen()` in `orchard_page.gd`. It is one small swell and the usual sound; a
  ceremony would start there. It stays still with Less motion.

## To decide

1. Does a child see the orchard at all, and from where? A place in the world (the Grove's oak, a gate in the
   garden wall) or a page in the backpack?
2. How much at once? One branch reads well on a tablet. The whole map is 155 skills in ten subjects, so it
   would need a meadow of trees with a way from one to the next.
3. The pale places: enough to look forward to, or should they be more of a surprise?
4. Is "My basket" wanted beside the scrapbook, which also remembers?
