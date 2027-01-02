# Handoff

Notes for the next agent (or the next session of this one) picking up The
Good Garden. Read this first, then `docs/ROADMAP.md` (what is built and what
comes next) and `docs/ARCHITECTURE.md` (how it fits together). The design
intent lives in `docs/design/`, starting with `AGENT_START_HERE.md`.

## Start here, Claude

**Little builders and animal homes, 2 January 2027** — [The crossing in motion, pictures and checks](docs/review/LITTLE_BUILDERS.md). In `bcae9ec`, Mending the Footbridge saves the work on the last plank. Give the hedgehog time to cross afterward. With reduced motion, show the far bank straight away. All nine shape puzzles accept taps or drags. Check the size as well as the shape when suggesting a piece. In the animal lessons keep both the animal and its container tappable. The test minimum is 11,082 before the guard.

**The illustrated worktables, 2 January 2027** — [Before and after, play and tests](docs/review/ILLUSTRATED_LESSONS.md). In `6b15963` the child can tap a drop and a leaf, or drag between them. The plant stands up when it has enough. Block towers still use the lesson's exact number of units. The pictured vessels and scales follow the story. Keep `ActivityWorkspace.Board.for_lesson` shared with the preview and keep the new paintings off the startup path. The test minimum is 10,960 before the guard. Next art candidates are the nine shape puzzles, then animal homes and pattern boards.

**A little garden, 2 January 2027** — [Pictures, play and tests](docs/review/LITTLE_GARDEN.md). In `4ce7bec`, tap an empty bed, choose a flower and tap the planted bed to water. Tap once more after the pour begins to play with roots, sunshine or a bee. The discovery is optional. Water alone advances a plant after sleep. Keep the eight plot numbers stable. The Farm sign now waits south of both gardens from day 8. Follow the wheel tracks to reach it. Keep the porch corner clear. The test minimum is 10,925 before the count guard.

**Play with me, 1 January 2027** — [Pet games and the cottage mirror](docs/review/PLAY_WITH_ME.md). Live game `fffce33`. Tap a familiar puppy when it brings a stick, or go outside and pick **Backpack → My pets → a friend → Play**. Keep Play separate from Walk. On Stop or walking away, return the original walker and both hands. Keep throws clear of scenery and the bedroom mirror facing the rug. The suite minimum is 10,867 before the guard. Check a quick double tap, a second throw and Stop on iPad Safari.

**Little friends, 1 January 2027** — [Pictures, costs and checks](docs/review/KINDRED_ANIMALS.md). Live game `1dab688`. Try a pat, a walk, then a pause with the puppy. Each garden remembers one small `bond.<kind>` record per pet. Keep these private facts out of scenery and job refreshes. A friend never loses trust through time away. The farm babies use the existing invitation. They have no jobs or feed counters. The woodland animals stay clear of the path and cannot take a touch. Check the walk, pen and glade in Safari on a physical iPad next.

**A face to greet the child, 1 January 2027** — [Portraits, pen and checks](docs/review/LIVING_PETS.md). The painted gallery leads to a single live model. Keep the greeting on that card, leave the child's drag in charge and respect Less Motion. The gate has seven separate welcome spots. Use `tools/pet_study.tscn` to check size, eyes and the geometry budget after a change.

**Pet album, 1 January 2027** — [Painted faces, companion buttons and live coats](docs/review/PET_PORTRAITS.md). The gallery needs no 3D stage. Keep the pet sheets local to the menu, the one live preview responsive to a drag and typed names display-only.

