# The villagers' own lives

Assignment 4, on `claude/village-soul`, 25 December 2026. Built from `417b654`, with `main` at `e862856` (the gentle evening, the kept patterns, two valley wonders, the tablet fixes) merged in. On `main` since 25 December.

Three neighbours now have a few habits of their own and something they are making that goes on through the year, whether or not a child is watching. Nothing asks the child to take part. There is no marker, meter, letter or caption for any of it, and nothing new is said unless the child lingers beside a friend, as with the memories that were already there.

The stage pictures were taken on `417b654`, before `main` was merged in. The last picture on this page and all the checks are from the merged tree.

## What a child can come upon

### Mr. Amos and the treehouse

The small grove on the lawn east of the corner house is now one old oak (`ValleyRegion._trees`, at valley `(23.4, -33.4)`). Round the corner from his yard, Mr. Amos is up to something.

![Ten mornings at the oak, from the first of spring to the second](village-soul/treehouse.jpg)

![The finished treehouse in autumn](village-soul/treehouse_autumn.jpg)

![In winter](village-soul/treehouse_winter.jpg)

| Days | At the oak | What Mr. Amos does there |
| --- | --- | --- |
| 1–2 | The oak | Walks round and stands back to look up into it |
| 3–20 | A knotted string round the trunk, a chalk cross at floor height | Lays his rule to the trunk, tucks the pencil behind his ear, stands back |
| 21–42 | Four pegs with red flags, and his drawing pinned to a board on a stake | The same |
| 43–49 | Sawn timber stacked on bearers | Measures a board on the stack |
| 50–56 | Two beams bolted either side of the trunk, knee braces, two posts on flat stones, a plank to climb by; sawdust | |
| 57–63 | Joists, a boarded floor and a ladder | |
| 64–70 | Studs, plates and rafters; his trestle up on the floor | |
| 71– | Finished: board walls, a blue door standing open, a shuttered window with a flower box, a shingled roof the boughs come through, a porch rail, a hoist with a bucket, a pennant | Comes by now and then and stands back, hands on hips |
| Winter | Snow on the roof and rail, two patchwork quilts airing, a wreath, evergreens in the window box, a robin in the nest box under the eave | |

