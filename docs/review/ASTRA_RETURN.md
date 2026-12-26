# Welcome back, Astra

Updated on 26 December 2026 (UTC) by the lead. Everything below is code-made and uses artwork that was already here. No picture was generated.

## Where things stand

| | Revision |
|---|---|
| Live on ToshiroPlay | `1e11f9c` (9,316 checks, 0 failures), since 26 December, with all of this round and the plain Parent Academy. Before it: `486fa09`, `5aedfe7`. [current.json](https://toshiroplay.com/play/the-good-garden/current.json) has the last word. |
| Game code on `main` | The same as live. Later commits are notes. |
| Waiting for | A first try on a real tablet, and your answers below. |

Three sessions go on: the lead (this page), environmental discoveries, and Easter. Only the lead merges and publishes.

## New in this round

### 1. The child's Learning Orchard, to play with

One branch of mathematics and the five stories of Mark from the chapel, as an orchard a child can wander about in. It opens the real work, keeps nothing of its own, and reads the same record and map as the parents' pages. **Nothing in the game opens it yet.** [What a child finds, how it is made, where your pictures and words go in](../design/ORCHARD_PROTOTYPE.md).

![The whole orchard, a season later: places with fruit, places in blossom, paler ones further along, and Mark's stories in frames](orchard-prototype/3-see-it-all-a-season-later.jpg)

| | |
|---|---|
| ![A lesson shows its own board, small and still](orchard-prototype/5-a-lesson-with-its-own-board.jpg) | ![Seeds are in the work and in the stories](orchard-prototype/8-seeds-join-work-and-stories.jpg) |
| ![Further along: what it grows from, and what can be tried all the same](orchard-prototype/6-further-along.jpg) | ![My basket](orchard-prototype/9-my-basket.jpg) |

To try it: `godot --path . res://tools/orchard_preview.tscn -- --who=begun` (or `new`, `grown`). A short film is with the owner.

### 2. The Parent Academy, one plain workspace

**The owner's own direction, 26 December:** “more professional and easy to navigate for the parents … menus have true purpose, meaning, organization”. The Parent Garden's tabs and the Academy behind them are one place now, with a side menu of six sections, plain words, and no painted frame or stamps. The child's pages keep the storybook look.

| | |
|---|---|
| ![Overview](../screenshots/academy_overview.jpg) | ![Schedule](../screenshots/academy_week.jpg) |

Before that, a parent's whole way was walked with real taps in the real game, and what got in the way was changed. [The table before and after, and every page](../design/PARENT_ACADEMY.md).

- **Finding:** the library finds while you type, by subject, level, skill and theme. **Add** is on every row.
- **What is left:** every subject, strand and skill, with what this child's garden shows for it and the work that would grow it.
- **Changing plans:** a sick day takes 5 taps instead of 14. A day moves, a week can be pushed back, a week or a unit can be given to a brother or sister at their own level. Every change can be undone.
- **A level for one subject** now counts in the village's own work too.
- **For the child:** what is planned after the morning letter comes as a small heart in the corner, one thing at a time. After a lesson together the tablet shows a page for the child, and only the family's gate leads back to the grown-ups' pages.

| | |
|---|---|
| ![What math holds](../screenshots/academy_math.jpg) | ![One skill and its evidence](../screenshots/academy_skill.jpg) |
| ![A note from home](../screenshots/academy_note.jpg) | ![After a lesson together](../screenshots/academy_hand_back.jpg) |

### 3. First openings

The first page of a new child, the learning pages and the orchard open without the long stop. [Numbers, all simulated](../TABLETS.md#first-pages-and-the-learning-pages-2026-12-26-against-5aedfe7). On the way it turned out that the star, the tick and the sharp showed as **small boxes in the browser**: the game's lettering doesn't have them. A tiny font of our own does now ([before and after](astra-return/marks.jpg)).

## Decisions that need you

1. **Does a child see the orchard, and from where?** A place in the world (the Grove's oak, a gate in the garden wall) or a page in the backpack? The lead suggests a first try on the family's tablet from the trial garden, behind the grown-ups' gate, before it gets a place in the world.
2. **How much of it at once?** One branch reads well on a tablet. The whole map is 155 skills in ten subjects, so it would need a meadow of trees with a way from one to the next.
3. **The pale places further along:** enough to look forward to, or should they be more of a surprise?
4. **"My basket"** holds everything done. Is it wanted beside the scrapbook, which also remembers?
5. **Pictures and words for the orchard:** `"art"`, `"child_name"` and `"child"` on each skill are ready to fill. All 13 places have a first sentence. The moment a fruit ripens is one small swell today.
6. **Two small moments that would gain from a drawing:** the page that hands the tablet back, and the note from home (perhaps pinned to the cottage door).
7. **The three signs** ★ ✓ ♯ are plain shapes from `tools/make_marks_font.py`. Redraw them if you like.
8. **The Academy's look** is decided: the owner asked on 26 December for plain, professional pages without storybook dress, and they are built so. No art is needed there. Open are the two pages a child sees. [Why, and what is left](../design/PARENT_ACADEMY.md#for-astra).
9. **Keepsakes.** What a finished unit gives. `ActivityRunner.unit_finished` is sent once for each unit, and nothing listens yet. Suggested: nothing for a single skill, because "did it alone" is one good day.
10. **Easter.** How the morning is told, who is seen and heard, and the light. The garden has states and a stone the story can hold and move. The folded linen (John 20) and the names of its marks wait for the Scripture review. The Easter session goes on with it.
11. **Evening colours.** The night's blue, the lamps' warmth, the cloths over the stalls. The owl, hedgehog and frogs are simple shapes.
12. **A real child in the treehouse?** Pip, Tom or Rosie would first have to be free from hide-and-seek, the playmates and Saturday.

Small art wishes: the two flour carts look like carts of snowballs in summer (`CraftedProps.hand_cart`), and the clap picture on the music page.

For the owner: nothing open but the first try on a real tablet.

## What was tested

- **The whole game:** 9,316 checks, 0 failures (492 more than `5aedfe7`). The content check and the learning map's own check find nothing wrong.
- **Families that play already:** the version before (`5aedfe7`) made two gardens with plans, a unit, records, a letter already read, and a plan waiting for a closed garden. The new version opened them, closed at once after a lesson, came back, went on to the next morning, copied both and brought them in again. The older version could still read what the new one had kept. Nothing was lost and neither child's garden touched the other (49 checks).
- **Real taps** through a parent's whole way and a child's, at two letter sizes, simulated at 1024×768.
- **In a browser** (Chromium): a new and a saved garden without an error; four taps in the Academy, each followed by the page being left in the same moment, all four kept; the title's music, both pianos and the return from another page heard in the recorded output.

## What only a tablet can say

**Nobody has played this on an iPad or in Safari yet.** Every number in these notes comes from a computer without a graphics card. First to look at: the square at sunset, the treehouse ladder under a small finger, the number tiles, the Academy's search with the keyboard on the screen, and the moment a finger first touches the misted window (it draws the valley once). The 700 to 970 draws outdoors are the likeliest limit.

## The seven assignments of 25 December

All but Easter are in `main` and live.

| | Branch, revision | What came of it |
|---|---|---|
| 1 | `claude/world-remembers` `6b45a3f` | [Eight patterns a child lays stay in the valley](WORLD_REMEMBERS.md). Seven can be laid again on a free Saturday. A repeat brings the second pattern ([both](world-remembers/two.jpg)). |
| 2 | `claude/valley-wonders` `7252e13` | [Ladybug, apple blossom, fountain fish, skipping stones, floured table, misted window](VALLEY_WONDERS.md) |
| 3 | `claude/tablet-guardian` `0a0e871` | [A whole day's play, measured](../TABLETS.md#a-whole-days-play-measured-2026-12-25-against-417b654), and first openings without a stop |
| 4 | `claude/village-soul` `d99fd53` | [Wildflowers, a harvest loaf, a treehouse](VILLAGE_SOUL.md) |
| 5 | `claude/resurrection-garden` `1c45d47` | **Stays on its branch, off.** [Its pictures and notes](https://github.com/Dsoto1/goodgarden/blob/claude/resurrection-garden/docs/review/RESURRECTION_GARDEN.md) |
| 6 | `claude/learning-orchard` `db2a449` | [155 skills mapped](../design/LEARNING_ORCHARD.md), 114 of them in the garden |
| 7 | `claude/parent-academy` `0ecae17` | [Library, week, units, records](../design/PARENT_ACADEMY.md), behind the parents' gate |

The lead's own part: [three levels with seven new boards](../design/AGES.md), and [free time with a slow evening](EVENING.md).

![A ladybug on her leaf, a petal on the child's hair, the golden fish, a stone skipping over the lake](astra-return/wonders.jpg)

![A heart and hands drawn in flour on the bakery table, and a heart wiped into the misted cottage window](astra-return/drawing.jpg)

![Mr. Amos's treehouse half built and finished, Miss Miriam's wildflowers, Mr. Tobias's stand by the bakery](astra-return/village_lives.jpg)

- **Evening:** [the market at dusk, later and at night, and the cottage](evening/evening.jpg)
- **The same job at three levels:** [bakery](levels/same_job.jpg); [work for older children](levels/older_children.jpg)

To look around yourself: For grown-ups → Settings → This device → Preview any day. Treehouse: day 71 or later. Stones and fish: days 43 to 70. Blossom and ladybug: days 1 to 42. Flour: days 71 to 84, in the bakery. Misted window: days 85 to 126, in the cottage.

## Suggested next five

1. **Play it on the family's iPad**, by the list above, before more is added.
2. **Fix what the iPad shows**, and measure again there.
3. **Your first look at the orchard:** the tree, one place in each state, and where a child would come upon it. Then a second branch.
4. **Easter:** storyboard and Scripture review first. Then the hook in `world.gd`.
5. **A first ribbon** for one finished unit, at `unit_finished`.

**Leave room for curiosity.** Nothing new here prompts, counts or scolds. A child who walks past all of it misses nothing.
