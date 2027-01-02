# The potting bench and the pantry

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game revision 6b15963](https://github.com/Dsoto1/goodgarden/commit/6b15963f2cc25fecaab09f6e53a24f5619f76a6e) · 2 January 2027

Open **Pause → For grown-ups → Lessons → Library**. Choose **Watering the Beans** or search for **Measuring the Bean Plants**. Tap the lesson title, then **Preview**. You can try either one on day one. This leaves the child's schedule and record alone.

## Can I tell which plant still needs me?

| Earlier | Now |
| --- | --- |
| ![Four similar stalks and a cartoon can. The drops sit on the can itself.](illustrated-lessons/water-old.webp) | ![The first two beans have perked up. Two wilted beans are waiting beside the tray of blue droplets.](illustrated-lessons/water.webp) |
| ![Short green stalks and tan blocks against a plain board](illustrated-lessons/measure-old.webp) | ![Bean vines and stacks of stamped wooden blocks, with a number above each finished stack](illustrated-lessons/measure.webp) |

Tap a drop and then a leaf, or drag the drop to a plant. A sip lifts the stem. Once the plant has enough, it stands tall, its band turns green and a little flower opens. The remaining drops stay in the tray. A finished plant keeps its water, even if the next drop touches it. **Start over** resets the board.

Each stack starts at the soil and ends at the measured height. Children can aim at the plant or its guide. When the lesson asks for the tallest plant, the child can tap the flower head. The game still uses the original heights, counting rules, extra pieces and comparison questions.

| Abbey sunflowers and pots | Woodland saplings and farm wheat |
| --- | --- |
| ![Golden sunflowers, two measured and two still to go](illustrated-lessons/sunflowers.webp) | ![Oak saplings with acorns next to stacks of blocks](illustrated-lessons/saplings.webp) |
| ![Seeds in the soil of little clay pots](illustrated-lessons/sow.webp) | ![Tied bundles of wheat stand out on the dark green counting mats at the farm](illustrated-lessons/wheat.webp) |

## What am I pouring or weighing?

| Earlier | Now |
| --- | --- |
| ![The original rain gauge glasses](illustrated-lessons/rain-old.webp) | ![Graduated rain jars, a blue and white pitcher and two finished jars](illustrated-lessons/rain.webp) |
| ![A grey weight on a simple balance](illustrated-lessons/scales-old.webp) | ![A brass weight with five counting dots hangs from the green and gold balance](illustrated-lessons/scales.webp) |

| At the grove | At the farm |
| --- | --- |
| ![A painted seed scoop pouring into a hanging feeder](illustrated-lessons/feeders.webp) | ![A basket of plums and sugar scoops on a daisy scale](illustrated-lessons/plums.webp) |

The measuring line stays in front of the contents. A tick protects a finished vessel when a child crosses it with the pitcher. The dots on the balance show the amount to match, even when the goods themselves would be hard to count.

## Small screens

| Watering | Stacking |
| --- | --- |
| ![Giving each bean three drops without hint dots](illustrated-lessons/water-small.webp) | ![Taller stacks on the sunflower board with large text enabled](illustrated-lessons/sunflowers-small.webp) |

Godot 4.3 gallery captures use a quiet background to isolate the board. The last pair uses 896 × 504 and 160% text. The other gallery boards show work in progress at 1024 × 768. The gallery supplies sample progress for days and prerequisites. The web playtest below used a disposable garden.

## Scope and performance

The change reaches 31 activities. These include six grouping or planting boards including the sowing step of the bean rows and acorns, five measuring boards, eleven pouring boards and nine balances. Their lesson cards use the same surface selection as the full board.

Two sheets hold 32 small paintings. The third image is the workbench. Godot imports these at 640 × 640, 512 × 512 and 960 × 540, or 1,190,144 pixels in total. The imported textures together measured 424,100 bytes on disk here, about 4.54 MiB of RGBA pixels if all three are resident. This budget describes texture size. Frame rate still needs checking on the device. The game requests them on demand. No new 3D assets, lights, shaders or save fields. The screenshots here are documentation only.

## Checks

- [Branch tests](https://github.com/Dsoto1/goodgarden/actions/runs/53233577178) · [Main tests and build](https://github.com/Dsoto1/goodgarden/actions/runs/53234298333) · [Publish](https://github.com/Dsoto1/toshiroplay/actions/runs/53234792472)
- The Godot suite passed all 10,961 checks including the guard. Content validation covered 226 activities, 253 days and 10 dialogues with zero problems. The minimum rose by 35 checks to 10,960 before the guard.
- An additional local touch sweep used all three learning levels at 55%, 72% and 100% board scale. Watering and all five measuring boards passed 324 checks. Wheat and pots passed another 78. These include simulated screen touches. The checks in the release suite cover leaf taps, drags, spares, stack alignment, finished targets, the final comparison, pouring vessels, handle hits and the nine balances.
- Both runs finished without script errors. Main still logged the same 46 headless shader uniform diagnostics as the previous build. These were absent during the rendered garden lesson checks and the web smoke test.
- The live revision matched the tested build. In a disposable Chromium profile on Linux, closing at the first letter's save and reopening restored the letter and learning level. Audio output, fullscreen and rotation at 960 × 720, 720 × 960 and 1360 × 600 passed. Day one, Growing level, simulated touch in Preview at 740 × 696 gave the first plant three drops and built a five-block stack. Both drag and tap-then-tap worked. Returning to the Academy left both records at “Not started.” No game script errors appeared in the browser.
- A physical iPad and Pencil still need a playtest in Safari. Try moving across a checked glass and selecting the last short stack beside a finished tall one.

| ToshiroPlay after three drops | ToshiroPlay after five blocks |
| --- | --- |
| ![A happy bean on the left, three beans left to water](illustrated-lessons/web-water.webp) | ![The first completed tower and its number five medal](illustrated-lessons/web-measure.webp) |

## What I would paint next

1. Give the nine fitting puzzles a recognizable destination. Let the planks cross a stream and the bee house stand among flowers. Keep the outlines clear until the last piece fits.
2. Show who is receiving the child's care. Put swallows in nests and let Daisy, Bramble and Clover peek over their feeding troughs.
3. Let a garland hang from string and a book border run around the page. The pattern should still be obvious at first glance.
4. Give the 17 direction boards larger, distinct landmarks. The lost lamb and cart currently use the same village grid. Keep the squares easy to count, and let little footprints mark the walk.


These four current screens show where a child still has to imagine most of the story from the prompt.

| A crossing and a farm | A garland and a search |
| --- | --- |
| ![The footbridge uses a plain shape frame](illustrated-lessons/review-bridge.webp) | ![A harvest garland uses the planting strip](illustrated-lessons/review-garland.webp) |
| ![Hay goes into three baskets labeled with the cows’ names](illustrated-lessons/review-hay.webp) | ![The lost lamb map keeps its tiny labels when the prompts get bigger](illustrated-lessons/review-lamb.webp) |
