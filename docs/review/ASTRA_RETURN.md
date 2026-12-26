# Welcome back, Astra

Written on 25 December 2026 (UTC) by the lead. Everything below is code-made and uses artwork that was already here. No picture was generated.

## Where things stand

| | Revision |
|---|---|
| Live on ToshiroPlay | `4515844`, 8,805 checks, 0 failures, published on 25 December. [current.json](https://toshiroplay.com/play/the-good-garden/current.json) has the last word. Before it: `8b9a01f`, and `417b654` earlier. |
| Game code on `main` | The live version, and since 26 December: [benches in two corners of their own, off the square](benches/square.jpg), and [first openings and the Christmas switch without a stop](../TABLETS.md#first-openings-and-the-christmas-switch-against-1e77e13). 8,824 checks, 0 failures, not live yet. |
| Waiting for | A first try on a real tablet. |

## The seven assignments

| | Branch, revision | State |
|---|---|---|
| 1 | `claude/world-remembers` `6b45a3f` | **In `main`.** [Eight patterns a child lays stay in the valley](WORLD_REMEMBERS.md). Seven can be laid again on a free Saturday. A repeat brings the second pattern ([both](world-remembers/two.jpg)). |
| 2 | `claude/valley-wonders` `7252e13` | **All six in `main`:** [ladybug, apple blossom, fountain fish, skipping stones, floured table, misted window](VALLEY_WONDERS.md). |
| 3 | `claude/tablet-guardian` `381e684` | **In `main`.** [Four fixes and a whole day's play, measured](../TABLETS.md#a-whole-days-play-measured-2026-12-25-against-417b654). |
| 4 | `claude/village-soul` `d99fd53` | **In `main`.** [Wildflowers, a harvest loaf, a treehouse](VILLAGE_SOUL.md). |
| 5 | `claude/resurrection-garden` `1c45d47` | **Reviewed, stays on its branch, off.** [Its pictures and notes](https://github.com/Dsoto1/goodgarden/blob/claude/resurrection-garden/docs/review/RESURRECTION_GARDEN.md). Its 83 checks also pass on top of today's `main`. |
| 6 | `claude/learning-orchard` `db2a449` | **In `main`.** [155 skills mapped](../design/LEARNING_ORCHARD.md), 114 of them in the garden. No child sees it. |
| 7 | `claude/parent-academy` `0ecae17` | **In `main`.** [Library, week, units, records](../design/PARENT_ACADEMY.md), behind the parents' gate under **This week**. |

The lead's own part is in `main` too: [three levels with seven new boards](../design/AGES.md), and [free time with a slow evening](EVENING.md).

## What there is to see

![A ladybug on her leaf, a petal on the child's hair, the golden fish, a stone skipping over the lake](astra-return/wonders.jpg)

![A heart and hands drawn in flour on the bakery table, and a heart wiped into the misted cottage window](astra-return/drawing.jpg)

![Mr. Amos's treehouse half built and finished, Miss Miriam's wildflowers, Mr. Tobias's stand by the bakery](astra-return/village_lives.jpg)

- **Evening:** [the market at dusk, later and at night, and the cottage](evening/evening.jpg)
- **The same job at three levels:** [bakery](levels/same_job.jpg); [work for older children](levels/older_children.jpg)
- **Parent Academy:** [library](../screenshots/academy_library.jpg), [lesson](../screenshots/academy_lesson.jpg), [week](../screenshots/academy_week.jpg)
- **Easter garden:** the pictures are on its branch, linked above

To look around yourself: Parent Garden → the trial garden opens any day. Treehouse: day 71 or later. Stones and fish: days 43 to 70. Blossom and ladybug: days 1 to 42. Flour: days 71 to 84, in the bakery. Misted window: days 85 to 126, in the cottage.

## What was tested

- The whole suite and the content validator (225 activities, 253 days) on `4515844`.
- The live game in Chromium: a new and a saved garden open with no error and no failed request.
- Two siblings' gardens from the version before, restored from their backup: 29 checks for old facts, levels, closing right after a job, a new morning, a parent's plan for the closed garden, and restoring old and new backups.
- Every board at all three levels, at two tablet sizes: over 8,600 screens.

## Speed, and what only a tablet can say

[Numbers against the version before, `417b654`](../TABLETS.md#the-levels-the-learning-map-and-the-parent-academy-2026-12-25-against-the-live-417b654). All of them come from a computer without a graphics card. Scripts cost the same per picture as before, and rooms open faster. The garden draws 792 things instead of 770, the busy square 719 instead of 695.

**Nobody has played this on an iPad or in Safari yet.** First to look at: the square at sunset, the treehouse ladder under a small finger, the number tiles, the Academy's search, and the moment a finger first touches the misted window (it draws the valley once). The 700 to 970 draws outdoors are the likeliest limit.

**Easter garden:** it is now shaped a little in each frame on the walk up, for about a second in all. The longest step is 9 to 10 ms on a computer (one of 16 at a first start), where it was 100. Not measured on a tablet.

## Decisions that need you

1. **Easter.** How the morning is told, who is seen and heard, and the light. The garden has states and a stone the story can hold and move. The folded linen (John 20) and the names of its marks wait for the Scripture review.
2. **The child's orchard.** Does a child see it at all? The suggestion is that it grows from things done, and never shows bare branches, locks or levels. [All six questions](../design/LEARNING_ORCHARD_HANDOFF.md#decisions-for-astra-and-the-owner).
3. **The Academy's look.** It wears today's stationery. [Where a look goes in, and which stamps are missing](../design/PARENT_ACADEMY.md#for-astra). `day_plan_card.gd`, the one card a child would see, would gain most.
4. **Keepsakes.** What a finished unit gives. Suggested: nothing for a single skill, because "did it alone" is one good day.
5. **Evening colours.** The night's blue, the lamps' warmth, the cloths over the stalls. The owl, hedgehog and frogs are simple shapes.
6. **A real child in the treehouse?** Pip, Tom or Rosie would first have to be free from hide-and-seek, the playmates and Saturday.

Small art wishes:
- The two flour carts look like carts of snowballs in summer (`CraftedProps.hand_cart`).
- The clap picture on the music page.

For the owner: nothing open but the first try on a real tablet.

Decided on 25 December: a finished lesson may note whether words the child was asked to read were read aloud. Yes or no, never which words.

## Suggested next five

1. **Play it on the family's iPad**, by the list above, before more is added.
2. **Fix what the iPad shows**, and measure again there.
3. **One math branch and one chapel book**, seen as a child and as a parent, as the first piece of the illustrated orchard.
4. **Easter:** storyboard and Scripture review first. Then the hook in `world.gd`.
5. **Spread out the first moment of Christmas Mode** (188 to 226 ms).

**Leave room for curiosity.** Nothing new here prompts, counts or scolds. A child who walks past all of it misses nothing.
