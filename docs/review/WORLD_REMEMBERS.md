# The world remembers

Branch `claude/world-remembers`, built from `417b654`, 25 December 2026. Not merged, not published.

Eight pattern jobs used to vanish when the board closed. What the child lays there is now out in the world, piece for piece and in the same order. There is no new screen, sound or reward: they find it.

Left: before. Right: after the job, on the younger pattern. The village, mountain and wilderness pictures on the right come from a garden that was saved, closed and opened again in a second run of the game.

| Brother Elias's book |
| --- |
| ![The open book on its stand](world-remembers/book.jpg) |

| The fair, the gate of Bellhaven, the village lanterns |
| --- |
| ![Pennants and banners in the city, paper flags in the village](world-remembers/town.jpg) |

| Captain Mara's ship, the cairn, the mountain trail, the wilderness trail |
| --- |
| ![Signal flags, balanced stones, stones on the path, flowers](world-remembers/abroad.jpg) |

| Close up, with the older patterns |
| --- |
| ![Hems, stitched daisies, painted petals, mossy stones](world-remembers/close.jpg) |

| Winter on the low setting with Less motion (above), Christmas Mode (below) |
| --- |
| ![The flowers are leaves in the snow; the flags hang clear of the garlands](world-remembers/snow.jpg) |

## Where each one is

| Job | Day | Where to look | How the row runs |
| --- | --- | --- | --- |
| `book_border` | 197 | the great book on the left in the scriptorium | from the top left corner, like a clock's hands |
| `city_fair_bunting` | 207 | two strings behind the stalls at the back of the square | left string, then right |
| `lantern_flags` | 106 | from the bread stall to the lantern beside it | from the stall |
| `mountain_cairn` | any day | at the top of the mountain trail, left of the path, by the mine | first stone at the bottom |
| `mountain_trail_stones` | 156 | along the right edge of the trail, below the signpost | going up |
| `road_city_flags` | 178 | over the inner gate and on the walls beside it | left to right |
| `sea_signal_flags` | 215 | a hoist on the near mast | first flag at the top |
| `wild_spring_flowers` | 129 | the left edge of the wilderness trail, on the way in | going in |

"The overlook" for the cairn is the high end of the mountain trail. The valley's own Overlook is a different place and has no stones.

## How it works

- `continue_pattern` hands over `row`: the kinds lying in the places when the board is done. Each job stores it with one more world effect, `made.<activity>`. The day facts are untouched. The row goes to disk with the autosave the job already made.
- `scripts/world/kept_pattern.gd` reads that fact and shows or hides the thing. `scripts/world/kept_art.gd` makes it. Doing a job again replaces the row and the same node is worked again. All eight can be done again, see below.
- **Older gardens** know only the day. They get the pattern that job had then (the younger one). Nothing is written into their save for it.
- A trial garden made by `trial_garden.gd` stores the same rows.
- **Season:** the flowers are only leaves in winter and in Christmas Mode. The snow shader turns upward petals white, which would hide the child's colours. The flags and stones stay out all year.

## Doing it again

The owner allowed repeats on 25 December 2026. The seven jobs that come with a letter can be done again on a **free Saturday** (every day without a letter in the calendar is a Saturday), once that day. The cairn stays as it was: any day, once a day.

| Left, Thursday: nothing to do here. Right, Saturday: the crate is out again |
| --- |
| ![The gate on a day with a letter, and on a free Saturday](world-remembers/again.jpg) |

- The rule is in each job's `prerequisites`, with conditions the game already had. A job that was never done still passes with its week, as before.
- `"comes_back": true` in `job_spots.json` puts the crate, table or basket away after the job's own week. It is out again only on a day the job can be done, and stays until that day is over. If a newer job uses the same bench, the newer one comes first.
- `"again"` in the job's file has the words for a second time. Nobody says "Tomorrow's the fair!" in autumn. The job at the lantern is now called "Make paper flags".
- Older gardens can use this at once: they already know the job was done.

## Two patterns, taking turns

Asked for by the owner on 25 December 2026. A repeat lays the pattern that isn't up, so the creation changes every time. The oldest children use the older pair.

