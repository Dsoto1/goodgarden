# A child's view of the village

A child coming up to a fork should be able to see their feet, where the path goes and the next thing they can touch. These are game captures from the low scenery setting. The walk starts from `aa0fe7e` and is independent of the trial garden's [bluebird tree branch](https://github.com/Dsoto1/goodgarden/tree/codex/orchard-canopies).

## Before and after

| On the way | Before | After |
| --- | --- | --- |
| **Miriam's gate**. The post sits on the far verge. The bird and its trail lead through the middle of the gate. | ![The post covers the child](village-walk/miriam-before.jpg) | ![The child stands in the opening](village-walk/miriam.jpg) |
| **The chapel turn**. The boards stand to one side where the bridge meets the square. | ![The child behind the chapel sign](village-walk/west-before.jpg) | ![Clear fork with the sign on the left](village-walk/west.jpg) |
| **Walking piano**. The apple trees grow in an arc behind the piano. The manger stands beside it, with room to tap it separately. Keep the whole keyboard clear when scattering shrubs too. | ![Trees and manger on keys](village-walk/fruit-before.jpg) | ![Exposed keys with the manger to the right](village-walk/fruit.jpg) |
| **Wool Cottage**. Follow the bend to the sheep. The barrel moved back and the camera looks over the roof without turning the child around. | ![Close view at the old bend](village-walk/sheepfold-before.jpg) | ![The next stretch stays visible on the new bend](village-walk/sheepfold.jpg) |
| **Christmas spruce**. Just behind the tree, the camera rises. On the main path the child still looks down the avenue to Bellhaven. | ![Branches cover the view](village-walk/spruce-before.jpg) | ![The child and the way forward are visible over the tree](village-walk/spruce.jpg) |
| **Coming home**. Dot used to run straight through the coop and intercept a tap while hidden. Hetty and Dot now come up on the left, Pearl on the right. | ![Tapping this door used to pet an unseen hen](village-walk/coop-before.jpg) | ![The hens are outside. The tap opens the door](village-walk/coop.jpg) |

The camera stands at the same player position in each pair except at Wool Cottage, where the pictures follow the old and new paths at the same point east. The coop pair isolates the welcome change. The earlier pairs hide the interface for comparison.

## Touch with the buttons showing

| Past Wool Cottage | At the gate | At the manger |
| --- | --- | --- |
| ![The bend stays above the backpack](village-walk/turn.jpg) | ![The bell and the sheep](village-walk/sheep.jpg) | ![The child can visit the manger separately](village-walk/manger.jpg) |

The first portrait walk opened the backpack instead of turning the corner. The final framing leaves room for that same tap. At home, the sun and moon hang beside the path and the lantern stands clear of the garden sign. By the overlook, the Bellhaven sign is beyond the low wall, clear of the seat.

On a readable road sign, try either end of the painted plank or the post. Tapping the grass under the arrow still means walk. The tap box comes from the actual plank before batching. Decorative directions stay passive.

The walk also follows the same path [back from the sheepfold](village-walk/return.jpg).

### With the bluebird tree

| Looking towards the village | Approaching the tree from the pond path |
| --- | --- |
| ![The open path at the cottage fork](village-walk/bluebird-lane.jpg) | ![The tree visible by the bench, away from the path](village-walk/bluebird-approach.jpg) |

A temporary copy included the runtime changes and art from `codex/orchard-canopies` at `791e32d`. In the trial garden, `tools/orchard_yard.tscn -- --walk --bird` reached the painted meadow in landscape. The same walk without `--bird` opened it from the crown in portrait. The ordinary village walk was also repeated with those files present. The two branches remain separate for the lead.

### Twelve entrances

![Approaches to the twelve doors in the test](village-walk/doors.jpg)

From left to right, the first two rows are Honey House, Blue Music Room, Quilt Maker's, Clockmaker's, Wool Cottage and River Cottage. Then come the Potting Shed, Windmill, Watermill, Hen House, bakery and workshop. Each test taps the door from the street, checks the room it opened and returns by the outdoor anchor for the next test. It does not manually walk back out of each room.

