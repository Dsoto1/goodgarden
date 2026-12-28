# Following a child's progress

For the lead, 28 December. Branch `codex/picture-paths` carries game code `3b0521b` from `94b68be` (the `854d59f` release with the lead’s notes). Everything pictured here comes from Godot in a disposable garden. The progress report reads that garden. The orchard uses a second garden with sample history.

## How to look ahead

While playing, choose **Pause → For grown-ups**. In Parent Academy, select the child. The first page now separates the child's work from two ways to explore. The parent gate and PIN work as before.

| I want to… | Where to tap |
|---|---|
| See what this child has done | **View progress**. Choose a subject for skills. Open **Completed work** for individual activities or **Reading and notes** for the reading record. |
| Try one lesson myself | **Lessons → choose a lesson → Preview**. The separate **Start with [name]** option records completed work for the child. |
| Walk around on a later day | **Try a day**. Choose a chapter and a day. **Morning** starts with the day's letter when there is one. **Evening** gives you the world after the work. |
| Explore the illustrated skill tree | **Preview Learning Orchard → All the trees → Numbers and shapes**. Tap **See it all** to see how the branches connect. |

On the older menu, open **Progress → Summary** for the child or **Settings → This device** for **Preview any day** and **Learning Orchard (preview)**.

![The Academy overview separates the child's progress from a sample garden](picture-paths/parents.jpg)

### The child's own garden

The first line shows the child's day and chapter, how many different activities they have finished, and how many regions they have visited beyond the valley. Tap that line to see completed work. The day tells you where they are in the story. A child can be on day 6 without having completed six days of lessons.

![The child's journey, subjects and upcoming lessons](picture-paths/progress.jpg)

Each activity in the lesson library counts once across the whole game. Trying it twice or meeting the same activity in two subjects adds no extra completions. A region counts when the garden records a visit. Opening its road alone is insufficient. The parent can see skills encountered and skills demonstrated independently. Finishing a lesson once says little about how well a child can use a skill another day. Bible stories and prayer stay outside the activity bar. The report uses the selected child's snapshot even with another child's garden open.

### A separate sample garden

Each preview replaces the previous **sample**. It has its own save slot. The child's garden is saved before opening one. To return, go back to the title and choose the child's usual garden.

| Choose the chapter | Try the winter market on day 99 |
|---|---|
| ![Nine chapters with a Later days button](picture-paths/sample.jpg) | ![A morning letter or an evening after the work](picture-paths/morning.jpg) |

[Later days on a portrait screen](picture-paths/later.jpg) goes through day 252. **Earlier days** brings the first chapters back. Backing out of a date leaves you on its chapter page.

## What the skill tree looks like

The existing [Learning Orchard](../design/ORCHARD_PROTOTYPE.md) opens with the picture choices. **All the trees** leads to the connected view. It uses sample progress and keepsakes. The new shortcut leaves the preview restriction in place.

| A child's first choices | All the trees |
|---|---|
| ![Painted clearing with Numbers, Reading and Bible stories](picture-paths/orchard.jpg) | ![Eleven trees connected by paths](picture-paths/trees.jpg) |

![Numbers and shapes shows connections between groups, sharing and patterns](picture-paths/numbers.jpg)

**See it all** shows the whole subject. The child can follow a branch, go closer and tap a picture to see its work. Fruit shows finished lessons and blossoms show ideas to try next. The bluebird helps them find where they left off.

![The whole Numbers tree with connections between the strands](picture-paths/branches.jpg)

### Next creative review

The connections are already there. Finding them takes several taps and a first-time visitor has to guess what the symbols mean. The most useful next step is a **My progress** picture in the backpack that opens at the child's last branch. Give it a short visual key and a clear way to see the whole subject. Keep the family view precise about independent work. Show the child a little ribbon when they finish a branch, with the next two things they can try. Keep the story trail separate so a child can see a finished village chapter without having to complete every lesson in it.

Before opening this to real gardens, review a new child, a returning reader, two siblings with different histories and a finished subject side by side. Check that the final leaf is reachable, practice cannot add credit to a sibling, and keepsakes survive save and restore. No child-facing grade or reward for prayer.

## The child's three changes

### A map to explore

Tap a round picture to see the place. The fish jumps, the mill turns a little, the bridge ripples and the sheep leave hoofprints. **Show the way** asks the bluebird to lead a walk. Reopen the map to **Stop guiding**. The child stays in control. Named signs still travel to familiar places.

| A walk to the sheep | The fishing spot |
|---|---|
| ![Hoofprints cross the bridge to the sheep](picture-paths/sheep.jpg) | ![Selected fishing badge and a route to the bank](picture-paths/fish.jpg) |

The bird waits at a room exit and picks up on the other side. A game in progress or an approach to another object takes precedence. Turning off the bird still lets the pictures respond. Reduced motion keeps the selection and path still. One overhead view updates when its map opens or changes. Routes use the existing walking map on selection. The four badges need no idle animation.

### Saturday belongs to the child

Tap up to two pictures. Tap a small stop to remove it. **Free time** keeps the choices while the child roams. **Let's go** starts the next unfinished choice. The sewn check mark shows what happened, even after reopening the plan.

| Hens, a butterfly and fishing | The hens are fed |
|---|---|
| ![Two numbered picture choices and a butterfly for free play](picture-paths/plan.jpg) | ![Stitched check on the hens and a second stop still waiting](picture-paths/after.jpg) |

### The bookmark follows the child

The chapel library remembers a different page in each unfinished book. A simple ribbon works before sewing. Once the child makes a bookmark at the Scriptorium, its six thread colours appear on the shelf and beside the page. **Start over** and finishing a book clear only that book's place.

| On the shelf | Back at the saved page |
|---|---|
| ![A stitched bookmark peeks out of the unfinished book](picture-paths/shelf.jpg) | ![The same colours beside the saved page](picture-paths/reading.jpg) |

The existing checkpoint picks up a per-book `play.bookmark.` fact. There is no extra diary entry, assessment or reading score. An older garden or invalid stitch pattern gets plain cloth. No changes to the save schema, story text, material library or shaders.

## Repeating the checks

Godot 4.3 stable on Linux with the Compatibility renderer under Xvfb and Mesa software rendering. Every launch used an empty data directory and low scenery. The walks inject screen touches with narration off. These are simulated screen sizes, with no physical iPad, Safari or audio timing measurements.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . res://tools/validate_content.tscn
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1280x720 --audio-driver Dummy res://tools/picture_walk.tscn -- --large --out=/tmp/wide
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 768x1024 --audio-driver Dummy res://tools/picture_walk.tscn -- --large --still --out=/tmp/portrait
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/picture_walk.tscn -- --orchard --out=/tmp/orchard
```

- All three walks passed. The first two used 1.6× text and the portrait walk used reduced motion. They reached the last chapter, went back to Winter and opened day 99 with an unread letter. The third opened the orchard through the new button and tapped through the whole Numbers tree. The original save still had day 6 and the completed hens in each case.
- The tool sets up Saturday, supplies the hens fact, the six thread colours and a discovered coast, and opens the parent pages past the gate. It uses real taps on the resulting controls. It does not play the sewing game, unlock a road by completing a parade, or test PIN entry. The suite separately checks two books through save and reload, steps along all four routes, starts a game during a walk and checks the evening choice on day 252.
- Content validation found no problems in 225 activities, 253 day definitions and 10 dialogues. The calendar offers days 1–252.
- Integration touches the guide, the shared Academy page, the progress summary and the suite counter. Keep the other branch's checks if integrating another round. The guide reads the play and approach state already present in `854d59f`. No rehearsal bake is needed.
- Full suite on the final game files passed with **10,000 checks plus the count guard, zero failures**, up from 9,955 plus the guard. No script errors. The headless log includes the future-save test, dummy renderer and shutdown messages, and scene-tree, focus and zero-axis diagnostics during the end-to-end test. Their source is unconfirmed. None of the three rendered walks logged errors. The day-preview runs warned about objects remaining at shutdown.

## The lead's review

![The way to the mill on the map, the bird setting off, and the parents' Overview, in the browser build](picture-paths/lead-together.jpg)

*Chromium, by touch, 1024 × 768.*

28 December. Merged as `348fc1a`, the same game code as this branch. **Nothing was changed.**

- **The suite:** 10,000 checks and the count guard, no failures, here and on GitHub. Content validation found nothing.
- **The three walks** above passed again, and one more at the ordinary text size. So did both rounds of games in the square, the scrapbook with large text, helping at the market stall, the lanes and all twelve doors. The path survey is as before: 538 stops, 274 targets, no mismatch.
- **The sample garden stays separate.** In Chromium, from a throwaway garden: **Try a day**, day 29, its letter; and **Preview Learning Orchard**. Each went into the sample's own place. The child's garden was saved once on leaving, as always, with the same contents (only its save counter moved), and wasn't touched while the sample was played. The Orchard's gate is the same file as before.
- **The bird's walk in odd places:** out through the bakery door and the treehouse, whose room is put away behind the child, it picks up on the other side. Called from all seven places beyond the valley, it found a way to the mill. Going into a house by the map ends the walk.
- **Opening the map,** simulated, 1024 × 768, Light scenery, against the game that was live before (`854d59f`): about 7 ms both times in the middle of twelve openings. The slowest opening of each run took 21 to 24 ms, before 10 to 13 ms. A tap on a place takes under 1 ms.
- **The Web build** opened a new and a saved garden with sound and kept both after a reload. The download grows by 17 KB.
- **Still open:** a real iPad and Safari, and the Numbers branches on the family's tablet. Everything here is simulated.

## The map from inside a house

![From the bakery before: the child in the corner of the map. From the bakery now: at its door. From the treehouse: at its foot, with the sheep beside](picture-paths/map-indoors.jpg)

*In the bakery before and now, and in the treehouse now. Simulated, 1024 × 768, Light scenery.*

28 December, by the lead, live as `f839019`. The Easter session noticed it.

- Rooms stand on floors of their own, far off the land. The marker for the child was held at the map's edge there, and once the wider world was open the map began on that page. This was so before the map walks came.
- Now the child is shown at the door of the house, on the page the house is on, and the dots to a landmark start at that door. It holds for every painted door, the seven larger rooms and the treehouse.
- A landmark's badge makes room for the child sideways only. With the child by the treehouse, the sheep used to end up across the river.
- `tests/indoor_map.gd` adds 20 checks.