| Creation | Younger | Second | Older | Second |
| --- | --- | --- | --- | --- |
| Book border | red yellow blue | blue yellow yellow | red red yellow blue yellow | blue red blue yellow yellow |
| Fair bunting | red green yellow | blue yellow red | red green green yellow blue | blue yellow yellow red green |
| Lantern flags | blue yellow | red yellow | blue blue yellow red | green yellow green red |
| Cairn | small big | big small | big small small | big big small |
| Trail stones | big small small | big big small | big big small big small | big big small small small |
| Gate flags | blue yellow | red blue | blue yellow yellow red | red blue red yellow |
| Signal flags | red blue | yellow blue | red blue blue yellow | yellow red yellow blue |
| Spring flowers | yellow blue blue | red red yellow | yellow blue red blue | red yellow yellow blue |

![Three creations with their first and second pattern, younger then older](world-remembers/two.jpg)

- `"other"` in the board's step holds the second pattern, once for the younger and once in `"older"`. It has the same number of pieces and the same length of repeat, so the lesson asks no more and no less. The validator checks that, the spoken names, and that the prompt names the right colours.
- `ActivityDefinition.with_other(row)` chooses, from the row standing in the world. Nothing new is saved. An older garden that knows only the day has the first pattern standing, so it gets the second.
- Practice from the grown-ups' page keeps the first pattern.
- When all the flags are up, the lantern job now says "ready to hang!", since it may no longer be Lantern Night.

## What it costs

| View (day 160, software renderer) | Draws before → after | Triangles added |
| --- | --- | --- |
| Scriptorium | 170 → 171 | 1,764 |
| Fair square, bunting and banners | 285 → 287 | 6,664 |
| Gate, close | 146 → 148 | 6,664 |
| Coast | 256 → 257 | 1,556 |
| Mountains and wilderness | one or two each | 1,284 to 4,170 |

- One mesh and one draw each. The six outdoor flags and stones share one material, the flowers use the meadow's, the book has the indoor one. No new shader, texture, lamp or shadow.
- No `_process`. Something is worked again only when its own fact, the day (flowers) or Christmas Mode changes, and only if the row or season is different. That took 2 to 14 ms in a debug build on this server, once, while the board is still up.
- With Less motion the flowers stand still with the meadow; the flags never move.
- Frame times and the feel on a **physical tablet are not measured**. Draw counts are the only performance evidence here.

## Checks

`tests/world_remembers.gd` (354 checks) plays all sixteen boards and the cairn in the game, and covers: the row on disk before the closing words, colours and order in the mesh, no second working when nothing changed, a new row in the same place, older gardens, two gardens kept apart, save and reload, winter and Christmas Mode, doing a job again on a free Saturday, free paths, distance to everything that can be tapped, and no lamps, shadows or processing. The whole suite, with the second patterns on `main` at `8b9a01f`, has 8,704 checks and no failures; `MIN_CHECKS` is 8,703. Content validation has no problems. The material rehearsal holds the same materials as before, so its file is unchanged.

## What to keep

- Keep the book clear of the job table at (−1.6, 0.2); the test guards it.
- Keep the fair's poles outside x ±5.6, or the pennants cover the gate banners from the square.
- `KeptArt.DYE` holds the board's colours. If the board pieces change colour, change them there too.

## Next

- Watch whether a child finds their own row without being told.

## For the lead, when bringing it in

- **Base** `417b654`, with the documentation commit `3b522e8` merged in. The tested game is the commit "Keep the eight patterns children lay"; everything after it is notes and pictures.
- **Save data:** eight new facts, `made.<activity>`, each a plain list of piece names. No save version change and no migration. If a third level brings new patterns, any row of the same pieces is shown as it is; a new kind of piece needs a colour in `KeptArt.DYE`.
- **Shared files touched:** `tests/test_runner.gd` (`MIN_CHECKS` 6,462 → 6,648, one new test), `scripts/trial_garden.gd`, `continue_pattern.gd`, six region files (one or two placements each), `HANDOFF.md`, `AGES.md`. The count has to be set again from the combined run.
- **To try it:** open a trial garden on a day after 215 and walk to Bellhaven, the coast and the scriptorium; or build the cairn on any free day and look to the left of the mine.
- **Evidence:** real boards, real saves and real reloads in the game; pictures and draw counts from a software renderer. No tablet or Safari run yet.