**Tablet play, 1 January 2027** — [Pencil, pouring, Farm Road and Rosie's stars](docs/review/TABLET_PLAY.md). Preserve the final lift coordinate and the cancel path in DragPiece. Keep Pencil priority scoped to active work boards and ordinary multitouch on the piano. A tick protects a glass even while the jug is moving. The iPad website offers **Fill window** and, where supported, **Full screen**. Ask the family to try both with a Pencil and a resting hand. A physical iPad retest is still due.

**A breeze in the valley, 31 December** — [Motion study and measurements](docs/review/STORYBOOK_BREEZE.md). The player alone can look up once after a few quiet seconds outdoors. Let every invitation, key, gesture, seat and change of focus have priority. Preserve the wind switch and the second step of the adaptive detail budget when tuning performance.

**Light in the valley, 31 December** — [Ten matched views, the lower graphics setting and measurements](docs/review/STORYBOOK_LIGHT.md). Keep the farm approach in sunlight. The shader and the tablet fallback share the same linear shade color. For the next art pass, run the study again and compare the same places. A real tablet check is still open.

**The touch walk up Farm Road, 31 December** — [Pictures, sample garden and checks](docs/review/FARM_ROAD.md). Tap **Walk there** in Hannah’s first letter or the red barn on the sign past both gardens. Tap the blue cottage in the farm lane to walk home. Any ground tap takes over. Keep both verges clear for the ewe and drover, and leave room at the bottom of the view to walk downhill. Keep the map option for short sessions. Run `tools/farm_walk.tscn` for touch tests on the road, signs, letter and sheep. The suite minimum is 10,578 before the count guard. Game revision `144f6c5`.

**The second Monday, 31 December** — [Walkthrough, pictures and checks](docs/review/MONDAY_FARM.md). The first week stays close to home. Miriam’s garden has a green cottage door (59) to the left of the beds. Keep her bluebird, gift and flower clues here. River Cottage still has the boat. Move any remaining references to the valley pens to Hannah’s Farmlands on day 8. Ruth keeps the sheep. The Farm Road opens on the calendar even for a child who skipped the letters. Keep `parade_early` off for this road. Test from Parent Academy → Try a day → Creation & Home → Monday 8 → Morning. The suite minimum was 10,568 before the count guard. Game revision `adfa776`.

**A ribbon, the river and Village Farm, 31 December** — [Pictures and checks](docs/review/RIVER_FARM.md). The last successful move saves at once. Let the child see the result and then move freely while the ribbon fades. Keep a quiet ending for prayers and the closing choice for chapel stories. A fish waits between the two turns of the reel. The snack baskets subsequently moved to the Farmlands on day 8. Check the gate, treehouse ladder and sign together after moving a pen. The suite minimum was 10,519 before the count guard.

**Straight to play, 31 December** — [Examples and checks](docs/review/ACTIVITY_STARTS.md). One pictured yes brings up the work. Keep the first instruction on the board with the pieces. Reserve opening pages for the illustrated stories. A planned lesson has **Start** beside the title and **Later** below. A note from home can still be just a note. Keep the tablet checks on the first playable step with both text sizes. That build ran 10,478 checks before the count guard.

**Practice together, 31 December** — [Pictures, the rule and checks](docs/review/PRACTICE_IDEAS.md). Two garden days with a requested demonstration on the same skill can prompt a parent review. Keep this in the Academy, with no child-facing assessment or automatic assignment. `practice_suggestions.gd` uses the existing curriculum and only the part number of a multi-part demonstration. Keep `tools/parent_walk.tscn` in both shapes and with large text. That branch added 89 checks.

**Subject suggestions, 30 December** — [Pictures, the rule and checks](docs/review/SUBJECT_LEVELS.md). Overview and Learning invite parents to try one subject a level higher. The selector and approval share the plan's placement rules. Never promote automatically. Keep the upper limit and minimum breadth in `scripts/academy/level_suggestions.gd` aligned with `tests/subject_suggestions.gd`. A parent's last decision day for a subject is an optional entry in `ChildPlan.reviewed`. It travels with that child's existing plan. Run `tools/parent_walk.tscn` in both shapes and with large text. A physical iPad check is still open.

**Garden levels, published 30 December as `7e099d2`** — [Pictures and checks](docs/review/GARDEN_LEVELS.md). The first gardener has an optional padlock on the Me page. Adding a sibling already passes the parent gate, so the picker opens straight away. The default still works. Keep the choice in the draft until the garden is confirmed. Overview links to the selected child's level in Learning. A subject follows Overall unless the parent made a separate choice. Recheck the creator and the learning menus with `tools/parent_walk.tscn` at normal and enlarged text sizes.

**My learning book, live in the sample garden on 30 December as `0ac98f7`** — [Review and pictures](docs/review/LEARNING_BOOK.md). `codex/orchard-storybook` from `859250a`, game code `145afb8`. The owner found the literal trees hard to navigate. From Overview choose **Preview learning book → Numbers → Play**. For a specific skill try **Numbers → Counting**. Check practice, Back, the stories, a keepsake and the large text setting. The bluebird in the yard still opens the book. Keep the parent dashboard, six matching subjects, six pictures with no scrolling and the existing sample garden gate. The old pan and zoom map is only in `tools/orchard_map.gd` for diagnostics. The previews still use their own data. No save changes. Already merged and published. Try this on a physical tablet before deciding on wider access.

**The parent journal, live 29 December** — [Astra's pictures, the touch walk and the lead's review](docs/review/PARENT_STORYBOOK.md). The owner wants the storybook warmth back in the parent dashboard, with useful color and visible progress: **keep the illustrated dashboard and the color-coded skills** (this takes the place of the plain look of 26 December). The six sections remain. Try Overview → the sun, map and seedling, then View progress → Math → Number. Tick a lesson, undo it and switch children. `academy_page.gd` now shares `journey()` and the meters between Overview and Progress. The same skill definitions feed each subject and its groups. No changes to saves, game activities, trial access or the parent gate. *Keep:* the weave in `Look.Binding` is one drawing call (a call for each dot was 383 of the page's 552), and `academy_ahead.gd` reads the season and the subject trees while a grown-up holds the gate; a new painting on the first page belongs there too. *After changing these pages:* `tools/parent_walk.tscn` in both shapes, once with `--large`. `_fit()` in `academy_panel.gd` makes the letters of a long name just small enough for the menu.

**Map walks, a picture Saturday, chapel bookmarks and clearer parent previews, live 28 December** — [Astra's pictures and the lead's review](docs/review/PICTURE_PATHS.md). *Where things live:* `guide_to_landmark()` in `guide_bird.gd` leads a walk from the map, `GuideRibbon.walking_route()` draws the same way on the map, `play.bookmark.<book>` keeps a page for each chapel book, `journey()` in `academy_page.gd` counts for one child's own garden. *Keep:* **Try a day** and **Preview Learning Orchard** on the Overview open the separate sample garden, and the child's Orchard stays behind `orchard_gate.gd` until the family's tablet review. The guide gives way to games and to a tap on something else. *After changing the map, the guide, Saturday or the shelf:* `tools/picture_walk.tscn` in both shapes, and once with `--orchard`.

**One game at a time, a scrapbook in picture groups, and Christmas ties, live 28 December** — [Astra's pictures and the lead's review](docs/review/FOCUSED_PLAY.md). *Where things live:* `Interaction.begin_play()` and `end_play()` let a game keep every other offer quiet until it is over; the parade and hide-and-seek use them (skipping stones only waits for them), nothing of it is saved, and a game that leaves the scene ends by itself. `scrapbook_sections.gd` sorts the existing journal by its references. The Christmas trimmings in Miriam's garden take their places from constants in `garden_region.gd`. *Keep:* both scrapbook layouts (the ordinary groups, and the trial garden's own sections with its lesson record). *After changing the square, the book or the trimmings:* `tools/focus_walk.tscn`, `tools/scrapbook_walk.tscn`, `tools/trim_walk.tscn`. A new game in the world should begin and end play the same way.

**The owner's direction, 27 December, for everything from here on:** this is a children's storybook world for ages five to eight. Charm, warmth, expressive faces and playful proportions come before realism. It holds for people, animals, places and Easter. For parents keep the words direct, records legible and navigation familiar. The updated [visual direction](docs/design/PARENT_ACADEMY.md#visual-direction) applies to these pages.

**The storybook cast is live, 27 December** — [Astra's pictures, mirror wave, render counts, and the lead's review](docs/review/STORYBOOK_CAST.md). Children and neighbours share softer shapes, bigger eyes and a grounded step. The rig, cache and movement controls are the old ones. After changing hair or hats, look at every hairstyle with every hat, from behind too. **One pair of hands on an animal's joints:** a game that takes an animal over ends its own life first (`routine.finish()`, as `sunspot_kitten.gd` does); `AnimalLives` gives it back afterwards.

**A garden with a reason for every plant, live 27 December** — [the paths](docs/review/VILLAGE_WALK.md), [the planting](docs/review/VILLAGE_PLANTING.md), [the painted orchard trees](docs/review/ORCHARD_TREES.md), each with the lead's review. **The rule that stays:** [every plant should have a reason to grow where it does](docs/design/ART_DIRECTION.md#landscape-with-purpose). Open lawns, readable paths, clear touch targets, no plain ball trees and no random scenery.
- *Where things live:* `plantings.gd` holds the 56 hand-placed groups (after moving a road, run the suite: a group that no longer fits fails a check). `fruit_trees.gd` grows the apple and fig trees; blossom and fruit are layers of their own on the same boughs.
- *Keep:* the guide's waypoint through Miriam's gate, the hens' separate welcome spots, the bluebird tree behind the sign bench (trial garden only).
- *After changing paths, signs, trees or doors:* `tools/village_walk.tscn` (`--lanes`, `--doors`, `--winter`, `--survey`) and `tools/planting_walk.tscn`; for the orchard `tools/orchard_preview.tscn -- --trees` and `tools/orchard_yard.tscn -- --walk`. The commands are in the three documents. A new data directory each time.

**Current round, since 26 December — three sessions.** The lead (this file: Learning Orchard prototype, Parent Academy, speed, every merge and release), one session for environmental discoveries, one for Easter. Those two push their own branches only and name shared edits to the lead. Read the [master list](docs/ROADMAP.md#active-queue-for-claude) first. The December notes below describe earlier releases. Save image generation for Astra.

**Return to the lead** with branch and tested SHA, base SHA, what works, how to try it, test count and device evidence, shared files or data changes, and any blocker. Distinguish fixtures from real integrations. The lead records integration and live revisions separately in the master list.

**Astra, start here:** [Welcome back](docs/review/ASTRA_RETURN.md) has the revisions, all seven assignments, pictures, open decisions and the next five steps on one page.

**The market square, live 27 December** — [four counters, two shopfronts, the apple basket, and the lead's review](docs/review/MARKET_SQUARE.md). `market_goods.gd` lays the counters, `shop_joinery.gd` carves the signs, `trade_traces.gd` puts down flour and shavings on dry days. *Keep:* the two separate sides of Tobias's counter (nuts for shopping, buns for helping), the Christmas garland below the word cards, and the neighbours' apples, which read `harvest.apples` and nothing else. After changing a counter, run `tools/market_walk.tscn` with `--taps`, `--taps --help-stall` and `--taps --label` in both shapes. Still to try on a real tablet: the four labels and the two ends of that counter, coming from the bridge.

**The Parent Academy is one workspace, 26 December** — [Where things are, the rules, every page](docs/design/PARENT_ACADEMY.md). The owner: “more professional and easy to navigate for the parents … menus have true purpose”. The old Parent Garden page with its tabs and the Academy behind it are one place: a side menu with Overview, Schedule, Lessons, Progress, Family and Settings, the child's name above it and plain words. Its shared style is in `scripts/ui/academy/look.gd`. `SECTIONS` in `academy_panel.gd` is the menu. `ParentPanel` is only the gate now and still the one door for anything behind it. What the child sees keeps the storybook look (`AcademyPanel.storybook()`). In tests, `tests/grown_ups.gd` opens any of its pages on the running garden. Run groups that share a setting in one piece before pushing: GitHub runs the whole suite in one go, and what one group leaves behind meets the next. Notes further down that speak of the Parent Garden's tabs describe earlier builds.

**Live on 1 January 2027 (UTC) as `58787aa`** with 10,633 checks including the guard and zero failures. [My pets](docs/review/PET_PORTRAITS.md) includes the review pictures and iPad follow-up.

**Earlier on 1 January 2027 (UTC) as `2fa1a12`** with 10,619 checks including the guard and zero failures. [Tablet play](docs/review/TABLET_PLAY.md) and [ToshiroPlay’s iPad options](https://github.com/Dsoto1/toshiroplay/commit/ebcd549e495f0b5807a7c4bf867abe3006749580).

**Live on 31 December (UTC) as `ee6cc1b`** with 10,593 checks including the count guard and zero failures. [The second art pass](docs/review/STORYBOOK_BREEZE.md) moves grass and canopies with one traveling breeze and lets sunlight through near permanent trees.

**Earlier on 31 December (UTC) as `3ac271f`** with 10,581 checks including the count guard and zero failures. [Phase one lighting](docs/review/STORYBOOK_LIGHT.md) uses the existing painting textures, contact mesh, lights and render passes.

**Earlier on 31 December (UTC) as `144f6c5`** with 10,579 checks including the count guard and zero failures. [The walk to the farm and home](docs/review/FARM_ROAD.md) follows wagon tracks on both trips. [Miriam’s cottage and Hannah’s farm](docs/review/MONDAY_FARM.md) open on days 1 and 8 respectively.

**Earlier on 31 December (UTC) as `6aa53ac`** with 10,520 checks including the count guard and zero failures. The ribbon, river, Village Farm and eight companions are in this release. Children can go straight from a job choice or a planned lesson to the pieces. Parent Academy offers practice ideas as well as the earlier suggestions for trying a higher level.

**Earlier on 30 December, `7e099d2`** with 10,315 checks. Garden levels are available to all families.

**Previous release `0ac98f7`** with 10,289 checks. [The learning book](docs/review/LEARNING_BOOK.md) is available through the parent preview. Subsequent release notes do not change the build.

**Live before that, and still in it, from `f58deea`** (10,048 checks and the count guard). The illustrated Parent Academy (`5be14b9`) now fits long names in its menu.

**Live before that, and still in it, from `f839019`** (10,020 checks). New for families: [inside a house the map shows the child at its door](docs/review/PICTURE_PATHS.md#the-map-from-inside-a-house). `World.outdoors(at)` gives the step outside for any place in a `RoomRegion`; a place with its own floor that isn't one needs an answer there too.

**Live before that, and still in it, from `348fc1a`** (10,000 checks). New for families: walks chosen on the map, Saturday in pictures, a bookmark in each chapel book, a clearer Overview for parents.

**Live before that, and still in it, from `854d59f`** (9,955 checks). New for families: the scrapbook in picture groups, one game at a time in the square, Christmas greenery that hangs where it should.

**Live before that, and still in it, from `918d35c`** (9,928 checks). New for families: the market square.

**Live before that, and still in it, from `49592f3`** (9,919 checks). New for families: clearer paths, signs and doors, sculpted apple and fig trees through the seasons, planted edges. New in the trial garden only: every subject's painted tree and the bluebird's house.

**Live before that, and still in it, from `0f195a8`** (9,820 checks). New for families: Astra's [storybook cast](docs/review/STORYBOOK_CAST.md), and the family's cat no longer turns stiff in the game with the light.

**Live before that, and still in it, from `796aeea`** (9,808 checks). New for families: [a village with a soul](docs/review/LIVING_VILLAGE.md), the summary under Progress, and where and when a lesson comes. New in the trial garden only: the Learning Orchard with Astra's paintings, the first celebration, the sorted scrapbook. The builds before it were `a062f12`, `9e16b7c` and `1e11f9c`.

**Live before that, and still in it, from `486fa09`** (9,221 checks): the reworked Parent Academy, a level for one subject that counts in the village too, a note from home, quicker first pages, the signs ★ ✓ ♯. The Learning Orchard prototype is in the files, and nothing in the game opens it.

**Live before that, and still in it, from `5aedfe7`** ([measured against `417b654`](docs/TABLETS.md#the-levels-the-learning-map-and-the-parent-academy-2026-12-25-against-the-live-417b654)):

- **Three learning levels** — [What each asks, and how it grows](docs/design/AGES.md). First steps, Growing, Reaching, chosen by a grown-up for each child. 206 of 209 jobs differ in Growing, 83 have a part of their own for Reaching. Seven new boards: bundling tens, the clock, round loaves, rows, timber, the market purse, reading to find out. [How to write them](docs/CONTENT_GUIDE.md#three-levels). The answer is written with number tiles after the hands have done the work; nothing is judged before every place is filled.
- **The gentle evening and free time** — [Pictures, order of the evening, checks](docs/review/EVENING.md). After the day's work the discoveries stay open and stir by themselves. The sun goes down slowly, stalls are covered, neighbours walk home, windows light one by one, family and kitten are at home. Nobody is sent to bed. `village_evening.gd` leads, `day_light.gd` owns the light. Somebody who has gone home doesn't speak, wave or wait: ask `VillageEvening` before you give a neighbour something to do. No new real-time lights.
- **One record and one plan for learning** — [Contract, version 2](docs/design/LEARNING_CONTRACT.md). `LearningRecord` counts in the child's own garden, `LearningPlan` keeps a parent's plan there, `ActivityRunner.practise` opens any lesson without touching the village, and the morning letter brings at most one planned thing. Nobody else writes these.
- **What a child makes stays** — [The eight patterns](docs/review/WORLD_REMEMBERS.md).
- **Six valley wonders** — a golden fish in the village fountain in summer, a ladybug's leaf boat in the rain tub by the cottage in spring, the old apple tree letting go of its petals, flat stones to skip over the lake in summer. A test that depends on chance needs a fixed start: run it a dozen times before you trust it. `scripts/world/wonders/wonder.gd` holds what they share. No prompt, no count, nothing saved. The last two are a table white with flour in the bakery in autumn, and the misted cottage window in winter ([pictures, cost, open points](docs/review/VALLEY_WONDERS.md)). `drawing.gd` is what they share: a finger draws only while the view leans in, and `CameraRig.set_see_through` is theirs only while the child is exploring. A second camera that copies the garden's environment must leave its adjustment on, or the browser builds new programs for all it sees at the first look.
- **Work done once** — people who share a look share their clothes; the mirror and the map rest the garden behind them; use `Region.due()` when you build things from facts, so that they aren't built again at every fact.
- **Parent Academy** — [What works, how to try it, contracts and limits](docs/design/PARENT_ACADEMY.md). A lesson library, planner, units and records for grown-ups. Plans live in each child's garden through `LearningPlan`; `garden_link.gd` is the only door to them. Try it with made-up children: `tools/academy_preview.tscn`.
- **The learning orchard** — [What it is](docs/design/LEARNING_ORCHARD.md), [what is missing](docs/design/CURRICULUM_GAPS.md), [who needs to do what](docs/design/LEARNING_ORCHARD_HANDOFF.md). A map of skills, lessons and Bible passages in `content/curriculum/`, read by `scripts/learning/`. No child sees it. After adding work, run `tools/check_curriculum.tscn -- --write`: notes are for later, errors fail the suite. A new board needs its rules in `boards.json` and its facts in `board_facts.gd`.

**The child's Learning Orchard, in preview, 26 December** — [What a child finds, how to try it, where art and words go in](docs/design/ORCHARD_PROTOTYPE.md); [the milestones](docs/design/MILESTONES.md). Astra's paintings in front, every subject behind. **One gate opens all of it** (`scripts/learning/orchard_gate.gd`: the trial garden only): the page, the learning tree, the backpack's entry, the present, the keepsake shelf, the ribbons in the scrapbook. A test walks a child's own garden beside it and fails if anything shows there. It keeps no record of its own: `scripts/learning/orchard.gd` reads `Curriculum`, `Learner` and `Lessons`, work opens through `ActivityRunner.practise()`, a milestone is one journal entry (`details.award`) made at `unit_finished`. The painted case shows what was opened, and all six of Astra's pieces can be earned. Try it: Settings → This device → Learning Orchard (preview), or `tools/orchard_preview.tscn`. Astra decides [whether and where a child meets it](docs/review/ASTRA_RETURN.md#decisions-that-need-you).

**The Parent Academy, walked through, 26 December** — [Before and after, every page](docs/design/PARENT_ACADEMY.md), [contract, version 4](docs/design/LEARNING_CONTRACT.md). For whoever goes on with it: a page's main button is a `foot()`, never at the end of a list; every change goes through `desk.keep()`, which gives it its **Undo**; `papers.shelves()` holds units by theme. Ask `LearningRecord.level_of(activity)` for the level of any work, never the setting itself: a parent may have chosen another for one subject. What is planned after the letter was read comes as a note from home (`LearningPlan.papers()`). A copy of the gardens carries units and favourites beside them, and older games ignore that part.

**What a parent sees at a glance, 26 December** — `progress_page.gd` is the first page of Progress: explored, alone, left, coming up with day and place, units. All read from what is there. [The six questions](docs/design/PARENT_ACADEMY.md#what-a-parent-can-see-at-a-glance).

**First pages, 26 December** — [Numbers, simulated](docs/TABLETS.md#first-pages-and-the-learning-pages-2026-12-26-against-5aedfe7). `HeadStart` gets the looking glass ready for a new child. `academy_ahead.gd` reads the Academy while the gate is in sight. A page of a list that costs more than a frame is best built over several (`orchard_page.gd`, `character_creator.gd`). **Signs that aren't letters** (★ ✓ ♯) come from `assets/fonts/marks.ttf`, which `tools/make_marks_font.py` writes: the game's lettering doesn't have them, and a browser shows a box. `tests/lettering.gd` finds any other sign that is missing. A new test group has to be put in the list at the top of `tests/test_runner.gd`, or no run includes it.

**Leave room for curiosity.** Read the [play principle](docs/design/GAMEPLAY.md#curiosity-in-everyday-places) when planning new places and interactions. The [illustrated cottage and garden walkthrough](docs/design/CURIOSITY_AT_HOME.md) and [three session briefs](docs/design/CURIOSITY_BRIEFS.md) led to the two discoveries below; both are on `main` since 25 December. Only take up another assignment when the owner requests it.

**Benches out of the way, 26 December** — [Pictures](docs/review/benches/square.jpg). The owner's note: the benches on the square stole taps and sat the child down. Of the view just south of the fountain, 22% meant a bench; now it is 0.2%, and under 1% everywhere on the square. The four benches on its edge are gone. Two paved corners on the lawns west and east of it hold one each (`RESTS` in `village_region.gd`), a metre at least from every way. Bellhaven's two stand back on the lawns beside the gate. Everything to sit on sets `is_seat`: only a tap on the seat itself means it, never the ground beside it. `tests/seats.gd` fails for a seat on a path or one that isn't marked. New seats: a place of their own, off the ways, never on the square.

**A village with a soul, 27 December** — [Where to find each discovery, pictures, cost, open points](docs/review/LIVING_VILLAGE.md). In `main` since 27 December (UTC). `scripts/world/lives/` gives an animal habits only while a child is near. A new discovery that can be touched extends `scripts/world/wonders/wonder.gd`; by default it belongs to one season, so override `at_home()` for the whole year. Shapes that take long to draw go through `Sculpt.place()` and are baked by `tools/bake_sculpts.tscn` into `assets/sculpts.res`: run it after changing the owl, hedgehog, frogs or washing. `tests/one_group.tscn` runs one group in seconds. No device evidence yet.

**The villagers' own lives, 25 December** — [Stages, pictures, numbers and what is open](docs/review/VILLAGE_SOUL.md). Assignment 4, on `main` since 25 December from `d99fd53`. No device evidence yet. Miss Miriam restores a wildflower patch by her north fence, Mr. Tobias grows wheat by the oven and works at a harvest loaf, Mr. Amos builds a treehouse in the oak east of the corner house, open from day 71 by its ladder. `scripts/world/soul/` holds all of it: a `VillageStory` is told by the day alone, draws one mesh in `Trimmings.paint()` and adds stops to the round its neighbour already walks (`Stop.often`, `turn`, `free` in `neighbour_day.gd`). Keep the first lap of every morning the old round, keep every story stop on some laps only, and never put a second copy of anyone anywhere: the children are present at the treehouse only by what they have left. The stories write nothing but `stories.said.*`. After sunset they give nobody anything to do: `VillageEvening` sends people home through `_set_tool("")`, which puts a story's things away. Easter was not begun.
**A whole day's play, measured, 25 December** — [Before and after, how to repeat it, what comes next](docs/TABLETS.md#a-whole-days-play-measured-2026-12-25-against-417b654). `tools/guardian_probe.tscn` walks, plays, dresses for Christmas and lets the sun go down; `tools/check_web_pace.py` runs it in a browser. All simulated: a real iPad is the first thing still to do. `assets/rehearsal.tres` was baked again for the bed's glow, the fish and the water rings. The first opening of the journal and the boards and the Christmas switch were smoothed afterwards, live since 26 December ([numbers](docs/TABLETS.md#first-openings-and-the-christmas-switch-against-1e77e13)): a new sheet of paintings for boards goes into `SHEETS` in `paintings_ahead.gd`, and a test that turns Christmas on waits for `world.christmas.is_done()`.

**The world remembers, 25 December** — [Before and after, places, checks and cost](docs/review/WORLD_REMEMBERS.md). On `main` since 25 December. Eight pattern jobs leave the child's own row in the world: `made.<activity>` in the save, `kept_pattern.gd` shows it, `kept_art.gd` makes it. Older gardens know only the day and get the job's first pattern. New pattern jobs should do the same: add the effect with `$<step>.row` and place a `Kept`. The seven that come with a letter can be done again on a free Saturday (the owner's word, 25 December): the rule is in their `prerequisites`, `"comes_back"` puts the bench out only then, `"again"` holds the words for a second time. Each board has a second pattern (`"other"` in the step, per level); a repeat lays the one that isn't up (`with_other`). Next: a physical tablet.

**A pawful of sunlight, 24 December** — [Moving capture, checks and open points](docs/review/COTTAGE_SUNSPOT.md). Assignment 1 of the curiosity briefs. The cat stays in its basket until the child goes out (`_glance` in `pet_follower.gd`); the owner chose that on 25 December. `claude/inspiring-bardeen-y56fyb` holds the review note with its pictures and another version of the same change: don't merge that one. `sunspot.gd` owns the amber and its light, `sunspot_kitten.gd` what the cat makes of them. The cat is always the one in the room already, and any way out of the game ends in `PetFollower.go_out` or its own wandering. Keep the hook clear of the quilt, or the bed loses its taps.

**Where things stand (2026-12-25, UTC).** Everything is on `main`, and both of us begin from there: [free time around the valley](docs/review/FREE_TIME.md), the cottage spread out, the sun catcher and the pinwheel went in together after the owner's "Fix, merge and publish". `MIN_CHECKS` counts all of it. The [room games and scrapbook](docs/review/PLAYROOMS.md) build on the [first album](docs/review/SCRAPBOOK.md) and [sound that comes back, boards for small fingers, and safer saving](#sound-small-fingers-and-saving-2026-12-24), built on Codex's `be4af82`. [current.json](https://toshiroplay.com/play/the-good-garden/current.json) says which revision is live. The round before: [Walking, touching and waiting](#walking-touching-and-waiting-2026-12-23).

**Smooth edges, 25 December** — [Before and now, the steps, what to try on an iPad](docs/TABLETS.md#smooth-edges-2026-12-25-against-3f61410). On `main` since 25 December. In a browser the 3D picture was drawn small, without smoothing, and enlarged. `Quality.STEPS` holds pixels and smoothing for each step of Automatic, `frame_budget.gd` moves between them. For new art: edges of real shapes are smoothed, steps drawn inside a shader or a cut-out texture are not.

**Free time around the valley, 24 December** — [Pictures, controls and checks](docs/review/FREE_TIME.md). Room games end in the room and have three rounds each; what the child sews is kept in the valley; the guide bird has a name and feathers; grown-ups can open any day in a trial garden. `scripts/ui/needlework.gd` is the one place for the seven sewn patterns, on the page and in the valley. Slot 7 (`SaveService.TRIAL`) is the trial garden: loops over the family's gardens stay at `GARDENS` (6).

**Ages and levels** — [What each level asks through the year, and a proposal](docs/design/AGES.md). The owner asked for all of it on 25 December: three levels, numbers that grow by season, work for 7 to 10. The lead is building it now. Please leave the numbers in `content/activities/` to that branch until it is in.

**Codex, start here:** [Claude and Codex side by side](#claude-and-codex-side-by-side-2026-12-23) says where to begin, which files both of us touch, and what to look at in the art.

**Garden pinwheel, 24 December** — [Moving capture, checks and cost](docs/review/PINWHEEL.md). Assignment 2 of the curiosity briefs. It stands beside the front corner post, where the grain bin shows clear above it, and answers only to a finger on itself (`leaves_room`). `garden_pinwheel.gd` owns the toy and only emits `breeze`; `BloomVisits.lift` decides whether the butterfly goes up. Keep it silent about itself: no prompt, no marker, no save.

**Room games and the picture book, 24 December** — [Game captures and test steps](docs/review/PLAYROOMS.md). Built from `50c9d6c`. `visit_pages.gd` owns the permanent room numbers and picture choices. Keep a single journal entry per activity, edit the six colours in place, and only mark a room finished after the child plays. Preserve the three mills' next-day bakery delivery. Back must always leave an unfinished game without spoiling the previous work. Children open the pictures at **Backpack → Scrapbook** or directly from the result. The older daily view is under **My daily journal**.

**Living scrapbook, 24 December** — [Pictures and tablet checks](docs/review/SCRAPBOOK.md). Built from Claude’s `6f3b8a0`. Keep the journal in append order. The favourite was taken out on 24 December (the owner’s wish); the four pennants come from existing entries. Returning from the book must leave a paused activity paused. The little portrait uses a single frame. Keep the mirror interactive. The full suite now has 5,963 checks including the counting check. Defer the picture selection until the press has finished so Godot can finish delivering the touch before the button leaves the tree.

**Piano output, 24 December** — [Speaker checks](docs/TABLETS.md#playing-the-two-pianos). Keep `ToyPiano.play_key` and `play_pad` on Instruments. Village chimes still use Effects. Both routes reuse the same players. The processed browser export needs the bus index from AudioService and the stereo route in `tools/web_sound.gd`. Check the output with `tools/check_web_audio.py --piano` after changing either. Listen on a physical Mac in Safari as well.

**Activity artwork, 24 December** — [Boards and tablet checks](docs/review/ACTIVITY_ART.md). Use `scripts/activity/activity_art.gd` for painted objects and `PieceArt.sprite` for matching pieces. Keep the same silhouette on both sides, the paper tag inside the sorting target and the countable marks separate. The exports skip the old `assets/pieces/` snapshots and the maple and garden SVGs.

**Cottage, cards and piano, 24 December** — [Captures and playtest](docs/review/COTTAGE_CARDS.md). The cottage owns the delivery, plate, letter and basket locations. Keep the cat's wake-up route clear of the letter. Literacy cards use two on-demand art sheets. Both pianos share prepared voices. Only the keyboard page changes input batching. The player sounds meadow keys immediately after moving. Keep the browser sound patch in the build and check [timing on hardware](docs/TABLETS.md#playing-the-two-pianos).

**First-use gesture hints** — [Short gameplay preview and test guide](docs/review/GESTURE_GUIDE.md). Built on `981ed4e`. The little glove waits for the child, demonstrates one motion and stays out of the input path. Keep the skill memory per garden, the still version for Less motion and the chapel free of automatic gestures. Next, watch a new player try the spacing stick, pour and piano on a real tablet.

**Menu proportions and camera review** — [Screen comparisons, six door studies and prop notes](docs/review/SCREEN_FIT.md). Based on `ee710e2`. Keep the artwork and the controls on the same fitted page. The download screen, the six entrances and the moved props are [done and answered](docs/review/SCREEN_FIT.md#answers-from-the-walking-and-loading-branch-2026-12-23).

**Tablet activities and menus** — [Game captures and test guide](docs/review/TABLET_REACH.md). Built on `7f9c664`. Keep the destination visible in long letters, the option to decline in long dialogues, and both tap and drag on activity boards. Fit names between backpack studs without narrowing pocket buttons. Run `tools/tablet_layout.tscn` on a display when adding new boards or changing text. Next check the busiest coin trays and long family notes on a physical tablet.

**Six doorways** — [From the path, back outside and the loading transition](docs/review/SCREEN_FIT.md#the-six-doorways-from-the-path). Use `doorfronts.gd` for 12, 13, 14, 23, 27 and 39. Taps on the painted surface and the approach are checked with both motion settings in `tests/door_views.gd`. The next device check is the harbour stairs and East Tower path.

**From seed to supper, 24 December** — [Six rooms, pet bed, trail and device checks](docs/review/SEED_TO_SUPPER.md). Keep discovery 7 on the home flower mesh and discoveries 8, 9 and 12 separate from lesson credit. The bakery listens for the mill job commit before autosave. Deliveries retain today and tomorrow. Keep the cottage hatch clear of the hens and the blanket tag above the wall. The keyboard and meadow share Effects and temporarily lower Ambience. Verify the wet-day mix on a physical tablet, including the transition from the meadow keys into the music panel.

**Inside the village** — [Eight rooms and touch checks](docs/review/STORYBOOK_ROOMS.md). Work from the latest main. Doors 1–6 use the village art in `visit_room.gd`. The bakery and workshop use their existing sound interactions. Keep the room numbers, discovery keys, clear approaches and job areas. The flowers inside share the matching outdoor window mesh. Recheck the workshop on an older tablet. Its arrival view adds two draw calls.

**Kindness blossoms** — [Gift route, screenshots and performance checks](docs/review/KINDNESS_BLOSSOMS.md). Pick roses or daisies at home, give them to Miss Miriam and sleep. Check her gate planter and the Honey House the next morning. The window displays share one mesh. Keep the journal stem order, old gift counts and the separate harvest bunting.

**Window gardens and market cloth** — [Pictures and rendering checks](docs/review/VILLAGE_STITCHES.md). Look for folded leaves at the windows and hearts, stars and leaves along the awnings. Both use static meshes with the existing vine material. Check the supports from both sides when adjusting the cloth.

**Music and touch menus** — [Before and after, songbooks and tablet checks](docs/review/PLAYABLE_MENUS.md). Built on `d8555a1`. Keep the keyboard outside all scroll areas, with All done on the top row and sound buttons playing on press. Use `scripts/ui/page_scroll.gd` for longer lists. Keep a single scroll area per page. Retest a fast slide, repeated animal taps and the More and Up arrows on physical tablets.

**Family at home, sculpted seeds and two pianos** — [Captures and tablet checks](docs/review/AT_HOME.md). Built on `eab3a62`. Keep household invitations per garden on this device and separate from album access. No automatic supper guests. Preserve the ten seed markers, touch targets and per-plot mesh reuse. Verify the cottage tap routes, eight-note guide, letter visibility at snowy dusk and single-note footsteps when integrating performance changes. Physical tablet checks remain open.

**Open doors and Christmas songs** — [Game captures, room guide and tablet checks](docs/review/OPEN_DOORS.md). Built on `03fd2d1`. Preserve the numbered doorways, per-garden discoveries and separate carol progress. Keep the additional interiors on demand. When bringing in Claude's performance work, retest the view from each door, the camera inside, returning to a saved room, and two fingers on the keyboard with audio on a physical tablet.

**Painted countryside** — [Overlook, yard and rendering comparisons](docs/review/PAINTED_COUNTRYSIDE.md). The new hedge follows the existing Bellhaven unlock. The sign sits on the outer garden post and the bench and hens have moved west. Test the return tap at the hedge and sustained walking on a physical tablet. Claude's branch also changes the hen sign, valley trees and particles. Keep a single hen sign beside the new ramp, with room to collect eggs and scatter grain.

**Living watercolour** — [Godot comparisons and test notes](docs/review/LIVING_WATERCOLOUR.md). The [portrait study](docs/review/PORTRAIT_STUDY.md) now extends to the whole cast, the cottage and the village. Shared brush texture, clothing UVs and new hair geometry are part of the art baseline. Leave the off-line texture bake out of the load path. When combining the work on `claude/nifty-brown-a73kyb`, compare with current main, keep the painted character meshes and retest movement, audio, first load and frame pacing on a physical tablet.

**The garden at the cottage door** — [Game captures and tablet checks](docs/review/FRONT_GARDENS.md). This includes the Saturday and Christmas work in `eedd5c1`. The child's eight plots are now at home. Keep the old plot numbers, two starter flowers and eight discoverable pouches separate. The map shortcut and nameboard lead to the child's own plot. Miriam still has the letter jobs. Check a physical tablet with a walking pet, a mature garden and large text.

**Saturday and Bethlehem** — [Game captures and playtest steps](docs/review/SATURDAY_AND_CHRISTMAS.md). Built from `d3963d6`. Keep the leaf count available until the child's final answer, then clear that interaction for the day. Saturday choices live in the individual garden and have no timer. Keep the guide quiet between stops. The painted telling and the wooden figures use the same Nativity pages. The scripture retelling still needs editorial and theological review.

**Next seasonal work** — The Easter celebration is still planned. Follow the [Christ-centered Easter outline](docs/ROADMAP.md#easter-morning) and the existing Matthew account in `empty_tomb`. Check the live build separately before taking over.

**Before the menu** — [Download, startup and garden covers](docs/review/OPENING_THE_GARDEN.md#before-the-menu). This follows `5b596c1`. Keep the indexed PNG in the Web release and the animated flower in sync with the native illustration. Check a slow first download, a saved Christmas garden and Less motion on a physical tablet.

**Opening the garden** — [Screenshots and tablet checks](docs/review/OPENING_THE_GARDEN.md). This pass builds on `5b4b0de`. It adds illustrated menus, Parent Garden stationery, chapel figures, icon sheets and the 3D kitten. Keep the shared piece IDs, whole-card touch targets and parent gate intact. Confirm the live revision in current.json. Real tablet timing and feel are still open.

**Painted village** — [In-game captures and tablet checks](docs/review/STORYBOOK.md). This integrates the artwork with the six pockets in the Christmas build `53c9992`. Preserve Calendar, Pets, Map discovery and parent opt-in. Use the latest main for new work. Check the live revision separately. Physical tablet testing remains open.

Claude is taking the lead for the next few days. Use the [active queue](docs/ROADMAP.md#active-queue-for-claude) as the master list. Start with a measured walk to the garden. The old Parent Garden assignment is complete.

1. Run `git status -sb`, `git fetch origin` and `git log -1 --oneline origin/main`. Preserve local work in older sessions. Start new work from current `origin/main` in a separate worktree if needed. A safe example from the repository root is `git worktree add -b claude/tablet-followup ../goodgarden-tablet origin/main`.
2. At handoff, both game branches and [ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) had game revision `90153ea`. This documentation update comes later. Confirm [current.json](https://toshiroplay.com/play/the-good-garden/current.json) before comparing builds. A newer Git commit does not by itself change the game on the site.
3. Read the [tablet baseline and earlier Claude work](docs/TABLETS.md#current-baseline-and-next-run). The two experiments on `claude/tablet-performance` predate the parade camera changes. Reproduce on current code before applying either. Keep each experiment independently measurable. Update: the camera jumps are reproduced and fixed on main in two commits (`cb5a6c4` tree trunks, `8e820a6` a glide for walls). They were published to ToshiroPlay on 2026-12-20 as `2c811fe` (previous build `90153ea`). See the [measurements](docs/TABLETS.md#camera-jumps-on-the-garden-path-2026-12-19-on-6ea6ece). The sky reflection test is still to do.
4. For loading work, trace `Main._with_loading` → `World._ready` → `_load_region`, `_bake_navigation` and `_grow_ground_cover`. Today the game builds all regions up front. Preserve saved positions, named anchors, navigation links, NPC schedules, discovery zones, guide jobs and parade paths. A child may resume in a distant room or arrive by map without approaching on foot.
5. At each stopping point update the active queue with the commit, measurements and remaining risks. Report tested Git revision and live revision separately. Never use real children's data for a test.

Published on 2026-12-22, after the owner's "Publish everything", as `53c9992`: two rounds of work from `claude/nifty-brown-a73kyb`, the branch this work is assigned to.

1. The answer to the second playtest (pets and their pen, the family tree, clear views, the parade round the fountain, the soft glow, the calendar and quiet edges), complete at `f94a536` with 4,621 checks. (Its first half was also pushed to `claude/playtest-round-3`, which now stops at `f6790c8`.)
2. On top of it, Christmas Mode and the calmer guide bird, each with its own section below.

On the live page, a fresh desktop Chromium continued a saved garden, switched Christmas Mode on behind the grown-ups' gate, found it still on after a reload, and began a new garden, without an error. Five updates by another agent followed the same day: three painted ones (`5b4b0de`, `5b596c1`, `d3963d6`), then `eedd5c1` and `224aaa6`, which are described at the top.

The next three sections are the work that came to `main` on 2026-12-23. With it the full suite passes with **5,707 checks**, and 225 activities, 253 days and 10 dialogues validate. Nothing in any of these rounds has been tried on a physical tablet or a MacBook.

## Claude and Codex side by side (2026-12-23)

**Order.** The review branch is on `main` (2026-12-23, after the owner's yes), so there is one line again. Both of us begin from `main`, fetch before every push, and never force one.

**Who leads.** Codex: characters, hair, faces, clothes, light, scenery, textures, paintings and the look of every page. Claude: walking, what a tap means, how soon something answers, sound timing, loading, frames and saving.

**Codex's three requests from [the screen comparisons](docs/review/SCREEN_FIT.md) are done here** (2026-12-23): the browser's download page frames its picture and flower as the game's cover does, the six entrances have a calmer view and answer a tap on the painted door, and the moved props are checked in the combined game. [The answers](docs/review/SCREEN_FIT.md#answers-from-the-walking-and-loading-branch-2026-12-23) have two pictures, what was found about the stripes on the inn's steps, and four things left for the art. The [doorway follow-up](docs/review/SCREEN_FIT.md#the-six-doorways-from-the-path) completes the entrance art. Keep the landing and raised door in `doorfronts.gd` together. The tower passage needs the clearance behind the Golden Inn.

**Files both of us change.** Small steps, one thing per commit, and say it in the commit's title:

| File | What must stay |
|---|---|
| `scripts/ui/toy_keyboard_panel.gd` | `_make_ready` (sounds are unpacked before the first touch), the second finger on the animal buttons, the rim around the keys |
| `scripts/activity/drag_piece.gd`, `drop_slot.gd`, `activity_step.gd` and the boards | `_beside`: a finger between two pieces takes the nearer one that can be picked up; [the shared rules for what a finger means](docs/ARCHITECTURE.md#activities-definition--primitive--world) |
| `scripts/ui/page_scroll.gd` | `_input`: a swipe may begin on a card or a button |
| `tools/web_sound.gd`, `scripts/world/toy_piano.gd`, `autoload/audio_service.gd` | the separate Instruments bus, and the sound keeper's `BREATH` and `ready_at` |
| `scripts/world/body_mesh.gd`, `character_model.gd` | the quick builder and the store of finished bodies; no bone work outside the picture |
| `scripts/world/visits.gd`, `visit_room.gd` | the rooms' own walking map (`Visits.ground`), the side to look from at four doors (`VIEWS`), the tap boxes over wide painted doors |
| `scripts/world/camera_rig.gd` | `arrive`: the view is there in the same frame as the child; a doorstep's own view gives way as the child walks off |
| `scripts/world/regions/*.gd`, `content/world/job_spots.json` | room to walk round each thing, and something a finger can hit |
| `scripts/world/world.gd`, `scripts/main.gd` | the order in which a garden is made ready ([how](docs/ARCHITECTURE.md#getting-a-garden-ready)) |
| `html/shell.html`, `export_presets.cfg` | the scripts in front of the engine; the same framing as `scripts/ui/painting_fit.gd`; the list of pictures that stay out of the download |

**After a change to the art**

- A new or changed shader or material: run `tools/bake_rehearsal.tscn` and commit `assets/rehearsal.tres`.
- Something that starts hidden (an effect, a light): join it to `DrawAhead.GROUP`. Something with a shader of its own that stands in lamplight indoors: `DrawAhead.BY_LAMP`.
- A sound made in code: run `tools/bake_sounds.tscn`.
- A thing to touch: an `Interactable` with its model, not a bare point. The tap is judged by what is drawn.
- `assets/storybook/endpaper.svg` or the rules in `PaintingFit`: make the same change in `html/shell.html`, which shows before the game is there. `tests/loading_screen.gd` compares them.
- The suite counts its checks. Raise `MIN_CHECKS` in `tests/test_runner.gd` when you add some.

**The glove (`ee710e2`) on this branch.** It came in without a clash in the code. A tap exactly where it points picks up the right piece, and one where the trail ends puts it down: 652 of 652 examples, at two board sizes and both levels. In a simulated browser no frame takes longer than 15 ms while it appears or moves, and remembering a gesture costs about 2 ms. Nothing to do.

**Please look at these.** Nothing was redrawn, but this branch changes how some of the art is made or where it stands:

- `body_mesh.gd` builds the same bodies about three times as fast: 101 looks compared, none differs. `character_model.gd` stops moving bones out of the picture.
- The sky's reflection is 32 pixels wide instead of 256, at most 2 steps of 255 apart. The older patch that switches it off (`baf4f77`) was not used, because it dims the picture.
- 29 third-party `.gltf` files lost data nobody used, and the Web release leaves out pictures no material reads (`export_presets.cfg`).
- The feed tub, the farm hens' sign and one valley tree at (−22.7, −1.3) moved a little, a sack stands at the mill, and the crate for the coop's roof stands left of the nest box, so that each can be reached and hit.
- At the farm the silo is turned round, so that its ladder faces a child who arrives, and the Red Barn is entered through its wide painted door. One tree moved 1.5 m, clear of that door.
- `Player._trim_road_detour`, from `9c74993`, is gone: the new walking map does its work. One tap still leads back from Bellhaven (`tests/bellhaven_return.gd`).

**Would make the game lighter:** make the 24 food pictures 256² instead of 1024², give model pictures mipmaps, and take out the 23 catalogue models that no garden uses and old pictures such as `title_valley.svg`.

## Sound, small fingers and saving (2026-12-24)

Built on `be4af82`. [Every number, and what to try on the iPad](docs/TABLETS.md#sound-small-fingers-and-first-openings-2026-12-24-against-be4af82). All of it is simulated; nothing here has been heard or touched on an Apple device.

**Sound.** The separate Piano & pads fader and the prepared samples are as Codex made them. A small keeper in `html/shell.html` watches the browser's sound: when a tablet takes it away (sleep, a call, another tab) it brings it back, and notes that piled up meanwhile are dropped instead of played at once. The sound buttons skip the quiet start of a recording. When the tablet takes a finger away itself, for a gesture of its own, nothing is pressed (`TAKEN` in `tools/web_sound.gd`). Run `tools/check_web_audio.py` on the processed export three ways: plain, `--piano` and `--away`.

**Boards.** A finger beside a piece takes the piece, a tap between two places goes to the nearer one, and a tap on nothing no longer drops what the child holds. The pictures are untouched. The glove's examples still work.

**Long pages.** A swipe may begin on a card or a button.

**Saving.** A setting is written at once to a second place the browser keeps without waiting, and what happens during the quiet moment after an activity is saved too.

**Checked.** The full suite passes with 5,930 checks, and 225 activities, 253 days and 10 dialogues validate.

**First openings.** The map and the chapel are drawn once behind the loading picture. A country room's carpentry is made at the first visit and kept (`country_interior.gd`), so a change to it needs a restart of the game to show. A dashed ring is one shape (`Icon.dashes`).

**Open.**

- A real iPad and the MacBook, for all of the above. The five things to try are in the tablet notes.
- The iPad's silent mode mutes the game in the browser. The game respects that. Is this what the family wants?
- On Settings (a grown-ups' page) a swipe that begins on a slider moves the slider.

## Word cards and the calendar (2026-12-24, on `claude/play-performance`)

Two open points of the round above and a wish of the owner, built on `8c44193`. On `main` since 2026-12-25. [Numbers and a picture](docs/TABLETS.md#word-cards-and-the-calendar-2026-12-24-against-8c44193).

- **The word cards of a letter** (`compose_letter.gd`) share out the whole tray: wider gaps, taller rows, long phrases on two lines instead of in tiny print. The paper gives up a little height for it. A sixth colour keeps two kinds of words from sharing the green. Every letter is checked at both levels in `tests/small_fingers.gd`. A card changes its shape between tray and paper with `DragPiece.reshape`.
- **The calendar** is laid out once beside the screen while the loading picture is up (`CalendarPanel.sample`, called in `draw_ahead.gd`). When it opens, everything drawn on it waits (`waits`) until the page has its size. Something new that is drawn on this page belongs in `_drawn` too. It looks the same as before, pixel for pixel.
- **The cottage, spread out** (the owner's wish: calendar, mirror and bed stood in one clump). Every thing to do has a part of the room to itself now: the bed corner is only for the bed, the calendar hangs in the middle of the back wall, and the mirror stands by the hat pegs near the door. The places are `CALENDAR`, `MIRROR` and `PEGS` in `cottage_room.gd`. The little bookshelf went over the bed, the fern beside the stove, and the pegs half a metre back. Bed, letter, cat basket, rug, table, stove, delivery and windows stand where they stood. The family member at the hearth (`household.gd`) moved half a metre, to stand clear of the mirror. `tests/calendar.gd` checks that nothing crowds anything else.
  ![The cottage before (left) and now (right)](docs/screenshots/cottage_spread_out.jpg)
- **Together with the pinwheel:** the two shift the walking map a little, so the bird may leave the front garden by another gap between the beds. `tests/guide_route.gd` expected one gap and now accepts the bird's own rule (at once when the child is far off, after half a second when nearer).

## Walking, touching and waiting (2026-12-23)

On `main` since 2026-12-23, built on `claude/play-performance`. Every number is from a simulation: [the measurements](docs/TABLETS.md#walking-touching-and-waiting-2026-12-23-against-981ed4e).

**Walking.** The walking map now holds only ground a child can reach (`WalkMesh`), so a tap on a roof, a hedge or the river leads to the nearest spot beside it. When something stands on the way, `WayRound` finds a way round it, and a child who is stuck tries another way before stopping. The invisible walls along the roads have no gaps left. Codex's numbered rooms have a walking map of their own (`Visits.ground`): before, opening a door put the whole valley's map together again.

**Choosing by touch.** A tap is judged by what is drawn under and around the finger (`Interaction.near_tap`, `Interactable.patches`), and of two things close together the nearer one to the finger wins. The thing answers at once: its glow brightens while the child is still on the way. Books, cards and board pieces take a touch beside them too.

**Doors.** Coming out of a room, the view used to stand nearly 2 km away for three frames and then fly to the door, spinning on the way. It is right from the first frame now: `World.settle` changes the light, the name and the framing in the same step as the child, and `CameraRig.arrive` puts the view there. Use `World.move_player_to_anchor` for every such move. Four doors that stand behind their house have a side of their own to look from ([why, and how to move a door](docs/review/SCREEN_FIT.md#the-six-entrances)).

**A held finger.** The view turns at the edge of the farm and of the coast. A finger or an arrow key held on the way in then meant the way back, and the child turned round and round on the spot. A push now keeps its way until it points somewhere else (`Player._pushed`).

**Piano and sounds.** On Codex's keyboard page three small things are new: every sound is unpacked when the page opens, a second finger plays the animal buttons too, and a finger on the wood just above or below a key plays that key. No sound is copied in the browser while a child plays, and the sounds that were worked out on first use are small files now. Run `tools/bake_sounds.tscn` after changing a sound made in code.

**Loading.** While the title is up, `HeadStart` reads the models, a piece at a time and never right after a touch, and `Rehearsal` draws one sample of every material behind the picture, so the wait after the button is shorter. **After adding or changing a shader or a material, run `tools/bake_rehearsal.tscn`**; without it the game still works, but the new material stops a frame when it is first seen.

**Every frame.** People, animals and sounds that are far away or out of the picture do much less. Weather and effects needed no change.

What this means for the art is in [the section above](#claude-and-codex-side-by-side-2026-12-23).

**Saving** is as it was: the same file, six separate gardens, the PIN and the grown-ups' gate. Ten gardens saved by the live game, from day 1 to day 253, open without a problem. When a garden cannot be read, *Save a copy* now says that it was left out.

**Open.**

- A real iPad and the MacBook. Nobody has listened to the horse's nicker or the newly made sound files.
- One walking simulation of this branch broke off inside the engine (`free(): invalid pointer`). It did not come back in 29 repeats of the same walks on this branch, nor in 16 on the live version; most of them ran under load with memory checks or in a debugger. The cause is unknown. If a test run ends that way, keep its log.
- A tap on grass right beside a thing (3–6% of the screen) chooses the thing more often than before, 34% instead of 21%. That is the price of fewer missed things; watch for it with a child.

## An iPad in the browser, saving, and no more long pauses (owner's requests, 2026-12-22)

The family plays on an iPad from toshiroplay.com, in the browser. The owner wrote that touching and holding took them out of full screen, that a message about typing came up, that the garden should save itself and be easy to take along, and that the game still stood still after leaving the house.

**Full screen, updated 1 January 2027.** ToshiroPlay now offers **Fill window** and, when supported, **Full screen** on iPad. Safari can end native fullscreen or show a typing warning. The page keeps the window filled on exit and **Back to page** returns to the guide. See [the tablet notes](docs/TABLETS.md#on-an-ipad-from-toshiroplaycom).

**Typing.** No text field of the game ever opened a tablet's keyboard in the browser: not the child's name, the letters, the family tree or the PIN. `scripts/web_typing.gd` lays a real, see-through text box over every `LineEdit`, which takes the touch and passes on what is typed. A new field needs nothing else. The engine tries to take the keyboard back ten times a second; the script stops that too. Fields have a paper look now (`UiStyle.build_theme`).

**Saving.** It always saved after each thing a child did. Now it also saves about once a minute on a walk, before the pause menu opens, and when the page is put away or closed (`Main._save_walk`, `_save_before_sleep`). A small **Saved** sign shows above the backpack, once a minute at most, and Pause says whether the last save worked. In a garden with months of journal pages each save took 20 ms, felt as a small jerk after every action; it takes about 5 now (`scripts/kept_text.gd`).

**A copy to take along.** `scripts/ui/garden_safety.gd` is now **Save or bring in a garden**: two clear things to do, and the PIN underneath. It opens from the title screen, from Pause (**Save a copy…**) and from the grown-ups' settings, always behind the gate. A tablet hands the file to its share sheet, a computer downloads it. A garden can only be brought in from the main menu, always into an empty spot; from inside a garden the page saves it and goes there. The file itself is the same as before, so old copies still open.

**The pauses had two causes.** *Drawing:* a browser builds the program for a material the first time it is drawn, and the game stands still for it. Some 26 of them came in one go, about eight seconds after leaving the house: more than half a second even on a fast computer. `scripts/world/draw_ahead.gd` now draws the places nearest home, in both of the lights they may need, while the loading picture is still up, together with everything that is hidden at first (hearts, rain, the light under a tap). Join a new effect that starts hidden to `DrawAhead.GROUP`; `tests/draw_ahead.gd` names any that is missing. The browser no longer draws everything twice either (`depth_prepass`), which halves the drawing commands, and it skips the four programs per material that the engine builds but this game never uses (`html/shell.html`).

*Sound:* Godot 4.3's code for browsers copied a whole recording for everyone who played it, 30 MB for the river, and copied it once more each time a loop came round. With seventeen pieces of water in the valley that was a small stop about every second for as long as the game ran, and over 500 MB of memory on the tablet. `tools/web_sound.gd` mends the exported page and `tools/build_web.sh` runs it, so a build made by hand from the editor doesn't have it. The chapel's quiet tone and the bells, which took up to half a second to work out when first heard, are small files now (`AudioService.KEPT`). [Numbers for both](docs/TABLETS.md#the-first-minutes-in-a-browser-2026-12-22).

**Loading is a third shorter in a browser**, 21 seconds instead of 32 on a slow computer. The engine reads every small shape back from the graphics card before it joins them, 54,500 times, and a browser stands still each time. `html/shell.html` remembers the small ones and answers itself ([how, and the proof](docs/TABLETS.md#opening-a-garden-2026-12-21-on-27a60d8)). Keep that page's two scripts in front of the engine when you change it.

**Try** on the iPad: leave the house right after loading, talk to Miss Miriam and open the bean row; lock the screen in the middle of a walk, come back and look where the child stands; save a copy to Files and bring it in again.

## Broken signs, the pets' page and people in the way (same round, 2026-12-22)

**A sign to mend at every pen.** Hen, pets, pig, horse, sheep and cow in the valley, eggs and milk on the farm. Each hangs in pieces from the first day: two planks askew on one nail, crooked letters with the last one in the grass, and a wooden cut-out of the animal slipping off the top. The child puts the word back sound by sound (sh-ee-p), the sign springs upright, the pen's animals come to the fence, and then she paints it a colour of her own. The letter of day 2 asks for new boards, and its job at the bench now mends the hens' and the pigs' own signs, so there are never two. **Things I've Found** lists the signs that are mended and says where the others stand; the valley's six earn a star, and the farm's two join when its road is open. An older garden finds every sign broken. `scripts/world/pen_sign.gd` has the list `PENS`; how to add one is in [the design notes](docs/design/PLAYTEST_FUN.md). The nicker of the horse is a new recording that nobody has listened to yet.

**My pets is a page with pictures** (backpack → **Pets**): six cards, a page for each pet with one big button for each thing to do, and nothing that scrolls. The same notes say how it is laid out.

**The child walks round people.** Whoever stood on the way ended a tapped walk: past somebody in the way, 89 of 306 random walks stopped dead, and steering straight at a post held the child in 71 of 240 tries. People aren't on the navigation map, because they move about, and the engine stops a body when it heads almost straight at something. Now a tapped walk passes them on the nearer free side, and whatever the child touches turns the movement along it (`Player._step_round`, `_feel`). None of 590 walks stops any more. This may have been part of what was hard on the MacBook in the first playtest. The checks are at the end of `tests/touch_routes.gd`.

**Try:** mend the sheep's sign and watch the lambs; on the farm, tap the MILK sign while Mrs. Hannah stands on the path; steer along a fence and round a tree with the arrow keys. Pictures: `docs/screenshots/signs_*.jpg` and `pets_card_*.jpg`.

## Christmas Mode (owner's request, 2026-12-22)

A switch for the grown-ups: **For grown-ups → Settings → Christmas → Christmas Mode** (`christmas_mode` in `Settings`, off by default, for every garden on the device). It dresses the whole valley while the normal game goes on. The day, its letter, the jobs and the garden don't change, and switching it off brings the valley's own season straight back, even in the middle of play. `scripts/christmas.gd` says who reads the switch.

What the child finds:

- **Snow** lies everywhere and falls softly, on any day of the year. It never rains.
- **Houses, stalls, lanterns, the bridge, fences and the pets' pen** have garlands, wreaths, bows and warm lights (`christmas_town.gd`). So have Bellhaven's gate, the monastery and the ship, and a small lit tree greets the child at each far place.
- **A big tree on the square** (`christmas_tree.gd`). The child hangs twelve ornaments from the crate beside it, one tap each. Every one brings the next line of "Jingle Bells", the twelfth lights the star, and after that a tap makes the lights dance. What hangs there is kept in the garden.
- **At home** (`christmas_home.gd`): stockings, a little tree, and a present to open each day. The first holds a warm red hat, which stays in the wardrobe afterwards. The next twelve hold ornaments for the little tree, and after that there is a gingerbread friend.
- **Snowmen** in the yard and by the square (`snowman.gd`). Wave, and the hat hops. On a Saturday the child builds one with the friends by the pond.
- **The manger** by the chapel (`crib.gd`), with a card to read. A quiet close-up, like the stories inside.
- **Woolly hats and scarves** on the neighbours, a red ribbon on every pet, a scarf on the bluebird, and Christmas words from Pip, Tom and Rosie.
- **Carols** instead of each place's own tune, by turns (`MusicBox.CAROLS`): Jingle Bells, Deck the Halls, Joy to the World, We Wish You a Merry Christmas, The First Noel, Silent Night, Away in a Manger and O Christmas Tree. All are old tunes, written out as notes like the rest of the music.
- **The title screen** has its own snowy picture (`title_christmas.gd`), drawn from 16 KB of text.

There is no Santa figure: the heart of it is lights, giving, carols and the manger. That was my choice. The owner was told before publishing and left it so.

**Different on purpose.** A rainy day is a snowy one. Every Saturday is for the snowman, instead of the picnic or the kites. Butterflies, bees and drifting petals stay away. The neighbours, the children, the fireflies and the farm animals go by the day's own snow (`Days.winter_snow`), so there is as much to do as ever.

**The manger card** is new wording from Luke 2. The owner had it to read before publishing. It hasn't had the review that the chapel's other drafts also wait for: "Mary wrapped her son in cloths and laid him in a manger, where animals feed. That night, shepherds came in a hurry and found them: Mary and Joseph, and baby Jesus in the manger."

**When you add something to the valley,** keep it clear of Christmas. `tests/christmas.gd` puts out every keepsake the chapel's stories leave, turns the switch on, and checks that every road, path, parade, view and place to stand is as open as without it. It found the manger standing on the Mustard Seed's shrub and the child hanging ornaments from inside the merry-go-round. The flour cart moves up the road for the big tree and mustn't be hidden: some days the child packs it. A new house gets its lights from one line, `Christmas.house(root, shape)`. Decorations are built in code: `Trimmings` puts any number of garlands, bows and presents into one mesh, and `FairyLights` draws any number of bulbs in one call. They need no download.

**Found on the way, and fixed for the whole year.** The trees on the far hills were inside out, so they were lit from below and never white in winter. The rabbit's bush and the fig tree stayed green in the snow, because small props are baked with the clothes' material, which takes none (`StaticBatch.bake_accessories(root, true)` for one that stands outdoors). The piglet's collar sat inside its neck. A caption after a shorter one stood in a box three lines tall. A bird riding on the child's head would have sunk into a new hat in a browser, because a merged mesh can't be measured there (`CharacterModel.dress` measures first). Sparkles with the sun behind them went brown over snow. The big button kept its first words while a snowman grew, because it only looked again when a fact or the thing in reach changed; now it looks after every tap.

**A slow device keeps its daylight.** When the frame rate stays low the world drops its real-time shadows (`frame_budget.gd`, level 2), and until now the sunlight mostly went with them: every place was 21–27% darker and the snow was grey. The engine adds shadowed sunlight to the finished picture as a layer of its own, which comes out much brighter than sun and sky mixed in one go, and all the colours are made for the first way. `World._without_shadow_pass` works out the sun and sky that look the same, so the difference is now at most 5% ([numbers](docs/TABLETS.md#daylight-without-shadows-2026-12-22)). The live game still has the dull version.

**The Saturday snowman** (`saturday_fun.gd`, on any Saturday with snow) was built behind the child's back and looked plain beside the new ones. Now a small snowball lies ready from the start and grows as it rolls. Tom lifts the middle, Pip the head, and the child steps up to a helper's place from which everyone can be seen. He gets a hat and a scarf like the others, likes to be waved to, and stays until the snow goes or the friends build the next one (`play.snowman_day`).

**Try** the switch in the middle of a walk, the big tree from the first ornament to the star, a present on two mornings, the snowman, the manger with text size 1.6, a Saturday, a Sunday at the chapel, **Less motion**, and turning it all off again. On the lightest setting it adds at most 19 draws to a view and up to two fifths more triangles ([numbers](docs/TABLETS.md#christmas-mode-2026-12-22)). Pictures: `docs/screenshots/christmas_*.jpg`. Not yet seen on a real tablet: how it runs there, and whether the snow is too bright in sunlight.

## The bluebird glides, and a soft light shows the way (owner's request, 2026-12-22)

The owner found the guide bird jagged and its arrows jarring. Both were true: whenever the child stepped aside the way was worked out again and the bird put on the new one. On one walk from the letter to Miss Miriam that happened 17 times, and seven times the bird jumped, once by 3.15 m.

Now (`scripts/world/guide_bird.gd`) the bird keeps its place and its speed whatever happens to the way, and drifts over to the new one. It flies a few steps ahead of the child, flaps and glides, and leans into the bends. When the child stops it waits, looks round and beckons. Small steps aside no longer change the way; a real detour does (`STRAY`). The way keeps to the middle of doors and gates. On the same walk it never moves more than 0.09 m from one frame to the next.

The arrows are gone. A warm ribbon of light with soft edges lies along the path (`guide_ribbon.gd`), and small lights drift along it the way to go. It comes up gently ahead, melts away behind the child, and when the way changes the old light fades while the new one comes up. With **Less motion** the bird sits still where the way goes on and the light is even.

The flat yellow disc where the child taps to walk is now a small pool of the same light (`tap_light.gd`). It opens like a drop on water, lies on the real ground (the bridge used to hide the disc), and melts away on arrival.

`tests/guide_route.gd` walks the way and measures the bird's largest move. Walk from the letter to the garden, step aside, turn back, and stop for a while. Pictures: `docs/screenshots/guide_*.jpg`. On a real tablet, check that the light shows on pale paving in bright sun.

## The calendar, and ways that aren't open yet (playtest follow-up)

A five-year-old kept asking about places they couldn't go to. Two changes answer that.

**The calendar** (`scripts/ui/calendar_panel.gd`, words and rules in `scripts/almanac.gd`) opens from the page on the cottage's back wall (`scripts/world/wall_calendar.gd`), the backpack, and the day in the corner of the screen. Across the top a little road runs through four seasons with the child standing where the garden is now. This week is seven squares: days gone by keep their journal stamps, today is golden, days ahead are fainter with a moon for each sleep. Next week is fainter still. Nothing past next week shows, and a day is never called missed. Festivals, Saturday fun, parades and new roads get bunting, and **Coming up** shows the next one. A tap on a day tells about it, and reading aloud says the same words. A new road is "A new road opens!" the week before, and has its name only in the week it opens. Try days 1, 19, 22, 47, 82 and 89, a Sunday, text size 1.6 and **Less motion**. Name a new big day with `"event"` in its day file (see the content guide). Checks are in `tests/calendar.gd`.

**Closed ways look like the rest of the valley's edge.** Before its day a road isn't painted, its signpost isn't up, nobody walks along it, and flowering bushes grow across the gap where a fence used to stand (`Roads`, `Roadside`). Bellhaven is a pale shape in a mist (`gg_mist`), and the watchtower and cottages on its road wait too. The wide map names only open places, plus one faintly when its road is on the calendar. On the morning a road opens it is simply there, and once the day's work is done a small picture points to the new sign. When Friday's parade opens the road to Bellhaven, stay in the square: the mist rolls close, then lifts from the city as the road draws itself out. Days 57–63 matter: the coast road is open only as far as the monastery's turning, and its first sign says so. See `tests/quiet_edges.gd`. Pictures are `docs/screenshots/calendar_*.jpg` and `edges_*.jpg`. Not yet seen on a real tablet: whether the faint squares are easy enough to read in bright light, and the mist's cost on a slow one.

## Clear views and a parade round the fountain (playtest follow-up)

The play camera follows from about 8 m south of the child (or from the side a far place turns it to). Trees there hid the work: a red twisted tree filled the view of the hens, groves on the valley's south edge stood behind the coop and the garden, and ring trees covered the mountain sheep pen and the monastery orchard. Those trees moved to the back or the sides: the valley's south-edge groves stand out beyond the lens (`SOUTH_GROVES`), and far places slide any tree that would hide a job, an animal or the arrival patch along its edge (`FarRegion._open_views`, `Region.hides_view`). `tests/view_clearance.gd` checks every outdoor spot from the camera's real angle and names any tree whose crown or trunk gets in the way. It also walks every path in the valley and fails if one tree fills more than a tenth of the screen: eight did, most of all the red tree, which had moved from the hens to the pond path. It now shows over the bakery's roof. Two trees children hid behind became big flowering bushes ("the big bush", "the bush by the hens"). Props now carry their catalog id as `prop` meta for that check. Before and after pictures are `docs/screenshots/views_*_before.jpg` and `_after.jpg`; `behind_*.jpg` shows the path behind the cottage and `stone_*.jpg` a skipping stone.

A second look, with the child standing at each of the 193 things to do through the year, found what the numbers missed. The two trees in the yard (one stood in front of the pets' sign), the one at the picnic, the one by the acorns and the red one west of the chapel moved (the most any tree now covers there, or anywhere in the pen, is a tenth of the screen, and the test says so); no hill tree is planted close to the south of a road (`Forest.fills_road_view`); and leaves that crowd the lens fade (`lens_cut` in `shaders/see_through.gdshaderinc`). Behind the cottage and the chapel the camera used to slip over the wall into the roof and show the rooms: now it stops at the roof's back edge (`MeshKit.LAYER_ROOF`, for the camera only). It starts in half a second early on a walk (`CameraRig.FORESIGHT`) and leans less toward the destination from close by, so the child stays in the picture. A new house needs solids up to its ridge or a `LAYER_ROOF` box along its back. The flower beds along the cottage's east wall and back corner aren't only for show: they keep a tapped walk on the path, clear of the eaves. Mr. Silas's hut turned its door to the path and the camera.

**Trees step aside.** Wherever the child walks, a tree standing between the lens and the child leaves the picture, all but its shadow and the foot of its trunk (`steps_aside` in `shaders/see_through.gdshaderinc`; `Region.steps_aside` is the same rule for the checks, so change both). Only a small round hole used to open, and a few steps from something to do a crown could still cover up to 97% of the screen. The most is now 31%, at one spot, and `tests/view_clearance.gd` also looks from three metres off on every side of each thing (`NEARBY`). It works for the kinds in `Region.TREES`, each drawn round its own foot, so never merge them into one mesh. The hills' trees don't do it. The windmill, which stood in front of the cows' gate and squeezed the camera in until only the cow's legs showed, now stands behind their field. After moving anything solid, remember saved games: one saved where something stands now opens on the nearest open ground (`World._open_spot`). Walk through the grove behind the chapel, and to the cows, the pigs and the horse. Pictures: `views_cows_*.jpg`, `views_pigs_*.jpg` and `views_grove_*.jpg`.

What a tap sets going must be in the picture too. The ground shows to about 3.6 m south of the child, less the buttons. The hens' grain used to fall in front of the coop, off the bottom of the screen for a child who came along the path. It now falls beside the bin, and they run for it (`hurry` in `Wanderer.visit`). A skipping stone flies toward the camera, so the view rises over the water until it has sunk (`StoneSkipping.WATCH`; a framing's `beyond` looks past the child), and Pip waits for the count to be read before he speaks. `tests/view_clearance.gd` checks both. Feed the hens from the cottage door, and skip a few stones, once with **Less motion**.

The chalk pictures stand evenly round the fountain (`parade_route.gd`: `LOOP`, `FESTIVAL_LOOP`, `pictures()`), starting from the sun on the south side. Each finished parade adds one more, up to eight (a moon and a fish joined), and the spacing adapts to the count. Festivals use all eight on a wider loop that reaches between the stalls. The market stalls moved out to x ±5.6 and the square to an 8.4 m radius to make room. Passers-by no longer stop on a picture (`Wanderer.keep_clear`), and the signpost at the bridge stands further west, out of the view of the square. Lead a weekday parade on days 1, 2 and 3 and a festival on day 167, and check that the friends and animals follow round the fountain, not through it.

## A bigger pets' pen

The pets' pen at home is twice the size (5 × 4 m) and stands further north-west, so the play camera sees all five animals over the fig tree and past the orchard row while the child stands at the gate. The houses form an arc along the back, the sign is on the east front corner post, and a pet named at the gate walks to its house. Its cost is in [the bigger pen](docs/TABLETS.md#the-bigger-pen-december-2026). Pictures: `docs/screenshots/pen_bigger_before.jpg`, `_after.jpg` and `pets_pen_full.jpg`. The names on the boards are `Label3D`, made to fit (`PetPen._write`). Don't use `TextMesh` for words: it can't fill W, g and sometimes m in the game's font, and "Maggie" came out as "Ma ie". Check on a tablet that the names read clearly.

A bird that walks along rides on top of the child's hair or hat (`CharacterModel.perch_position`, measured from the model each time the outfit changes). On the shoulder the hair hid it from every side.

An animal whose kind isn't home yet may offer to come along after a pat: a bubble with a cottage and a heart floats over it for eight seconds (`scripts/world/pet_invite.gd`), and flies off toward home when it's tapped. It takes the place of the round picture, so there is only ever one. It is flat and must turn to the camera: give a node its `face_camera.gd` before it joins the scene, because a script added later never runs. (That slip left the bubble edge on for a while; `tests/pets_pen.gd` now checks it.) Pictures: `docs/screenshots/pets_*.jpg`.

## Finishing a job (playtest follow-up)

A five-year-old wanted clearer feedback on finished work. The finishing card (`scripts/ui/done_seal.gd`) now names the work, from the activity's `achievement` line or its journal line told back as "you". It shows the next job on the letter, or "Today's work is done — time to play!". It adds a stamp to the day's journal page, golden until the journal is next opened. A soft chime and a puff of petals greet it. It has no button. It fades after about 4.6 s, or sooner with any tap, key or controller button, and the press still reaches the world. It moves away when a caption, the prompt or a menu needs the space. With **Less motion** the card holds still and there are no petals. Read-aloud says the work and the next job. The HUD says the day is done after the card. Plant the beans on day one, set the table, then feed the hens. Try a tap during the card, **Less motion**, text size 1.6 and read-aloud on a real tablet. Screenshots are `docs/screenshots/celebration_*.png`; see `tests/celebration.gd`.

## Soft glow, one picture, done for today (playtest follow-up)

The gold gems over everything are gone. Things on offer a few steps away (at most six, in sight) glow softly: an animal along its own outline (`shaders/offer_glow.gdshader`, an overlay on its meshes, a few hundred triangles), and a person or a thing from a soft light just behind them (`shaders/offer_halo.gdshader`, two triangles; a person's outline would be some fifteen thousand drawn again, and scenery meshes are merged). Something hung on a wall (the calendar, the dress-up pegs) gets a flat gold edge instead (`Interactable.on_wall`, `shaders/wall_glow.gdshader`). Only the thing in reach shows a small picture of what a tap does (`scripts/ui/focus_badge.gd`). Both go quiet once the thing is done today (`Interactable.done_today()`): used once (the grain scattered, the picnic joined, an animal petted), its job fact or activity finished today, or a friend greeted. The big button at the bottom rests too once a job is finished (`finished_today()`), while petting, seats and people keep theirs. Done things still work: petting again and again is fine. While the child carries flowers only friends without flowers today glow, and sitting down at the picnic again is one happy line, not the whole picnic. Small animals are never cut away by the camera's see-through (`stays_whole` in `storybook.gdshader`, set by `Style.no_snow(root, true)`): it used to take the head off the hen being petted, right in front of the child. Cows, horses and deer still open up. Things glow over a fence or a low wall (`Interaction.OVER_FENCES`), so the animals in their pens show from outside; a house or a high wall still hides them. A friend playing hide-and-seek gives no light until the child is right beside them (`Interactable.from_afar`). The outline is 20 mm whatever the model's own units (`docs/screenshots/glow_every_animal.jpg`); check any new animal model there. Both lights are blended over the picture, not added to it: gold added to grass comes out lime green, and on a white hen it doesn't show.

Where the child stands beside a thing (a table, a stall, a feeder), call `Interactable.round_thing(middle, size)`. The light then follows the thing's own outline, a little stronger and with a deeper gold rim, because pale gold vanishes on a sandy path or a cottage floor. The picture floats over the thing and a tap on the thing counts, which matters for high ones: the ground behind a bird feeder's roof is metres away. Give it the solid part. Thin stems and open wheels let the light through as a patch, so the saplings light their crate and the mill lights the stone its wheel turns on. Pass `false` last where friends sit round it (the picnic, the Sunday table), so a tap for a friend isn't caught. Job spots without a prop get a low patch of light on the ground.

The picture comes from the prompt's words (`scripts/ui/prompt_icons.gd`), matched from the start of a word. Every job spot must have one that isn't the plain hand; a test names any that don't. The journal's stamps and the guide bird use the same words, so after a change compare both. Seats have no light, so a meal must not match "sit". Only "Go in…" counts as a door that needs an exact tap: the fallen "leaves" used to be a door to "leave" by.

Petting puffs round, wobbling hearts from a pool of eight (`scripts/world/heart_puffs.gd`), made larger the further the camera stands, so they show from the play camera (at their own size they were some 3 mm on a tablet); scattering grain and picking flowers puff gold sparkles. Feed the hens, pet a hen several times, pet a second one, then go to a Saturday picnic, give Pip a flower and sit down again. Try **Less motion**. See `tests/glow_and_done.gd` and `docs/screenshots/glow_*.jpg`. After a reload no animal of a kind petted today glows until tomorrow (the garden remembers the kind, not which lamb). Glow on physical tablets is unchecked.

## Shared family tree and picture post

Use pretend names in two isolated garden slots. Check **For grown-ups → Family** from both gardens. Connecting once should suffice. Send from one, reopen the other, check the incoming card, disconnect and reconnect, and check old cards stay hidden. Create a relative linked to another relative, then rename the first one. Check the memory and the link survive, and that a restored copy has no sharing permissions. Watch for browser settings persistence. Tree data and permissions stay outside garden backups.

### The picture tree and the great oak

Backpack → Family → **Our family tree** is now a picture (`scripts/ui/family_tree_view.gd`). The child stands at the foot of the trunk (their gardener, drawn once, or a seedling). Each relative is a round leaf with their initial and name; someone remembered is a pale blossom. Generation comes from the role and the person they hang from (Parent/Guardian/Aunt/Uncle +1, Grandparent +2, Great-grandparent +3, Sibling/Cousin/Other +0). Older generations sit higher. Each person sits over the one they hang from. With two parents, one parent's family grows on the left and the other's on the right. Brothers, sisters and cousins sit on low side branches. A crowded generation wraps onto more lines and a tall tree scrolls. Arrows and Tab move between people. A tap opens their page. With reading aloud on, focus or a tap says the name and relation, the same way the album's name buttons always spoke typed names. When the tree is shown in a garden, the great oak in the Grove (`scripts/world/family_oak.gd`) gets a lantern per person and a blossom per remembered person. Its "Look at our family tree" opens the album straight on the tree (`Main.open_family_tree`). The oak shows no names. Its hangings are two merged meshes with no shadows: +6 draw calls in the Grove view, including the prompt's marker. Check a tablet with 1 and with 30 people at text 1.0 and 1.6. Screenshots are `docs/screenshots/family_tree_*.jpg`.

## Touch, music and the growing parade

Test drag and release over the HUD as well as taps at the edges of the screen. In Pause, try Take me home and check the same day resumes. The gate checks in `tests/touch_routes.gd` use three approaches per barrier. Also try the seven room exits and a tablet in landscape.

Test days 19, 33, 40, 47, 54, 61 and 68. With all pictures visited, the second tap on the sun starts an automatic circuit. Confirm the new destination appears in Backpack → Map → The wider world only after the return. Check an early visit to the farmhouse or library, too. Interrupt the loop on a different run by tapping the ground. The child should continue to that point with normal collisions restored. The story calendar is unchanged.

On separate dry weekdays finish the chalk parade and watch the square gain pictures. Try days 82–83, 166–167 or 250–251 after petting animals. Tap the sun again at the end. Follow all seven regional songs back to the square, then try leaving mid-march by tapping the ground. Check that the villagers resume their routines and the child can explore that region. On day 19 finish once to open the Wilderness and lead again to watch the butterflies. Open Music from the backpack, try Listen, finish a song, and reopen the garden to check the new song remains available.

## Bellhaven gate and signposts

Before day 50 walk north from the fountain until the flowering bushes stop you. Tap just below the child to come back. Test the middle and both sides without using keys. Check the view of the village road by the low stone wall and the signs at the cottage fork, stone bridge and chapel. The sign to Bellhaven goes up when the road opens. The way must still stop forward travel. See `tests/bellhaven_return.gd`.

## Grown-ups' pages

Try the steps in README with two gardeners. Give one older work and a note, switch to the other and reload. Check the first child still has their weekday note and Sunday stays clear. Use isolated fake saves for testing. The original garden still occupies slot 1. Run the full suite including `tests/family_gardens.gd`.

The title offers **Bring in a garden** even before any garden exists; the parent PIN is on the same page. Exercise the PIN with a disposable browser profile, never a real family profile. Test a saved copy on a fresh profile and verify the child in it can open the next letter. Reuse `ParentPanel.show_gate` for parent extensions so both PIN and hold work.

### Learning and time controls are integrated

Claude’s `954a82b` was integrated with adjustments in `8804e02`. Do not reapply the old branch. See [integration notes](docs/family-controls-integration.md) and `tests/family_controls.gd`. Verify the optional daily limit waits for a safe break, the parent gate protects extensions and a sibling’s garden keeps its own time.

## Listen and take a seat

- Walk from the cottage to the seed beds, the river and the market. Linger in each place for a few seconds. The music should finish ringing before a new tune starts. Try the same trip at dusk. At the prayer garden the first fireflies bring up the sound of crickets. Step inside the chapel, turn back and try it again on a rainy evening.
- Try the left stool at home, a pew, a bench by the fountain and the flower patches by the pond, wheat and bird feeders. **Stand up** or the usual interaction key returns to the original spot. Check **Less motion**, sitting with a bouquet and leaving the game while seated.
- Approach the altar along the aisle and choose **Sit quietly**. The child should settle on the cushion with the candles, altar and whole cross still in view. Try with the camera pushed close to a wall too.
- On day two set the table. Miss Miriam sits on the right. Greet her, reload during supper, then leave the cottage and come back. She should return to her garden after the visit. Check her bread delivery and the Saturday picnic on later days.

## A walk from morning to dusk

- Finish the bean row on day one. Rest, walk up to Miss Miriam and pause without tapping. Once any caption clears, she notices the new sprout. The child tries her gesture. Move away, return or reload that day and listen for repeats. Try giving the same friend flowers on two different days.
- Water a flower in one of the eight raised beds in front of the cottage on three days. The next clear, warm morning, wait for the blue butterfly. Pick the flowers while it is visiting and pause with the bunch. Try the prayer garden flowers and the child's bean blossoms too.
- On a clear evening, wait a few seconds in the clover outside the cottage, beside the eight beds or at the prayer garden bench. Look for a heart, flower and cross. Move to scatter the lights. Choose **Sit quietly** at the prayer garden. The cross should fit above the bench and sitting should leave no journal entry. With **Less motion**, the pictures hold still.
- Evening follows the last job. A day without a letter turns golden after three minutes of exploring or sitting in the world. No work or play closes at sunset. Continue a finished day and check that the light stays gold without replaying the celebration.
- Walk from the market to the sheepfold on a tablet and check the lambs start moving before they enter view. In a controlled Balanced market view, 3 of 25 farm animation players were active and distant passersby used 74 movement updates in eight frames instead of 272. These counts vary with camera placement. Check real hardware for frame pacing.

## Check this release

- In the browser, tap inside the title screen and listen for the meadow. Start a garden and check the page turn, footsteps and a few bars of music. Leave **Read words aloud** off. Run `python3 tools/check_web_audio.py` on a local export to check the signal going to the speakers.
- Try **Automatic** on a tablet. Walk from the cottage to the garden and across the village. Automatic can reduce 3D resolution, distant foliage and shadow work during sustained slow play. The UI stays at screen resolution. **Full** opts out. Compare the same walk on **Light**.
- Open the journal, chapel window and a table activity. On Balanced and Light each keeps a still view behind the controls. Close each one and check that the live world returns. On the window, select all eight petals with touch and arrow keys. Look for one ring aligned with the long axis. **Keep it** saves and **Back** discards a draft.
- In a disposable browser profile, reopen a garden from the previous release. Read the letter and close immediately. Reopen in the same profile and verify the journal. Repeat with a new discovery and the last item on the supper table, before pressing Done. In a second tab with an older garden open, make sure a focus change cannot replace newer progress.
- Five fixed 1024 × 640 Balanced views using Godot 4.3 Compatibility submitted 2,903,335 primitives in total, down from 3,779,748 in 2f7282e. These are renderer counters from a short run of `tools/perf_probe.tscn` on software graphics. Physical tablet frame pacing and suspension tests are still needed.

## Check the live game

- A push to Good Garden creates a candidate build. The live [ToshiroPlay revision](https://toshiroplay.com/play/the-good-garden/current.json) changes through a separate [release workflow](https://github.com/Dsoto1/toshiroplay/blob/main/docs/playtests.md). Verify the exact commit before testing. Keep browser storage intact.
- Continue a garden from the earlier Web release. The untouched first save beside the bed should now start by the letter. Other saved positions should stay put. The old device settings wrote every default, so a family who wants read-aloud must enable it once.
- Read the letter and follow the bluebird through the doorway. Pause at the gate. The bird waits at the end of the marked path. Try **Less motion** and **Show the way**. After planting, the note points home. Try setting the table early on another run.
- Check window trim and the rug while walking across the cottage. The floor bands meet edge to edge. In word activities, tap the picture for its name with the voice off.

## Meet the neighbours

- Walk up to Miss Miriam with her basket, then step away and visit again.
  She should open her free hand once on approach and look down at the child.
  Compare Captain Mara's salute with Pip adjusting his spectacles. Try
  "Less motion" to check that the large gestures stop.
- Each villager keeps a `person` key across locations. Match that key in
  `villager_faces.gd` and `villager_motion.gd` when adding someone new.
  The 14 main characters have individual greetings. The other 18 share
  gestures with varying timing, posture and stride.
- The gardener stands about 1.18 m tall before hair or hats. The mirror
  and village use the same child skeleton. Use `eye_height()` for gaze
  and `hand_position()` for held objects. Check shoes, sleeves and the
  kite string if you adjust the proportions in `body_mesh.gd`.

## Meet your gardener

- Begin a new garden. Choose a look, tap the child to wave, drag to turn,
  and try a nickname or leave the field empty. Walk to the mailbox and
  read the first letter. Say hello to Miss Miriam and open the journal.
- In an existing garden, use the standing mirror by the hat pegs. Go back
  to discard changes or keep the look and reload. Old saves keep the
  shirt and hat from the peg. Clearing the name restores ordinary greetings.
- `scripts/child_profile.gd` owns the saved fields. Use the nickname for
  display only. Keep it out of narration, saved letters and reports.
  After changing model choices, regenerate the button pictures by running
  `res://tools/gardener_choices.tscn` in Godot with graphics enabled.

## Take a story for a walk

- Try **The Lost Sheep**. Pause at Luke 15:5, lift a figure, go Back and
  open the verse. Let the shepherd carry the lamb. Finish packing the
  box, then look for the clue on the journal postcard. The butterfly
  visits the little lamb beyond Miriam's garden. Pet the lamb and stroke
  its wool to see it nuzzle and hop.
- At Zacchaeus's tree, shake down a fig and slide the basket beneath it.
  Let another one fall and pick it up. Share five with the bluebird.
  Look for the same bird on the fence by the child's eight seed beds.
- Rest and look for a blue feather beside the beds. Plant the seed in its
  own painted pot. Water for flowers tomorrow, or wait two mornings.
  Share a cutting through the note or a conversation with Miss Miriam.
  Her cottage blooms two mornings later, when the bird brings two young.
  On the third morning look for a bee outside the bakery. Check the
  Zacchaeus postcard along the way. See `tests/blue_flowers.gd`.
- After petting the lamb, ring the bell from **The Good Shepherd**.
  Stroke the visitor. After feeding the donkey, walk away, return close
  to its stall, then walk towards the well. It follows a few steps.
- Walk away and come back after petting the lost lamb. It bounds out to
  meet the child. Try petting it where it stops, then check its postcard.
  Each of the 16 discoveries remembers play across saves. All also work
  from the large action button or keyboard.
  See `tests/story_discoveries.gd` for input, replay and Less motion checks.
- All 16 stories have a corresponding village scene. The 46 moments use
  the existing CSB readings and local narration. Test a device voice and
  silent reading, Less motion, and an older garden with prior visits.
  See `docs/design/CHAPEL_ATRIUM.md` and `tests/story_moments.gd`.

## A walk through the village

- On a dry morning, pause by Miriam, Tobias, Amos or Ruth. Watch (G or X)
  follows their work up close. Gifts, conversations and scheduled visits
  still come first. Try giving flowers and going straight to bed, then
  look for Miriam watering the box the next day.
- On day 1 spend about a minute outdoors near the garden gate. Leave
  the path clear so Tobias can cross the bridge. Interrupt him on the way
  to talk, then follow the loaf into Miriam's basket. Continue on the
  same day to see it there. The round runs on Mondays, Wednesdays,
  Saturdays, mornings after rain and days the child helps in the bakery.
  Rain, snowfall, special placements and unfinished bakery jobs take priority.
  On day 3 help fill baskets, then speak to Miriam after the delivery.
  See `bread_delivery.gd`, `share_bread.gd` and `tests/neighbour_visits.gd`.
- Pause south of the fountain to watch Pip, Rosie and Tom pass the
  patchwork ball. Watch shoppers exchange greetings on the north side.
  The children also demonstrate a parade on dry weekdays. Start on the sun
  south of the fountain and cross the heart and star in either order.
  Walking away ends it. A hide-and-seek letter takes priority.
- Leave chapel on a dry Sunday and sit at the long table. Listen for a
  question and reply about the meal. Stand up during a line to verify
  that the conversation stops and friends return to normal play.
- Wait in the clover outside the cottage. Look among the cabbages. Visit
  the bluebirds beside the bridge, offer a twig and return on two later
  mornings. The eggs wait for the first return even if days pass.
  These encounters use journal entries and leave the letter alone.
- Try day 17 for umbrellas, roof drips and puddles. Compare the following
  morning and Less motion. On a clear evening, sit on the bench on the
  north road between the bakery and workshop. The child can stand at any
  time. The bench never changes the saved position.

## A morning after a gift

- Give flowers to Miss Miriam and Mr. Tobias, then rest. Look beside the
  gate inside Miriam's garden and opposite the letter stand at home.
  Both notes are optional. The letter, jobs and bedtime still work normally.
- The planter grows over three mornings. Watering can open the next flowers
  early. Rain does the watering for the day. The bee stays away in rain and
  snow. Leave the bread for later or share it on the table until bedtime.
- `friendships.gd` rebuilds these objects on Continue and each morning.
  Gift entries keep a flower count in `details.flowers`. Old journals still
  work. A sharing date covers gifts from earlier days, so another gift on
  the day of sharing can still bring a loaf the next morning.
- Linger beside any of the 20 friends on a later day. They have a personal
  line to share once the action prompt finishes. Tapping still starts their
  usual conversation or game. Check speech timing on a device with a voice.

## People and kitchen work

- The child and neighbours share the skinned body. Keep the face shader
  separate from the static accessories. Each character has a material for
  its own expression. The neutral default is a smile.
- Give Miriam flowers, then speak to her. Test quick repeats, walking away,
  Less motion, 1.6× text and a same-day reload. The flower count is stored
  in `play.gift_counts` for `play.gift_day`. Older saves use a single
  flower if the journal records a gift that day.
- The kitchen activities use 15 variations over 60 third-season dates.
  Choose the day before applying the work level. Check soup, bread rolls,
  the daisy and apple cake on the cottage table after completion.
  `home.three_rolls_day` keeps the larger serving after a work level change.
- At 640×360 on Balanced, the five fixed views in a short rendering probe
  totalled 2,652 draw calls and 3.31 million triangles. The previous valley
  build used 2,905 calls and 3.14 million triangles. Check tablet frame
  pacing, especially in the garden. These counts cannot predict frame rate.

## Valley scenery

- Keep the shop signs and door markers attached to the buildings in
  `village_art.gd`. Doorways must stay open when a cutaway hides the roof.
  The cottage and chapel front walls use separate permanent colliders.
- The home seed patch is in front of the cottage, west of the farm lane.
  Use `Roads.clearings()` as well as local path segments for new scenery.
  `tests/path_clearance.gd` checks walking space, the doors, job props,
  seed locations, wildflowers and a sample of ground cover.
- The new seasonal effects share time, weather and motion settings.
  Check dusk, the first day after rain, winter and Less motion. The table
  and chapel garland use the child's existing saved work.
- A short 640×360 Balanced comparison over the five `perf_probe` views
  counted 2,905 draws across the five frames, up from 2,819 before the
  scenery pass. The village went from 698 to 669. Home and the garden
  are heavier. Check frame pacing and memory on a tablet before release.

## Playtest changes

- The first prompt leads to the letter. A reread offers **Show the way**.
  The guide checks actual job IDs, missing earlier work and room doors.
  Test a child's first trip from the cottage to Miriam without coaching.
- The three illustrated work surfaces live in `assets/boards/`. Keep the
  edges decorative and the middle quiet. Check the market, bean row, table
  and letter boards at both work levels and at 1.6× text after art changes.
- Saving checks a temporary file before replacing the previous garden.
  Test suspension and a failed save on target devices. On the web, browser
  storage retention and offline voices still need verification.
- The Spring Festival and Harvest Home show more of the work the child did.
  Watch for when players recognise a repeated task and try a different
  strategy. The main letter and its daily completion rules are unchanged.

## Where things stand

- **Three full seasons are written**: 253 days in `content/days/` (day 0 is
  the free-day template). The first season (days 1–84) runs from the first
  letter to the Harvest Supper; the second (days 85–168) goes out into the
  wider world, winter into spring, and ends at the Spring Festival; the third
  (days 169–252) walks the open roads, summer into autumn, and ends at
  Harvest Home, when every friend walks the roads to the valley. 217
  activities in `content/activities/` use about 20 reusable activity types.
  `docs/ROADMAP.md` has every season, arc by arc.
- **The valley** is the home world: home, Miss Miriam's garden, the
  village, the chapel and Atrium, the mill, the oven, the orchard, the
  pond, the sheepfold and the Grove.
- **Seven places in the wider world** open on the regular schedule from day 22 to
  day 71: the Wilderness, the Farmlands, the Lake, Bellhaven, the
  Monastery, the Coast and the Mountains. Each has someone to meet and two
  jobs. `docs/ROADMAP.md` has the table of who is where and when each
  opens. The child can walk there along the roads (`Roads`) or travel by
  the map. Friday parades can open them three days early.
- **The Atrium** in the chapel has 16 Scripture presentations on two
  shelves: stories of God's people and the life of Jesus on the east wall,
  the parables on the north wall (`docs/design/CHAPEL_ATRIUM.md`). All are
  drafts until a theological reviewer has read them. Gold phrases on the felt
  and red phrases in two library books link to 58 offline verses from the
  Christian Standard Bible (CSB). The publisher credit is in the grown-ups’
  About tab. Back restores the figures. A finished retelling with a moved
  figure leaves its arrangement on the little blue table. The rose window
  easel is beside the Atrium doorway. Outside, try the bell, the garden
  bench and, after The Mustard Seed, the birds near the birdbath. `docs/REVIEW.md` is
  the packet for the outside reviewers (Scripture, teaching, child privacy).
- **Seven rooms** to step into (`RoomRegion`): the Bellhaven library, the
  scriptorium, Captain Mara's cabin, the village bakery and workshop,
  Mrs. Hannah's farmhouse and Mr. Silas's hut.
- **The wider-world map** is laid out after the owner's concept image,
  `docs/design/reference/concept_map.png`. Use that image as the visual
  guide for the world, the map and the places. Its bottom row shows
  in-game mockups of the village, the city, the harbour, the monastery,
  the wilderness and the map.
- **Tests** include the end-to-end first day, all three seasons of letter
  counts, board input, guide coverage, path clearance, light transitions,
  motion settings, friendship follow-ups, village routines, discoveries
  and save recovery. See the release baseline above.

## How to work here

**Engine.** Use Godot 4.3 stable and GDScript. Check `godot --version` in this workspace. On Ubuntu x86-64, `bash tools/build_web.sh --test-only` runs import, validation and the suite using the pinned version. Set `GODOT` to an existing 4.3 executable to reuse it.

**Before the first run on a fresh clone**, build the class cache. Do this
again whenever you add assets or a new `class_name`:

    godot --headless --path . --import

**Tests.** They take about 15–20 minutes, so run them in the background.
Expect one `SaveService: save is from a newer version (99)` error line: it
comes from a test that checks future saves are refused. Godot 4.3's headless
dummy renderer can report null meshes and resources left at shutdown. Check
the assertion count and unexpected diagnostics separately. The board drawing
probe now completes without polygon errors.

    godot --headless --path . res://tests/test_runner.tscn

**Content validator:**

    godot --headless --path . res://tools/validate_content.tscn

**The reviewers' story script.** After changing a story, book or Scripture passage, run
`godot --headless --path . -s res://tools/story_script.gd`; it rewrites
`docs/review/ATRIUM_STORIES.md` (the scripts, exact quotations and source readings).

**Looking at the game.** Render screenshots under a virtual display:

    xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
      --rendering-driver opengl3 --resolution 1280x720 res://tools/<tool>.tscn -- --out=<dir>

- `tools/screenshot_tour.gd` is a base class for render tools: it provides
  `_settle`, `shot` and `_close_modals`.
- For a one-off view, write a throwaway `tools/_something.gd` and `.tscn`
  that extend it. Delete them before committing.
- `tools/board_gallery.tscn` renders the activity boards (`--only=ids`).
- `tools/lighting_tour.tscn` captures the valley with the HUD hidden.
  Try `--only=cottage,plaza,bridge,dusk`, `--only=winter,walk` for
  footprints or `--only=sunset` for a 55-frame lighting sequence. Add
  `--tier=low --still` to check the Light tier with Less motion.
- Each render takes several minutes on the CPU renderer.
- Look at every render before you call a visual change done.

**Committing.**
- Work on the branch you were given. This project's habit is to push the
  branch and then `main`:
  `git push -u origin <branch>` then `git push origin HEAD:main`.
- No pull requests unless the owner asks for one.
- Keep the tree clean at the end of a turn. Never commit temporary
  `tools/_*` files.

## The owner's standing decisions

- **Ages 5–10.** Plain, warm wording.
- **"We don't stroke pets, we pet them."**
- **Free CC0 assets only,** except packs the owner has bought and cleared (so far the Food Mega Pack Pro). Record every third-party asset in
  `assets/third_party/manifest.json` and `docs/design/THIRD_PARTY_ASSETS.md`.
- **Artlist AI generation** is shared across four games. Get the exact
  price and the owner's go-ahead before every generation, and log it in
  `docs/ARTLIST_SPENDING.md`.
- **Atrium stories** resumed at the owner's request on 2026-12-12 (16 now;
  the design target is 15–20). **Narration recordings** stay paused: don't
  resume them unless the owner asks.
- **Builds:** no Mac zip or other build unless asked.
- **Questions:** only bother the owner for major next steps. Otherwise use
  judgement, finish the work and report.

## Where the wider world lives in the code

- **`scripts/world/terrain.gd`** is the one source of truth for the
  landscape:
  - `SITES`: each place's centre and radius of level ground. The radius
    must cover the place's whole walkable area. An entry can also set its
    own level, and a waterside flag so the site never fills the water.
  - `SITE_SLOPE`: how far each site slopes back into the hills.
  - `ROADS`: the dirt roads, painted by `shaders/ground.gdshader`.
  - `WAYSIDES`: the scenery along the roads.
  - `PEAKS`: the snowy range behind the mountain meadow.
  - The sea (`SEA_X`), the lake (`LAKE`) and the river's course
    (`RIVER_KNOTS`).
- **`scripts/world/far_region.gd`** and **`scripts/world/regions/*_region.gd`**
  hold each place's layout, in local coordinates centred on its site.
  `area` is the walkable rectangle. The coast and the lake find their
  shoreline from `Terrain.height`.
- **`scripts/world/waysides.gd`** builds the roadside scenery. It also
  builds the map-only painted landmarks: they sit on `Waysides.MAP_LAYER`,
  which only the map camera draws.
- **`scripts/ui/map_panel.gd`** has the valley map and the wide view of
  the wider world (`show_wide`).
- **`content/world/regions.json`** says when each place opens.
  **`content/world/job_spots.json`** holds each place's job spots, in local
  coordinates.
- **Moving a place** means moving its site centre. Then:
  - update its road's last points and any landmarks or waysides near it;
  - check the test "…'s ground lies level under its walkable area";
  - make sure sites stay apart: their flat ground plus about 20 m of slope
    shouldn't overlap a neighbour's, especially when their levels differ;
  - check the roads still walk (tests "the … road climbs gently" and "the
    child can walk the … road from the valley"). A place's level ground
    reaches only half a metre past its walkable area, so a road passing close
    by never meets a step.

## Writing days

A guided day is four files: `content/days/day_NNN.json`, its letter
`content/invitations/inv_day_NNN.json` (main job plus two everyday ones),
the main activity in `content/activities/`, and a job spot in
`content/world/job_spots.json` saying where it starts. `docs/CONTENT_GUIDE.md`
explains every field. Run the validator, then render the new boards with
`tools/board_gallery.tscn -- --out=<dir> --only=<ids>` (and `--older`) and
look at each: some piece kinds only draw on story figures and show as grey
squares (see the guide).

## Lessons learned the hard way

- **Probe heights before rendering.** For any terrain change, sample
  `Terrain.height` in a throwaway headless script (`extends SceneTree`)
  before rendering. Check every site's level and the valley edge.
- **Check the whole world after a "local" terrain fix.** A river-bank fix
  once grew with the height of the land and flattened ground hundreds of
  metres away.
- **Never use `pkill -f <name>` in the same shell command as a new run.**
  It matches its own command line and kills that command.
- **Read every script you rewrite to the end.** Text-replacing "from here
  to the end of the file" once deleted the coast's lighthouse function.

## Longer-term backlog

Use the active queue at the top for current priorities. These are future options.

1. **A fourth season** could follow the same pattern (season three's
   generator scripts were throwaway Python like season two's; the content
   files are the source of truth).
2. **Along the roads.** The roads are walkable and have travellers,
   wayside wonders, benches with a view and signposts (`Roadside`). More
   could follow (a letter's job on the road, seasonal travellers). After
   moving a road or a place, check the tests "the … road climbs gently" and
   "the child can walk the … road from the valley".
3. **Play around the valley** (`docs/ROADMAP.md`, "Play around the
   valley"): dress-up, the dog that follows, flowers to give, rainy days,
   the floor piano and toy keyboard, seeds and the home garden, and the
   journal's "Things I've Found" page, fishing at the riverbank spot,
   hide-and-seek and stone skipping with the village children, chore
   surprises and keepsakes at home, collection stars, background music
   and the bedtime prayer; play jobs in a third of the letters' chore
   slots, golden evening light once the day's work is done, and Saturday
   fun by the pond (picnic, kites, snowman), Sunday lunch at the long
   table after chapel, and an at-a-glance progress page for grown-ups. UX batches 1 to 3 are in: picture prompts, speech bubbles over heads, confetti and chimes when jobs are ticked off; a guide bird to the next job, hints for what's happening today, a postcard journal; and the grown-ups' page with a hold-to-open gate, this week's cards, questions to talk about, a weekly picture to save, grouped settings and an About tab. `docs/PLAYTEST.md` has a
   one-page checklist for the first child playtest; `docs/TABLETS.md` has
   the latest performance and layout passes (iPad, iPad with large text,
   phone on its side).
4. **More rooms** can follow the `RoomRegion` pattern. Built so far: the
   library, the scriptorium, Captain Mara's cabin, the village bakery and
   workshop, Mrs. Hannah's farmhouse and Mr. Silas's hut.
5. **Reviews before release.** First-pass theology, teaching and privacy
   reviews were done on 2026-12-12 and their clear errors fixed (reports in
   `docs/review/`). `docs/REVIEW.md` is the packet for the three outside
   human reviewers: what to read, what was fixed, what is open and the
   questions only they can answer. Still open in code: a "remove everything"
   button and a named data folder (privacy F7), keeping web storage (F8),
   the Android speech `<queries>` entry (F13, needs the Gradle build), and
   the teaching items listed as open in part 2. The owner must confirm the
   playtest-notes deletion promise in `docs/PLAYTEST.md`. When a reviewer
   approves a story, change its `review_status`.
6. **Alongside work**, listed in `docs/ROADMAP.md` under "Alongside, when
   it fits": identity art, tablet performance and translation.

Keep this file current. Update it when a thread finishes or a new decision
is made.