## Repeating the walk

Use Godot 4.3 with an imported project, a fresh data directory per run and one foreground window at a time. Changing window focus between finger down and finger up cancels a tap. On Linux, from the project root, run

```bash
for route in lanes doors winter
do
  XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --audio-driver Dummy --resolution 1024x768 res://tools/village_walk.tscn -- --out="/tmp/land-$route" "--$route"
  XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --audio-driver Dummy --resolution 768x1024 res://tools/village_walk.tscn -- --out="/tmp/port-$route" --still "--$route"
done
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 res://tools/village_walk.tscn -- --survey
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 res://tests/test_runner.tscn
```

The walk sets up day 72 with a planted orchard and selected chapel visits. It uses the walking camera, simulated finger presses and releases through the game input system, and the normal interface. It places the child at the start of each short walk. The three taps across the front of the keyboard check the eight natural keys in order. Sound is disabled for these tests.

The survey samples path centre lines at most half a metre apart in the valley, village, garden, home and chapel regions. It projects nearby doors and selected activities onto the view, skipping those outside the picture or within 25 pixels of its edge. It reports where the world picker chooses something else. Review those cases before treating them as bugs. A moving animal can be a legitimate tap. This check alone cannot detect an overlapping button or judge what looks clear to a child.

## What changed for tablets

The change uses existing scenery, two local camera triggers and the current tap picker. Only one new trigger is active outside Christmas. There is no new recurring scan, model, texture, material, shader or rendering pass. Sign dimensions are captured while building the sign. The survey and screenshot tools are separate scenes. No save format or lesson data changed.

Draw calls in individual matching 1024 × 768 game views, low scenery, HUD off, Godot 4.3 Compatibility on Linux with Mesa llvmpipe. Moving characters and the amount of the village inside the camera affect these counts.

| Place | Base | New |
| --- | ---: | ---: |
| Garden gate | 600 | 595 |
| Chapel turn | 394 | 391 |
| Walking piano | 564 | 561 |
| At the new bend, same requested position | 233 | 298 |
| Sheep gate | 370 | 365 |
| Path behind the coop | 715 | 736 |
| Bellhaven bench | 205 | 209 |

The wider view at the bend costs 65 extra draws and shows the next stretch of path. The old view was tight against a building. These are snapshots of drawing work. Tablet frame time, temperature and battery use still need a device check.

## Findings for the lead

- Godot 4.3 on the village branch from `aa0fe7e` returned **9,829 checks, 0 failures** including the count guard. No script errors. The headless run logged dummy mesh, scene tree, zero axis and resource cleanup diagnostics as well as deliberate failed save cases. The six rendered walks passed without runtime errors.
- The village branch adds eight checks, including the greeting route. Combine the test floor with any other branch's additions and run the full suite again after integration.
- Both window shapes ran with low scenery, portrait with Less motion. On a physical tablet, try the sheep path both ways with the backpack closed, then after opening and closing it. Take a second look behind the spruce and at the grain bin as the hens come home.
- The 538 sampled positions produced 274 in-frame centre checks. Seven selected Dot during the original homecoming in this run. After separating the greeting spots the same survey returned zero mismatches. A separate simulated press on the door during the greeting opened the Hen House in landscape and portrait.
- The full game also contains distant regions, seasonal activities and moving townspeople outside these samples. The bluebird tree in the Learning Orchard is a separate change. The combined release will need its own run.

## The lead's review

27 December, on the combined build with the bluebird tree. **Simulated, no tablet.**

![The cottage fork, the lane, the chapel turn and the sheepfold in portrait](village-walk/lead-portrait.jpg)

- All six walks passed again: lanes, doors and winter, in 1024 × 768 and in 768 × 1024 with less motion. Eight piano keys in order, the manger, the sheep path both ways, both ends of the road sign, twelve doors.
- The survey gave the same result as yours: 538 stops, 274 targets, no mismatch.
- In portrait the chapel sign is large in the picture when a child stands at Honey House's door. The child and the door stay clear of it, so it stays where it is.
- **Nothing was changed.**
