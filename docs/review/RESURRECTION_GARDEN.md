# The Garden of the Resurrection

A walkable limestone garden with olive trees, white lilies and a rock-cut tomb,
for the [Easter celebration](../ROADMAP.md#easter-morning) to come. Branch
`claude/resurrection-garden`, from main `3b522e8`.

**The Easter story in it can be played** as a preview, from Good Friday on:
[the prototype](EASTER_PROTOTYPE.md) and [the storyboard](EASTER_STORYBOARD.md).

**It is off.** The game never makes it, on any day, until the lead adds the
hook below. This branch touches two shared files: the list and count in
`tests/test_runner.gd`, and two lines in `World.outdoors()` that let a place with a floor of
its own say where its entrance is. Without the garden they do nothing.

**It is a place, not a claim.** The shape of the hill, the round stone in its
channel, the bench along the wall, the folded linen and the plants are an
artist's choices, inspired by rock-cut tombs of that time. Nobody knows just how
this garden looked. The folded linen comes from John 20, not from Matthew 28,
and is waiting for the Scripture review: it is one node (`tomb.linen`) and can
be hidden with one line.

## Pictures

All rendered by the game itself (`tools/resurrection_shots.tscn`). *Before dawn* has been
made bluer since picture 7, to agree with the painted dawn.

| | |
|---|---|
| ![](resurrection-garden/00-opening.jpg) The opening in the valley | ![](resurrection-garden/01-approach.jpg) 1. The approach |
| ![](resurrection-garden/01b-bend.jpg) Round the bend | ![](resurrection-garden/02-garden-daylight.jpg) 2. The garden in daylight |
| ![](resurrection-garden/03-stone-closed.jpg) 3. The stone closed | ![](resurrection-garden/04-stone-half.jpg) 4. Halfway |
| ![](resurrection-garden/05-stone-open.jpg) 5. Open | ![](resurrection-garden/05b-stone-close.jpg) Close by |
| ![](resurrection-garden/06-chamber.jpg) 6. The chamber | ![](resurrection-garden/09-from-the-seat.jpg) 9. From the bench |
| ![](resurrection-garden/07-before-dawn.jpg) 7. Before dawn | ![](resurrection-garden/08-resurrection-morning.jpg) 8. Resurrection morning |
| ![](resurrection-garden/10-quiet-friday.jpg) Quiet Friday | ![](resurrection-garden/11-saturday-waiting.jpg) Saturday, waiting |

![The stone rolls away](resurrection-garden/stone-rolling.gif)

The stone at its true speed, ten pictures a second.

## What grows here, and why

The plants follow [Landscape with purpose](../design/ART_DIRECTION.md#landscape-with-purpose).
Before, grass and flowers were scattered evenly by chance and three groups of lilies hid a
path. Now every group is placed by hand in one short list (`garden_plants.gd`):

| Plant | Where | Why there |
|---|---|---|
| **Olives** | The quiet path, across from the tomb, the west, over the way in, the rim, the hill | Old trees somebody planted for shade. They stand where they stood; none hides a path, the tomb or the child. |
| **White lilies** | Both sides of the tomb, at the olives' shade, by the bench, along the rock | Deep soil and shelter. One stands alone on the lawn: the one the child waters. |
| **Yellow flowers** | The sunny rim and the foot of the western rock | They want sun |
| **Purple bells** | Under the olives, along the eastern rock, the lane | They keep to the shade |
| **Thyme** | Warm stones, the steps, the bench | It creeps over warm stone, and smells sweet where people pass and sit |
| **Long grass** | Rim, corners, foot of the rock | Where nobody's feet reach |
| **Open lawn** | Between the paths and south of them | Room to run, and the tomb in sight |

| Before | Now |
|---|---|
| ![](resurrection-garden/planting/bend-before.jpg) | ![](resurrection-garden/planting/bend-after.jpg) |
| ![](resurrection-garden/planting/bench-before.jpg) | ![](resurrection-garden/planting/bench-after.jpg) |
| ![](resurrection-garden/planting/west-before.jpg) | ![](resurrection-garden/planting/west-after.jpg) |
| ![](resurrection-garden/planting/plan-before.jpg) | ![](resurrection-garden/planting/plan-after.jpg) |

Upright, on Light: every group is still there, only smaller.

![](resurrection-garden/planting/portrait-light.jpg)

Checked by walking all the paths both ways with the child's own camera and the buttons
showing, at 17 stops, on High at 4:3 and on Light upright. Everything near enough to use was
then tapped once where it is seen: 15 of 15 taps found it. To do it again:

```bash
godot --path . --resolution 768x1024 res://tools/resurrection_shots.tscn -- --walk --quality=low --out=/tmp/walk
```

The new planting is about 25,000 triangles lighter on Light (the lane 235k → 210k, the middle
219k → 194k), with as many draws. The table under *What it costs* is from before it.

## Try it

```bash
godot --path . res://tools/resurrection_preview.tscn
```

The child stands before the opening behind the chapel library, past the white
lilies and the round stone of the after-story discovery. A panel on the left has
the five lights, the stone, the prepared camera pictures, Less motion and the
picture quality. P hides the panel, 1 to 5 change the light, Space rolls and
holds the stone. Add `-- --inside --state=before_dawn` to start in the garden.
The preview has a save of its own and is left out of every build.

## Where it is

The valley has no room behind the chapel for a hill of this size without moving
other things, so the garden is a connected place, like the rooms behind the
painted doors. It stands at x 2600. In the valley there is only the opening: two
shoulders of rock, an olive tree and a few worn stones on the western edge at
(-35.9, -29.4), where nobody could walk before. No building, path or activity
was moved.

## For the story's director

Everything goes through `resurrection_garden.gd`:

| Call | What it does |
|---|---|
| `show_state(id, seconds, keep_stone)` | The light and air of `quiet_friday`, `saturday_waiting`, `before_dawn`, `resurrection_morning` or `open_garden`, at once or slowly. The stone goes to where that state has it, unless `keep_stone`. |
| `roll_stone_away(seconds)` | The whole opening. For the angel's scene only. |
| `stone.hold()`, `stone.go_on()` | Wait where it is, and carry on. |
| `stone.seek(share)` | One moment of it, 0 closed to 1 open, for a timeline. |
| `rest_stone(open)` | Closed or open at once. A child inside is brought out first. |
| `frame(shot)`, `release_frame()` | A prepared camera picture (`SHOTS`): `approach`, `whole_garden`, `tomb`, `stone_close`, `doorway`, `angel`, `women_at_tomb`, `meeting_on_path`, `chamber`, `far_hills`. |
| `mark(id)` | A free place for somebody (`MARKS`): `angel_on_stone`, `angel_by_door`, `mary_magdalene`, `other_mary`, `guard_left`, `guard_right`, `risen_jesus`, `women_meet_him`, `child_watches`, `in_chamber`, `hill_top`. |
| `presentation()`, `restore(d)` | What to remember, and how to come back to it. |

Signals: `stone_moved(phase)` (closed, stirring, rolling, settling, open),
`tomb_opened`, `state_changed(id)`. `stone.moved(share, uncovered)` runs along
with the movement, for sound and light. There is no sound for the stone yet.

A slow sunrise with the opening in it:

```gdscript
garden.show_state("before_dawn")
garden.show_state("resurrection_morning", 14.0, true)
garden.frame("angel")
garden.roll_stone_away(9.5)
await garden.tomb_opened
```

Nobody stands on the marks yet, and no words are shown. Scenes with people still
need their own check that nobody stands in the channel (z -9.25 to -8.36).

**The child does not open the tomb.** Nothing they can touch reaches the stone.
A test lists every single thing in the garden that answers to a finger.

## How the stone moves

It stands where `share` says, never where added-up frames would put it, so it
looks the same on a slow tablet. It turns by exactly the ground it covers over
its radius of 1.1 m. It gives twice, a little, then goes; it slows, comes up
against the end of its channel and rocks back. A pool of 16 dust specks and 9
crumbs is made once. The light in the chamber follows the open part of the
doorway. With Less motion all of it is one quiet cut, with the same signals.
Leaving in the middle brings it back to where it last rested.

## For the lead: putting it in the game

1. One line at the end of `World._ready()`, after `christmas.build(self)`:

   ```gdscript
   if ResurrectionGate.is_on():
   	ResurrectionGate.new().build(self)
   ```

   with `const ResurrectionGate := preload("res://scripts/world/resurrection/resurrection_gate.gd")`.
   `is_on()` reads the project setting `good_garden/resurrection_garden` (absent,
   so off) or the user argument `--resurrection-garden`. The Easter event can put
   its own condition there.
2. Nothing is loaded before the child walks up to the opening. There the shapes
   are made, a few milliseconds in each frame, from about 16 m before the
   opening (five seconds' walk); walking in then puts them together. Leaving
   takes the garden out of the scene, whole.
3. While the child is inside, `SaveService.player_provider` answers with the step
   before the opening. A save made in here opens in the valley, also in a copy
   without the garden. Nothing about Easter is saved: `remembered` lasts for one
   sitting. The lasting record belongs to the save migration.
4. The garden wears its own sky and sun, only on the camera. The valley's sky,
   weather, evening and day are not touched. The guide bird sleeps meanwhile.
   Going in ends a walk the child asked for on the map, and in here the map offers none.
   Outside, the bird does not take the old walk up again, but comes when it is asked.
   On the map the child stands where they went in, behind the chapel.
5. After switching it on, bake the material rehearsal once more
   (`tools/bake_rehearsal.tscn`). The garden uses no new shader, but a few
   materials of its own.
6. `MIN_CHECKS`: this branch adds 167 to the others' (100 for the garden, 67 for the Easter story).

## What it costs

Measured in the real game at 960 × 600 with a **software renderer**, without a
graphics chip. The milliseconds only say how the places compare with each
other. They are not tablet times.

| Place | High: draws | faces | ms | Light: draws | faces | ms | Memory, buffers (Light) |
|---|---|---|---|---|---|---|---|
| Valley, before the chapel | 675 | 743k | 1020 | 398 | 381k | 166 | 271.1 MB, 98.8 MB |
| Valley, by the lilies, no gate | 462 | 592k | 1071 | 285 | 313k | 203 | 271.1 MB, 98.7 MB |
| The same, gate standing | 466 | 613k | 1086 | 287 | 327k | 214 | 271.6 MB, 101.6 MB |
| Garden, the lane | 105 | 480k | 489 | 80 | 236k | 121 | 273.2 MB, 101.7 MB |
| Garden, the middle | 95 | 476k | 439 | 67 | 219k | 111 | 273.3 MB, 101.7 MB |
| Garden, in the chamber | 68 | 389k | 235 | 42 | 170k | 68 | 273.4 MB, 101.7 MB |
| Garden, the stone rolling | – | – | – | 60 | 215k | 104 | 273.4 MB, 101.7 MB |
| Valley again | – | – | – | 248 | 299k | 202 | 273.4 MB, 101.8 MB |
| Valley, after four visits | – | – | – | 248 | 299k | 192 | 273.4 MB, 101.8 MB |

Entering for the first time took 32 ms after the approach had made the shapes,
later visits about 6 ms. Without the approach (the preview's `--inside`) making
everything took about half a second.

The walk up was smoothed afterwards. Shaping the garden, timed by itself
(headless, on this machine, at High):

| | Before | Now |
|---|---|---|
| Longest piece in one frame | 85–103 ms | 7–8 ms |
| Next longest | 72, 48, 34 ms | about 6 ms |
| All pieces together | about 470 ms | about 305–365 ms |
| Frames it is spread over | 31 | 67–78 |

It takes a quarter of each frame, never less than 4 ms or more than 8
(`BREATH` in the gate), and stops for the next frame as soon as that is used up,
so a slower tablet takes more frames for it and not much longer ones. A child
who gets there first still finds a whole garden: the rest is then made at once,
behind the same step. The shapes are the same as before, corner for corner; only
the soft shading of the turf above the tomb now runs on smoothly over the edge
of the part that lifts. Closing the game half way through makes Godot mention an
unfinished shape in its log, nothing more. No lamp casts a
shadow, and there are no new pictures or models.

At High, the run was stopped by its time limit after the chamber, so the rolling
stone and the return were measured at Light only.

## Checks

`tests/resurrection_garden.gd`, 100 checks in a garden of their own: the planting (groups off
the paths and out of the rock, no lilies before a path, open lawns, every group on Light, the
butterfly's perches); the guide bird, called for a walk from the map and then taken in here; the rolling sums; the shaping in small pieces, against the same made in one go; the walk up; the way in and out; walks to five places; a whole visit with single taps
on the screen, from the lane into the chamber and out (this found a tap ahead
that meant "go back", and a tap on the stone that led inside); the
walls pushed from six sides; the camera's view of the child; the closed stone;
the roll with somebody standing by; holding, breaking off and shutting with a
child inside; the five lights; Less motion; the bench; six visits in a row
without anything left behind; the Light picture quality; the save; and going to
the title from inside, which crashed the first version.

## Still open

- **No real tablet has seen it.** Touch was simulated. Please try the bend, the
  chamber and the walk up to the opening on an iPad.
- The scene itself: people, words, sound, music and the angel are not made.
- The folded linen, and the names of the marks, for the Scripture review.
- A new picture quality chosen inside the garden plants anew at the next visit.
- The garden's name and its three prompts are in English only.
