# From a Pencil stroke to a walk up Farm Road

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game revision `2fa1a12`](https://github.com/Dsoto1/goodgarden/commit/2fa1a12bd16e55527c2ba6730d80d4b035bd0d31) · [iPad player](https://github.com/Dsoto1/toshiroplay/commit/ebcd549e495f0b5807a7c4bf867abe3006749580)

## Try this on iPad

1. Open the game in Safari. **Fill window** keeps Safari's bars available. **Full screen** asks Safari to hide them when the browser supports it. A downward swipe may leave fullscreen. The garden should stay open, filling the window. **Back to page** returns to the guide.
2. With a hand resting on the tablet, try a short, quick stroke with the Pencil at the table. Try lifting at the very edge of an outline. A correct match stays put. Put a second object into a basket by tapping the picture of one already inside. Use **Start over** to deliberately empty it.
3. At the jug, fill the middle glass first. Hold past the tick, sweep back across it, switch apps and return. Try tapping the jug, touching the completed glass and then holding an empty one. A checked glass stays full. A lesson that starts with too much water still allows the child to empty that glass.
4. Ask Rosie to play. Look for the same gold star on Pip, Rosie and Tom while counting, then on each friend as you get close. Tap a star to approach. Try stopping and playing again after a parade. Other villagers should have no stars.
5. For an early look at the new lane use **Parent Academy → Try a day → Creation & Home → Mon 8 → Morning → Open day 8**. This uses a sample garden. Start at the porch and follow the paired tracks. The blue sign points the way back.

![Fill window and Full screen beside the game's build in a simulated iPad browser](tablet-play/controls.jpg)

The controls pictured above were checked in Chromium with an iPad user agent. Browser chrome is controlled by Safari on the real device.

## What the child sees

| Safe to cross the middle glass | Three quick matches |
|---|---|
| ![Two glasses have green ticks while the jug is back over the middle one](tablet-play/glasses.jpg) | ![Table set with three fitted pieces](tablet-play/table.jpg) |

The jug stops flowing when the tick appears. Correctly matched outlines and sorted objects stay in place. A child can still rearrange work where experimenting is the lesson, such as balancing a scale. During the celebration another drag cannot undo a finished board.

| Before the count | A nearby hiding place |
|---|---|
| ![Three friends with stars around the fountain](tablet-play/count.jpg) | ![One nearby friend and a tappable star](tablet-play/nearby.jpg) |

Three small sprites reuse the same illustrated star. The marks are visible during the invitation to count and within eight metres of each hidden friend. A house can still hide a star, and the usual interaction picture takes over in reach. Found friends lose their stars.

## A lane with a destination

| Before | After |
|---|---|
| ![Previous straight ruts on the rise](tablet-play/rise-before.jpg) | ![Dust and grass break up the wheel tracks](tablet-play/rise.jpg) |
| ![Previous farmyard join](tablet-play/yard-before.jpg) | ![Low rails frame the barn and the new join](tablet-play/yard.jpg) |

The road follows the same route. The first bend has a finer ground mesh. Worn wheel marks and the grassy strip between them use the existing ground texture. The track meets the farm path without a round patch sticking out. Painted posts bookend low rails on either side of the approach. The rails share one static mesh with no shadows or new collisions. The verge still uses 32 flower instances. The road is open for walking and the blue home sign stays in view.

## One missed uphill tap

![The Christmas road, tested with reduced motion](tablet-play/snow.jpg)

During a Christmas walk at 960 × 720 with reduced motion, the eleventh tap went through the join between two triangles in the hill. The game aimed for the flat plane below the road, well past the intended stop. If a child standing above the valley taps what appears to be the valley floor, the game checks again a few millimetres to the side. It uses the closer raised surface if it finds one. Flat ground in the village keeps its usual single check.

## Checks on 1 January 2027

- [Godot 4.3 and Web export](https://github.com/Dsoto1/goodgarden/actions/runs/53070251973) passed 10,619 checks including the count guard. Validation covered 226 activities, 253 days and 10 dialogues. The export also ran five Node checks against the patched touch handler. Both the terrain grid and the shader rehearsal were rebuilt.
- In a disposable Chromium export starting directly on the real activities, a simulated hand landed first. A simulated stylus took over, filled two glasses, swept back over a tick, canceled mid-gesture and finished the third glass after picking up the jug again. Three more press-and-release pairs with no intervening movement placed three objects. See the first two pictures. This used synthetic Safari-style touch lists. It does not measure physical Pencil latency or iPad frame times.
- In a second run a simulated hand stayed down through four bursts of twelve taps. Each burst ended with a canceled movement and one quick placement. All four landed. No garden-slot writes to localStorage occurred during this sequence.\n- The shared drag control uses the release position even if there was no motion event. Interrupted input clears the held piece. Only active work boards give a recognized stylus priority. No extra handler runs for every touch move. Outside the board, simultaneous piano touches keep their original order. The magnifying glass redraws its picture only after moving.
- The farm walk used 43 simulated screen touches on the low scenery setting in each round trip, both in spring and at Christmas with reduced motion, including the uphill tap described above. The focus walk tapped Rosie after the parade, canceled the first count, found all three friends and opened the scrapbook. It now waits for the actual approach to finish because Rosie can be on the far side of the fountain after marching. The visual checks used Linux software OpenGL at 960 × 720. The two final farm walks and the focus walk logged no engine or shader errors. The headless renderer still reports the pre-existing shader and mesh diagnostics during import and tests.
- [ToshiroPlay release](https://github.com/Dsoto1/toshiroplay/actions/runs/53068792358) passed 79 website tests. A separate Chromium check of the live page used an iPad user agent, a disposable frame and widths from 390 to 1,133 pixels. It checked the two choices, native entry and exit, a declined request and a single unchanged game frame. The WebKit-prefixed API was covered with a test double.
- [Game publication](https://github.com/Dsoto1/toshiroplay/actions/runs/53070887279) was verified against the public revision. Both the downloaded release and the live ToshiroPlay game ran in fresh Chromium profiles with touch enabled and an iPad user agent on the player page. A disposable garden at the Growing level was closed as soon as the first letter reached localStorage. Reopening kept the level and the journal entry with no pending invitation. The same game frame survived Fill window, native fullscreen, portrait, landscape and Back to page. These runs used Chromium’s fullscreen implementation.

## Repeat the checks

Run these in an imported Godot 4.3 checkout with a separate disposable profile per walk. The Node command uses the processed single-threaded release.

~~~sh
node tools/check_web_pencil.cjs build/web/index.js
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 960x720 res://tools/farm_walk.tscn -- --out=/tmp/garden-lane
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 960x720 res://tools/farm_walk.tscn -- --winter --still --out=/tmp/garden-snow
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 960x720 res://tools/focus_walk.tscn -- --out=/tmp/garden-star
~~~

## What stays on the device

The web game writes a quick recovery copy per slot to `localStorage` and syncs its save file to IndexedDB. On reopening it compares valid revisions. Completing work triggers a save. Moving the jug does not trigger a save for every pointer event. Neither store is a cloud backup. Clearing site data can clear both. Keep a copy via **Pause → Save a copy** before moving to a different device, browser profile or Home Screen installation. **Bring in a garden** imports a separate copy into an empty slot.

A real iPad with Safari and an Apple Pencil is the remaining check. A useful report includes which display option was active, whether a palm was on the screen first and whether other animations kept moving when a touch was missed.
