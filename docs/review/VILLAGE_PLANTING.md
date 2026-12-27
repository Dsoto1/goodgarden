# A little orchard by the piano

The apple trees grow from the child's planting work. Moving them off the keys in the [path review](VILLAGE_WALK.md) exposed three nearly identical round crowns against the river. This pass keeps that clear approach and gives each tree a shape a child can recognise. The first leans over the grass, the middle one reaches up and the last one spreads low beside the pen.

## Before and after

These are game captures at the same spots on day 72. The left column is `8ffde13`, with the path fixes already present. Open a picture to see it full size.

| Place | Before | After |
| --- | --- | --- |
| Coming down the path to the piano | ![Three round apple trees in a row](village-planting/piano-before.jpg) | ![Three different spreading crowns behind the keys](village-planting/piano.jpg) |
| At the high end of the keyboard | ![Apples around the sides of solid crowns](village-planting/apples-before.jpg) | ![Red fruit hanging from layered branches](village-planting/apples.jpg) |
| Zacchaeus's fig tree | ![Figs against green balls](village-planting/figs-before.jpg) | ![Five figs in front of a low fan of branches](village-planting/figs.jpg) |
| Looking over the pond | ![Open pond rim and scattered tufts](village-planting/pond-before.jpg) | ![White flowers along the far bank and short grass in front](village-planting/pond.jpg) |
| The chapel approach | ![The old chapel verge](village-planting/chapel-before.jpg) | ![Violet flowers frame the walk, with space in front of the door](village-planting/chapel.jpg) |
| The sheepfold | ![Bare fence by the sheep](village-planting/fold-before.jpg) | ![Small groups of daisies outside the rails, clear of the gate](village-planting/fold.jpg) |

## The child's three trees

| Ready to plant | Young trees | Spring blossoms |
| --- | --- | --- |
| ![A bundle by the path](village-planting/crate.jpg) | ![The staked saplings](village-planting/young.jpg) | ![Pink and cream blossom on the boughs](village-planting/blossom.jpg) |
| **Summer leaves** | **Harvest** | **Winter with fruit still to pick** |
| ![The same branches after the flowers fall](village-planting/summer.jpg) | ![Ripe apples and fall colours](village-planting/apples.jpg) | ![Snow around the trees, with the apples still available](village-planting/winter.jpg) |

The bundle, saplings and mature trees use the existing planting fact. Spring blossom and ripe apples are separate layers on those boughs. Summer takes the flowers away. Picking the apples leaves the same trees standing. Planting late in the year gives the child a tree large enough for the harvest. There are no new save fields.

| Miriam's fence | At the mill | By the river |
| --- | --- | --- |
| ![Roses follow the fence away from the path](village-planting/gate.jpg) | ![Small daisies by the rails beside the mill](village-planting/mill.jpg) | ![An open stretch of lawn under the river trees](village-planting/river.jpg) |

## A reason for each planting

* Ten low rose groups hug gables and fence corners. Ten groups of white irises follow the water. Fourteen fern groups sit beneath taller trees. Seven clusters of purple flowers mark the chapel and herb garden. Fifteen patches of meadow flowers soften the edges of paddocks and the orchard. The rabbit gets a low rose shelter too.
* The 56 groups replace a loop that tried 90 random locations in the valley. Each has an authored position, angle and size in `scripts/world/plantings.gd`. Path and road checks run when the world is built. If a later trail displaces a border, move it to a suitable spot and check the view again. Leave the middle of lawns, gates and approaches open.
* Smaller grass still varies procedurally, in drifts of taller and shorter blades. Paths have breaks in their grassy edges. The same grass meshes are used in outlying regions. The hand-placed borders belong to the valley. Deep snow hides ground cover as before.

## Touch and visibility

| After picking all five figs | Looking towards the piano in portrait |
| --- | --- |
| ![All five figs in the basket with the Share button](village-planting/basket.jpg) | ![The piano approach at 768 by 1024](village-planting/portrait.jpg) |

