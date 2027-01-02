# Little builders and animal homes

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game revision bcae9ec](https://github.com/Dsoto1/goodgarden/commit/bcae9ec13fb5682fcabb5ace20ad4aeb3ecee927) · 2 January 2027

![A child drags the last plank into place. A hedgehog in a red scarf walks across the bridge and looks up on the far bank.](little-builders/crossing.webp)

The last plank in **Mending the Footbridge** lets a little hedgehog reach the opposite bank. This clip is from the game. The final move uses simulated touch. The lesson reports completion as soon as the plank fits. No extra button is needed. With reduced motion on, the hedgehog appears safe on the far bank.

In a garden, open **Pause → For grown-ups → Lessons → Library**. Search for **footbridge** and tap **Mending the Footbridge**, then **Preview**. Choose **First steps** for the puzzle alone or **Growing** to measure the wood first. Try **Hay for the Cows** or **The Swallows Come Home** the same way. Preview leaves the child's record alone.

## A recognizable job for a child

| Earlier | Now |
| --- | --- |
| ![Shapes in a plain frame on a wood table](little-builders/bridge-before.webp) | ![The animal waits beside six missing planks](little-builders/path.webp) |
| ![The old wooden house used for wild bees](little-builders/bees-before.webp) | ![A wild bee visits the newly finished bee house with nesting holes](little-builders/bee.webp) |
| ![The old baskets have labels with the names of the cows](little-builders/hay-before.webp) | ![Daisy, Bramble and Clover watch the hay arrive in their own troughs](little-builders/hay.webp) |
| ![Tiny swallows going into baskets](little-builders/swallows-before.webp) | ![Pairs of swallows settle together in woven nests](little-builders/swallows.webp) |

## What happens when I finish?

| In the workshop | Around the village |
| --- | --- |
| ![A bluebird brings a twig to the birdhouse](little-builders/nest.webp) | ![Two chicks join their mother under the mended roof](little-builders/coop.webp) |
| ![The finished lantern shines above rooftops](little-builders/lantern.webp) | ![A ginger cat settles beside the repaired cloister tiles](little-builders/floor.webp) |
| ![Tables with plates and flowers ready for guests](little-builders/tables.webp) | ![A hedgehog safe on the far bank](little-builders/safe.webp) |

All nine shape puzzles have their own settings, including the two windows. Tap a piece to turn it, then tap its outline or drag it into place. Long benches have space to turn. A short bench cannot fill a long table outline. Even when two triangles share a square, the first one lets the second tap through.

| Measuring the wood | Putting the pieces together |
| --- | --- |
| ![A small ruler and two required cuts on the workshop bench](little-builders/saw.webp) | ![One long vertical plank among shorter boards](little-builders/measure.webp) |

The measuring and cutting stage appears in eight lessons, three of them also shape puzzles. The ruler stays visible beneath the saw. The older bridge lessons move from the ruler to the river. First steps starts directly at the river.

## Feeding, shelter and counting

| On the farm | Out on the hills |
| --- | --- |
| ![A chick appears beside its hen when the egg box fills](little-builders/eggs.webp) | ![A ewe and lamb face one another inside a pen](little-builders/lambs.webp) |
| ![Troughs above a division problem in the snow](little-builders/division.webp) | ![Sheep arrive at lit barns for the winter](little-builders/barn.webp) |

In **Hay for the Cows**, a touch on the calf, its name or its trough works. Children can move hay again to make the shares fair. The counting lessons protect groups that are full. The lessons keep their existing prompts, hints, spare pieces, remainders and number work.

![Ten fish per net, four nets and spare fish, shown at large text](little-builders/nets.webp)

Across the levels the update reaches 24 distinct lessons, including ten animal grouping and sharing activities. A lesson can change tools by level. For example, Boxes of Eggs switches to tens and ones at the highest level.

## Playtest and tablet checks

| Mending the Footbridge on ToshiroPlay | Hay for the Cows on ToshiroPlay |
| --- | --- |
| ![Hedgehog in a red scarf halfway across the bridge, visible above the planks](little-builders/web-bridge.webp) | ![Daisy, Bramble, Clover and Buttercup have each received one bundle](little-builders/web-hay.webp) |

- [Branch tests](https://github.com/Dsoto1/goodgarden/actions/runs/53277360250) · [Main tests and build](https://github.com/Dsoto1/goodgarden/actions/runs/53278084912) · [Publish](https://github.com/Dsoto1/toshiroplay/actions/runs/53278692325)
- The Godot suite passed all 11,083 checks including the guard. Content validation covered 226 activities, 253 days and 10 dialogues with zero problems. The minimum rose by 122 checks to 11,082 before the guard.
- The local construction sweep passed 496 checks. It tried taps and dragging at 50%, 72% and 97% board scale on all three levels. Animal sweeps passed 135 feeding and sharing checks and 40 counting checks. The ten animal boards include one variant that switches to a different tool.
- The gallery uses isolated Godot 4.3 workspaces, including 896 × 504 at 160% text. It can go directly to fitting to show the second stage. The animation above uses an 864 × 648 capture. These are desktop simulations.
- Both runs finished without script errors. Main still logged the same 46 headless shader uniform diagnostics as the previous build. These were absent during the rendered construction and animal checks and the web smoke test.
- On ToshiroPlay in a disposable Chromium profile on Linux, the first letter and learning level persisted through closing immediately on save. We checked audio output, fullscreen and rotation. In Parent Academy Preview, simulated touch moved the saw to 25 inches, turned and placed planks to finish the bridge, then delivered hay to all four calves. The first build revealed that planks could cover the hedgehog after a tap. The correction keeps the visitor in front and has regression coverage across all nine puzzles at all three levels. In the live replay we saw the hedgehog halfway across the bridge and safe on the far bank. The browser reported no errors.
- Two 576 × 576 sheets and one 960 × 540 brook total 1,181,952 pixels. Their imported textures measured 577,454 bytes on disk here, or about 4.51 MiB of RGBA pixels if all three are resident. The game uses shared regions and loads these paintings on demand. The visitor redraws only its own poses on a short tween. No additional 3D materials or lights. The clip and screenshots are for this review only.
- Still to verify on a physical iPad in Safari with a finger and Pencil. Rotate a long table, place two triangles in the same square, complete the bridge with reduced motion, and feed calves by their noses. Check finger travel and responsiveness on the 33-bundle and 42-fish boards.