The children have left a red cap on a rail post, a gold ribbon and a wooden sword. They are not there themselves: Pip, Tom and Rosie belong to hide-and-seek, the playmates and Saturday, and a second copy of any of them would be wrong ([what is open](#what-is-open)).

From day 71 the ladder is an ordinary thing to tap: "Climb up to the treehouse". The whole ladder and the porch above it answer to a finger, and the child walks to its foot first, as with any door.

![Inside, in autumn and in winter](village-soul/room.jpg)

The room is a `RoomRegion` made when the ladder is climbed and put away after the child is down again. It stands in the row of rooms behind the painted doors (slot 60, id `visit_treehouse`) and shares their walking map. The oak comes up through the floor with three chalk height marks and a ribbon each; his drawing is pinned beside three of the children's; there is a shelf of treasures, a chest, books, noughts and crosses on a slate, a stool to sit on. In winter there are quilts and paper snowflakes, and if this garden built the birdhouse with him, the robin looks in at the window.

### Miss Miriam and the wildflower patch

Along the north fence of her garden, behind the seed pouch.

![Eight mornings at the border](village-soul/border.jpg)

| Days | The patch | At the patch she |
| --- | --- | --- |
| 1–7 | Dry grass, bramble, last year's stalks, a tipped pot, three flowers that hung on | Stands and considers it |
| 8–21 | The west third cleared and raked; a heap of weeds, her fork | Pulls weeds |
| 22–42 | Edged with stones, sown in rows, seed markers, twiggy sticks for the tall ones | Talks softly to the seedlings |
| 43–56 | Young mounds of leaf | Talks to them, looks closely at a leaf |
| 57–70 | In full flower | |
| 71–84 | Gone to seed: late daisies, seed heads, packets drying on a line, a trug | |
| Winter | Under straw, the seed heads left standing for the birds | Stands and looks |
| Spring again | Coming back by itself | |
| Second summer | Fuller, and seeding itself past the stones | |

If the child has given her flowers, a corner of the patch is sown with those colours and its stake has a gold ribbon. On her round she also brushes the earth from her apron, turns a leaf over at her own bed, and, once the child's first bed is planted, stops at the fence to admire it.

### Mr. Tobias and the harvest loaf

Beside the oven: a box of wheat, a rack for his tries under a little shingled roof, and a bird table.

![Seven mornings at the bakery corner, the shelf indoors, and a loaf for a neighbour](village-soul/bakery.jpg)

| Days | Wheat box | Rack and slate |
| --- | --- | --- |
| 1–7 | Bare earth | An empty cloth, a clean slate |
| 8–21 | Sown, then a green haze | One pale flat loaf; one chalk stroke |
| 22–42 | Green blades, a wooden-spoon scarecrow | A second, burnt one; three strokes |
| 43–56 | In ear | A first plait; four |
| 57–70 | Gold | Two plaits; six |
| 71–84 | Cut and stooked | The harvest loaf, shaped like a sheaf, on a cloth; seven strokes and a chalk star |
| Winter | Under straw | The loaf kept; three loaves wrapped and tied; a sheaf up for the birds |

The same tries stand on a shelf inside the bakery. His habits: a knock on the loaf he has just set out, flour clapped from his hands (a small puff, not with Less motion), the crooked loaf carried out to the bird table, where two of the village birds come down to it, a hand brushed over the wheat, the newest try lifted and turned over. On Tuesdays and Fridays a loaf in a cloth is on the end of Mr. Amos's workbench. (Miss Miriam's still comes to her gate with `BreadDelivery`.)

If the child has carried flour from the mill, the sack is kept on the rack and on the shelf, with a green band.

![The habits](village-soul/habits.jpg)

![After the merge: the three places on day 72, in daylight and with the evening come](village-soul/evening.jpg)

## What they remember

Each line is spoken once, through the friendship memory that was already there (`Friendships._remember`: the child lingers, the friend speaks; one thing per friend per day). Each needs something this garden has really saved:

| Who | Needs | Says |
| --- | --- | --- |
| Miss Miriam | `garden.weeded_day`, from day 8 | "You pulled my weeds so kindly. It made me brave enough to clear my old flower patch!" |
| | a flower gift in the journal, from day 22 | "I kept seeds from the flowers you gave me. They are growing by my north fence!" |
| | `garden.border`, from day 22 | "Your flower border made me want one too. Mine is the wild one by the fence!" |
| Mr. Tobias | `discovery.flour.deliveries` or `village.flour_day`, from day 8 | "I baked a trial loaf with your flour. It rose better than any before!" |
| | the same, days 71–126 | "Your flour is in my harvest loaf. I kept the sack to remember!" |
| Mr. Amos | `workshop.birdhouse`, once the treehouse is built | "The birdhouse we built gave me an idea. Look up under the roof of the treehouse!" |

The kindness and gift replies that were there before always come first. The only thing written is `stories.said.<who>.<memory>` = the day it was heard.

## How it is made

`scripts/world/soul/`:

- **`village_story.gd`** (`VillageStory`): one neighbour's story. `stage(day)` and `look(day)` say what stands there; `draw(day)` makes it; `weave(round, day)` adds stops to that neighbour's round; `perform` poses a habit; `memories()` and `words()` are what they recall. To give another neighbour a story, extend it and add it to `VillageStories.CAST`.
- **`village_stories.gd`** (`VillageStories`, a child of `World`): the cast. It redraws on `Days.day_started` (and when Christmas Mode changes) and at no other time. It has no `_process`.
- **`story_art.gd`**: flowers, loaves, wheat, beams, planks, shingles, rope, drawn with `Trimmings` into one mesh per site in the existing `Trimmings.paint()`. No new material or shader, so there was nothing to rehearse (`assets/rehearsal.tres` is unchanged).
- **`habits.gd`**: the poses, built on `work_poses.gd`.
- **`miriam_wildflowers.gd`**, **`tobias_harvest_loaf.gd`**, **`amos_treehouse.gd`**, **`treehouse_room.gd`**.

Changes to what was there:

- **`neighbour_day.gd`**: a `Stop` may be made only on some laps (`often`, `turn`) and may ask first (`free`). The stories' stops are added after the day's work and every one of them is on some laps only, so the first lap of every morning is exactly the old round, and `settle()` only ever chooses an everyday stop. Unknown work falls through to `VillageStories.perform`.
- **`friendships.gd`**: when nothing else is waiting to be said, `_topic` asks the stories.
- **`world.gd`**: owns `stories`. **`region.gd`**: hearing a memory (`stories.said.*`) rebuilds no scenery, like `friendship.heard.*`. **`garden_region.gd`**, **`village_region.gd`**, **`valley_region.gd`**: one line each, `VillageStories.site(self)`, so the solids and clearings are there before the walking ground is made; the valley's grove entry became the oak.
- **`tests/kindness_review.gd`**: one check now allows the baker a story of his own where it expected silence (the garden in that test has carried flour).

## What to keep

- **A story is told by the day alone.** A garden opened on day 60 finds the floor laid; one that sleeps through the summer wakes to a finished treehouse.
- **Nobody is in two places.** A habit is a stop on the round the neighbour is already walking. Miss Miriam's walk to the border waits while a loaf is on its way to her gate (`_free_to_go`). The treehouse room has nobody in it.
- **The day's work comes first.** Kneading, the oven, the loaf on the table, the watering can and the plane are unchanged and in the same order; `tests/village_soul.gd` checks it on twelve mornings.
- **The evening** (`VillageEvening`, from `main`): the stories give nobody anything to do after they have set out for home. `go_home` and `be_home` put the story's things away through `_set_tool("")`; somebody behind their door cannot be approached, so remembers nothing aloud; the birds that have gone up to roost are not called down for crumbs. The treehouse can be climbed in the evening, and nobody is in it.
- **Less motion:** they stand in a quiet pose at one stop. On one morning in three that stop is at their own story (Miriam `day % 3 == 1`, Tobias `2`, Amos `0`), so the story is not lost. No puff, no birds called.
- **Christmas Mode** dresses the treehouse for snow, like the rest of the valley.
- The oak's turn is fixed (`OAK_TURN`), so the lean of the trunk stays under the floor. Its entry in the tree list still draws from the same random sequence: the other trees have not turned.
- A garden saved up in the treehouse opens up there (`AmosTreehouse._restore`).

## Performance

Measured in this container (software graphics, Godot 4.3 Compatibility); counts are the renderer's own and comparable between builds, times are not tablet times.

`tools/perf_probe.tscn -- --tiers=low --views=garden,village`, 1280×800, `main` at `e862856` → this branch with it merged in:

| View | Day | Draw calls | Triangles |
| --- | --- | --- | --- |
| garden | 64 (border in flower) | 711 → 717 | 689,075 → 711,822 |
| village | 64 | 502 → 508 | 712,624 → 722,350 |
| garden | 72 | 688 → 694 | 653,973 → 676,662 |
| village | 72 (treehouse built) | 505 → 511 | 715,162 → 733,924 |

Six draw calls and one to three per cent more triangles in each view. (Against the older `417b654`, before the merge, the same six.) The timings below were taken against `417b654`.

- Each story is one mesh in one draw call (the bakery two more for the loaves he carries). The border at its fullest is 14,800 triangles, the bakery corner 8,464, the treehouse 7,808. The border and the indoor shelf skip the shadow pass on lighter tiers (`small_shadows`), as small props do. The border and the bakery corner are not drawn beyond 46 m and 52 m, the treehouse beyond 90 m.
- The morning redraw takes 2.5–6.2 ms for the border, 2.1–3.3 ms for the bakery, 0.3–3.7 ms for the treehouse, once, under the morning's change of day. Only what looks different is made again.
- A step of a neighbour's round costs the same as before to within the noise (22–45 µs before, 24–45 µs now). A neighbour more than 42 m from the child (54 m for the baker) still does nothing at all.
- The treehouse room: built in 11 ms when the ladder is climbed; three surfaces, 10,386 triangles; no light, no viewport. It is freed when the child comes down.
- No real-time lights, no viewports, no new textures, shaders or sounds.

## Checks

`tests/village_soul.gd`, in the full suite: 7,203 checks with the counting check, none failing (`MIN_CHECKS` 7,202; `main` at `e862856` has 6,969). It covers the calendar of each story, one redraw per change, the day's work kept on twelve mornings, a clear walk to every new stop (a child-sized capsule along each leg), every habit acted out over six laps on two days, tools put down, Miss Miriam waiting in for the bread, each memory needing its fact and said once, a neighbour called home in the middle of a habit (`VillageEvening`), a finger on the ladder and the porch, the ladder closed before day 71, the room made on demand with a floor, a seat, nobody in it and no lamp, a save inside it, the way down, the winter dress, and Less motion.

`tests/view_clearance.gd`, `tests/path_clearance.gd`, `tests/draw_ahead.gd` and `tests/neighbour_visits.gd` pass unchanged.

## For the other contributors

- **Learning levels, progression, evenings:** the stories read `Days.current_day`, the season and the facts above. They write only `stories.said.*`. They add no job, letter, lesson credit or discovery, and the treehouse is a place name on the HUD only (not on the map, not counted).
- **Pattern persistence:** nothing of the stories is saved; everything is worked out again from the day. If a pattern should ever hang in the treehouse, `treehouse_room.gd` has a free stretch of the west wall above the chest.
- **Seasonal discoveries:** ground now in use: Miss Miriam's north fence (garden `(-0.2, -6.9)`, 3.5 × 0.8 m), the grass between the oven and the square (village `(-2.1, -9.75)`, 1.3 × 3.3 m), the lawn under the oak (valley `(23.4, -33.4)`, about 3 m round, with the timber stack south-west of it in summer), and room slot 60 in the visits row.
- **Performance testing:** the numbers above; `VillageStory.refresh(true)` redraws one story for timing.
- **Easter:** nothing was begun.

## For the lead

- **Branch and tested revision:** `claude/village-soul`; the tested revision is the merge commit named in the handoff message. **Base:** `417b654`, with `main` at `e862856` merged in (conflicts only in `HANDOFF.md`, `docs/ROADMAP.md`, the one line of `region.gd` and `MIN_CHECKS`).
- **How to try it:** a new garden shows day 1 of each story. For any other morning, `Days.start_day(n)` from a test or tool: 10, 30, 45, 52, 60, 66, 72, 100, 140 are the mornings in the pictures. The oak is east of the corner house, on the lawn before the cow pen; the border is along Miss Miriam's north fence; the wheat is between the oven and the square.
- **Tests:** 7,203 checks, 0 failures, headless Godot 4.3 on Linux. **Device evidence:** none. Pictures are from software graphics in this container; nothing here was seen on a tablet or in a browser.
- **Shared files:** `neighbour_day.gd` (stops that are made on some laps; four hooks), `friendships.gd` (two lines), `world.gd` (owns `stories`), `region.gd` (one condition), `garden_region.gd`, `village_region.gd`, `valley_region.gd` (one line each, and the grove's tree entry), `tests/kindness_review.gd` (one check), `tests/test_runner.gd`.
- **Data:** one new kind of fact, `stories.said.<who>.<memory>` = day. No migration; older gardens simply have none. One new region id, `visit_treehouse`, made on demand in visits slot 60; a save made inside it restores there, and a build without this branch sends such a save to the cottage door (`World._place_player`).
- **Fixtures:** none. Everything shown is the real thing in the real valley.
- **Blockers:** none.

## What is open

1. **No children at the treehouse.** Since `claude/living-village-round2` the girl in the red cap from the market climbs up on some fine days ([a village with a soul](LIVING_VILLAGE.md)); the friends still don't. Only what they have left. Borrowing a real friend to sit on the porch needs an agreement with hide-and-seek, the playmates and Saturday about who has them when; I did not want to guess at it.
2. **Not seen on a tablet.** Every picture here is from software graphics. The first thing to look at on an iPad: the treehouse from the square at dusk, and the ladder under a small finger.
3. **The oak's leaf box.** A tap on open lawn that the big crown overlaps on screen walks to the foot of the oak, as with every tree, but this crown is two and a half times the size. The ladder and porch are not affected (things to use are found first).
4. **Solids added after the walking ground was made:** the two porch posts, the ladder and the timber stack. A child steered into one is turned by the ordinary stuck handling; the walking map itself does not know them. The trunk, the border, the wheat box, rack and bird table are in the map.
5. **The neighbours' second copies indoors** (Mr. Tobias in the bakery room, Mr. Amos in the workshop room) were there before and are not touched.
6. **Words.** Six new sentences and three prompts ("Climb up to the treehouse", "Climb back down", "The Treehouse") are in English only, like the rest.