The planting walk uses a disposable garden, sets the relevant progress and moves the child to matching camera positions. It hides the interface for scenery comparisons, restores it for the fig game, taps each fruit and checks that it lands in the basket. Run it with Godot 4.3 from an imported project, one window at a time.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/planting_walk.tscn -- --out=/tmp/planting-wide
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 768x1024 --audio-driver Dummy res://tools/planting_walk.tscn -- --out=/tmp/planting-tall --still
```

Both passed with Light scenery. Portrait also used Less motion. The same planting and fruit walk passed at 1152 × 768 with Balanced scenery. To compare another revision, copy just `tools/planting_walk.gd` and its scene onto a disposable checkout of `8ffde13`. Use a separate output directory. Add `--balanced` for medium scenery.

The [village walks](VILLAGE_WALK.md#repeating-the-walk) passed in both shapes. They cover the sheepfold path in both directions, the sign, all eight natural piano keys, the manger, twelve doors and the winter route by the spruce. The doors use touch to enter and the game's return anchors to go back outside. The piano check reads the keys triggered, with sound disabled. The path survey sampled 538 stops and checked 274 projected target centres with zero mismatches. A centre hit cannot tell us everything about a moving child or an overlapping interface.

### Alongside the trial bluebird tree

| From the cottage | From the pond path | Village path in portrait |
| --- | --- | --- |
| ![Fig tree, apple trees and bluebird tree from the fork](village-planting/trial-neighbours.jpg) | ![The tree behind the bench from the pond](village-planting/trial-approach.jpg) | ![The open path beside the cottage](village-planting/trial-lane.jpg) |

A disposable copy also included the scripts and art from `codex/orchard-canopies` at `791e32d`. The trial garden walk went up the lane and back. A tap on the bird in landscape and a tap on the crown in portrait both brought the child to the tree and opened the painted meadow. To repeat, run `tools/orchard_yard.tscn` with `--walk --bird` in landscape and `--walk` in portrait. These three images show that combination only.

## Rendering work

These are single frames on Linux, Godot 4.3 Compatibility, Mesa llvmpipe, 1024 × 768, Light scenery, interface hidden. Moving characters affect counts. The first pair of numbers is draw calls. The second is rendered primitives.

| View | Draws before | Draws after | Primitives before | Primitives after |
| --- | ---: | ---: | ---: | ---: |
| Piano approach | 555 | 481 | 441,578 | 456,076 |
| On the keys | 531 | 457 | 442,997 | 458,487 |
| Cottage | 749 | 675 | 630,291 | 635,085 |
| Pond | 553 | 476 | 445,681 | 457,084 |
| Sheepfold | 376 | 371 | 459,702 | 457,365 |
| Chapel | 392 | 395 | 379,884 | 383,406 |
| River | 485 | 486 | 599,021 | 602,886 |

The piano view saves 74 draws and adds 3.3% more geometry. The chapel costs three extra draws. Valley ground cover went from 2,874 to 2,140 instances in this run. Each kind of border shares one mesh in the existing shadowless 10 m groups. Each tree body and each seasonal layer uses one surface. The work reuses the foliage shader and the existing distance settings, with no new texture downloads or per-frame searches. The rehearsal scene was baked again.

## For the lead

Godot 4.3 completed **9,836 checks with zero failures**, including the count guard. Seven checks were added on top of the path branch, bringing the floor to 9,835 before the guard. Content validation found zero problems across 225 activities, 253 days and 10 dialogues.

An earlier headless run crashed after the calendar tests with a thread access error while other tests were running. A fresh full run of the same files passed, including 225 valley discovery checks. The cause of the crash is unconfirmed. Headless logs still contain the dummy mesh, scene tree, axis, save refusal and shutdown diagnostics seen on the path branch. The rendered walks reported no script or engine errors.

`codex/storybook-landscaping` includes `codex/village-sightlines` at `8ffde13`. Integrate that history once. The Learning Orchard's bluebird tree is separate. Preserve both sets of tests at integration, check the garden fork with the trial tree enabled, then repeat the route and fig game on a physical tablet. These desktop views cannot establish device frame time, memory or battery use.

## The lead's review

27 December, on the combined build with the bluebird tree. **Simulated, no tablet.**

![The three apple trees behind the piano in spring and at harvest](village-planting/lead-seasons.jpg)

- The planting walk passed in 1024 × 768 (Light), 768 × 1024 (Light, less motion) and 1152 × 768 (Balanced). All five figs land in the basket. The three trees were looked at young, in blossom, in summer, at harvest and in snow.
- **Drawing work, against the game that was live before (`0f195a8`),** same places, same settings as your table. Between the two stand your path fixes and your planting:

| View | Draws before | Draws now | Primitives |
| --- | ---: | ---: | ---: |
| Piano approach | 558 | 481 | +3.2% |
| On the keys | 534 | 457 | +3.5% |
| Cottage | 730 | 675 | +1.8% |
| Pond | 560 | 474 | +2.2% |
| Pets' pen | 518 | 459 | +3.0% |
| Mill | 450 | 440 | +2.3% |
| Sheepfold | 379 | 371 | −0.8% |
| Miriam's gate | 625 | 627 | −0.2% |
| Chapel | 394 | 395 | +1.2% |
| Village square | 400 | 389 | −0.2% |

- **Building it:** all five borders and both grasses take about 20 ms the first time on this machine, an apple tree about 3 ms. The days the trees change cost between 5 and 11 ms, once.
- **The rehearsal sheet:** baked again on the combined build. It holds the same materials as yours, so yours stayed.
- **Loading in a browser** (Chromium with software rendering, a saved garden, each build in turn): from the tap to the garden 52 s before and 52 s now, on average over four openings each. The title took 9.1–11.4 s before and 9.3–11.7 s now; on average the new build is about a second slower there, and the download itself is not the reason. A real tablet still has to be timed.
- **The crash you saw once:** three whole runs in one process, one split over three, and GitHub's own run all ended well (9,919 checks and the count guard). The game and its tests start no thread of their own, so it points to the engine or the machine. Keep the log if it comes back.
- **Nothing was changed.**
