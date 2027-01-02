# Follow the wagon tracks

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game revision `144f6c5`](https://github.com/Dsoto1/goodgarden/commit/144f6c5867b6f7f97671a477bb626e490f9d90cb)

**To try the walk today**, open **Parent Academy → Try a day → Creation & Home → Mon 8 → Morning → Open day 8**. This opens a sample garden. The child’s garden stays where they left it. Farm Road opens on the second Monday even if the child missed a letter.

[Updated 2 January 2027](LITTLE_GARDEN.md) · The sign now waits south of both gardens. The original tour and checks below predate the move.

## At the cottage

Hannah asks, “Can you spot the windmill?” Tap **Walk there** and the child walks out of the cottage, round the beds and up the lane. **Go by map** takes the quick way. **Later** leaves the morning open.

| Hannah’s letter | A red barn past both gardens |
| --- | --- |
| ![Hannah’s invitation with three choices](farm-road/letter.jpg) | ![The Farm sign at the bend beyond both gardens](little-garden/south.webp) |

Outside, follow the wheel tracks south between the gardens. At the bend, tap the **red barn on the Farm sign** or follow the tracks with short taps. A tap on the ground replaces the rest of a sign walk. It’s fine to change your mind, stop for the sheep or go home early.

## Up the hill

The paired ruts start by the garden, turn past the wildflowers and lead over the rise. The camera comes round as the lane bends. Look to the right for Meadow Mill. The red barn and silo are on the other side of the lane.

![The child follows wagon tracks uphill with Meadow Mill in view](farm-road/meadow.jpg)

### A moment with the ewe

She stands across from the drover so a finger can choose either one. A pat brings a woolly reply and hearts, and the garden remembers the pat. Tapping the drover gets his greeting. Neither is required to reach Hannah.

| Choose a side | The ewe answers |
| --- | --- |
| ![The drover and ewe have their own space on opposite sides of the lane](farm-road/verges.jpg) | ![Hearts above the ewe and a reply about her soft wool](farm-road/pet.jpg) |

## The way home

Tap the **blue cottage on the Home sign** between the red barn and the farmhouse. The child follows the tracks all the way to the blue door. To walk a little at a time, tap the tracks near the bottom of the screen as you leave the farm. The garden comes back into view around the bend. The map still has its Home shortcut.

| The blue cottage sign | Rounding the bend at home |
| --- | --- |
| ![A child arrives at the farm with the blue Home sign on the left](farm-road/arrival.jpg) | ![Looking back toward the child’s garden and cottage](farm-road/return.jpg) |

![Back at the open blue door](farm-road/home.jpg)

## Snow and reduced motion

The wheels leave grooves in snow. Turning off motion keeps the sails still. This view uses the same road with the Christmas setting on.

![Snow tracks in the foreground and the mill in the distance](farm-road/winter.jpg)

## For the next playtest

- Check that a child sees the barn and finds their way home without help. Try leaving the lane to pat the ewe, then follow the tracks again. There is no required order or reward to collect.
- Walk the lane with one finger on a physical tablet. Check the return at the bottom of the screen, the two signs, the bank near the drover and the approach to the cottage after rain.
- Keep the lane open for fingers. The warm-weather flowers share a MultiMesh. The wheel marks use the existing terrain shader and road data. Only the sails of the existing mill turn, gated by visibility and reduced motion. No new background simulation or save format.

## Original checks for `144f6c5`

Godot 4.3 ran **10,579 checks including the count guard, 0 failures**. Content validation covered 226 activities, 253 days and 10 dialogues. [Branch checks](https://github.com/Dsoto1/goodgarden/actions/runs/53027731227) · [Main checks and web build](https://github.com/Dsoto1/goodgarden/actions/runs/53028552753) · [Playtest publication](https://github.com/Dsoto1/toshiroplay/actions/runs/53029190145).

The screen test in [farm_walk.gd](../../tools/farm_walk.gd) starts a disposable day 8 garden. It projects points into the viewport and sends touch presses and releases to the game. It checks the child’s position after each stretch. The door test also checks holding a direction across the threshold. The first-trip test covers the week-one gate, the options in the letter, the two signs and the map.

- **43 ground taps** on each round trip. Spring at 960 × 720 and Christmas with reduced motion at 1136 × 640 used the Linux OpenGL renderer at 30 simulated frames per second. The largest camera turn measured in either run was under one degree per frame.
- **A detour** at 960 × 720. The touch test selected the ewe during Hannah’s walk, checked for a recorded pat that day, then selected the drover.
- **Two sign taps** in a separate headless run. One tap on Farm and one on Home. **Walk there** was tested separately from inside the cottage at 1024 × 768.
- **Live web build `144f6c5`** in Linux Chromium. A fresh browser profile kept the first letter, journal entry and level after closing the tab immediately on save. The test also checked pause, the journal, full screen, rotation and audio output.
- A second disposable profile started at the porch on day 8. Touch input alone opened the garden and selected the two signs on ToshiroPlay. The test simulated leaving the page to check the saved position at each stop. It reached the farm lane and returned to about a quarter metre from the cottage door. No map taps or keyboard movement.
- The checks used simulated touch on Linux. The fixed time step measures movement per simulation frame. Physical iPad and Android frame times, Safari and a child’s unaided playthrough remain to be checked.

| Public test at the farm | Public test back at the porch |
| --- | --- |
| ![The farm lane after touching Farm](farm-road/live-farm.jpg) | ![The cottage after touching Home](farm-road/live-home.jpg) |

The branch run logged the same headless diagnostics as the previous release, including 190 null tree parameters, two transform requests outside the tree and one zero rotation axis. The pictured walks used a renderer.

Run in an imported checkout with a fresh save directory for each pass.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 960x720 res://tools/farm_walk.tscn -- --out=/tmp/farm
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 1136x640 res://tools/farm_walk.tscn -- --still --winter --out=/tmp/farm-snow
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 1024x768 res://tools/farm_walk.tscn -- --signs --out=/tmp/farm-signs
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 1024x768 res://tools/farm_walk.tscn -- --letter --out=/tmp/farm-letter
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --resolution 960x720 res://tools/farm_walk.tscn -- --detour --out=/tmp/farm-detour
```
