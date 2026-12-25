# The garden pinwheel

Assignment 2 of the [curiosity briefs](../design/CURIOSITY_BRIEFS.md), built from `8c44193`. On `main` since 25 December 2026.

Stand on the path in the child's garden and look past the left-hand beds. A folded paper pinwheel stands among five daisies. Tap it.

![Two taps: the wheel turns, the daisies bow, the butterfly goes from the daisies to the roses](pinwheel/turn.webp)

The wheel takes a moment to feel the breath, runs down like a toy on a pin, rocks and rests. The daisies bow one after another, nearest first. One loose petal rocks down into the grass. If the butterfly is sitting on one of the child's flowers, the breeze lifts it and it comes down on the next one, or on the same one if there is no other. Every turn ends with a different colour on top.

![Six moments of one turn](pinwheel/daisies.jpg)

| One sheet matches the garden's trim |
| --- |
| ![Green, blue, violet and coral trims](pinwheel/trims.jpg) |

| Dusk, rain, autumn and snow |
| --- |
| ![The daisies sleep under the snow, the pinwheel still turns](pinwheel/weather.jpg) |

| Less motion: before and after a tap |
| --- |
| ![The next colour is on top and the brass has caught the light](pinwheel/still.jpg) |

There is no prompt, picture or glow pointing at it. The brass flashes once as the child comes into the garden. Nothing is saved, counted or said.

## What to keep

- **It answers at once from anywhere in the garden** (`FINGER`, 7 m), so nobody is sent walking. Because of that the pinwheel keeps itself out of the nearby prompts: beside the beds "Plant a seed" still comes first. A finger that slides past is steering, as everywhere else.
- **The turn is worked out, not added up.** `_plan` picks the resting sheet first and bends the run-down very slightly to reach it. At 12 and 60 frames a second it ends in the same place. More taps push it on up to `FASTEST`.
- **It sleeps.** Processing is off at rest, stops when the pinwheel leaves the view, and a tablet that wakes up mid-turn finds it at rest.
- **The butterfly belongs to `BloomVisits`.** The pinwheel only emits `breeze`. `lift()` does nothing in rain, snow or winter, under Less motion, in mid-flight or while the butterfly rides the bouquet.
- **The stick is at (-5.26, 11.2)**, 0.6 m nearer to the front bed than in the pictures above. Beds, pennants, sign, pickable flowers and the lane to the hens are clear of it.
- **The grain bin keeps every tap on its own shape** (the joint review's finding). From the end of the path the wheel used to stand in front of the bin and took a third of it even without the grass around. From its new place the bin shows clear above it. The wheel also answers only to a finger on itself now (`leaves_room` in `interactable.gd`): the grass between belongs to the things one needs. `tests/cottage_garden.gd` presses 25 points of the bin and 8 on the rim of the wheel from four places.

![The garden from the end of the path](pinwheel/moved.jpg)

- The sound is the existing page rustle, on every other tap while it is already turning.

## Checks

- Full suite: 6,211 checks, 0 failures (6,172 on `8c44193`, the counting check included in both). The 39 new ones are in `tests/cottage_garden.gd` and `tests/bloom_visits.gd`. They press and lift a finger on the pinwheel through the player's own touch code with empty beds, and cover drumming taps, steering past it, a flower picked in mid-flight, changing trim in mid-turn, rain, snow, Less motion and an unchanged save.
- The corner is a busy one, so the screen was also sampled from eight standing places with the pinwheel's touch on and off. Taps on the grain bin, the beds and the flowers to pick still reach them, apart from a few pixels against the paper's rim. The open grass between the bin and the wheel now goes to whichever is likelier. A hen beside the wheel is petted; one directly behind the paper may not be.
- Content validation: 0 problems.
- **`assets/rehearsal.tres` is unchanged.** A fresh bake finds the same kinds of material with and without the pinwheel (24, 14, 13 and 13). Bake it once for the combined branches.

Cost in the garden with eight plots in flower, 1024 × 768 on a software renderer, medians of 45 frames, two rounds each:

| | main | at rest | turning |
| --- | --- | --- | --- |
| Balanced, draw calls | 676–678 | 679 | 680–681 |
| Low, draw calls | 578–582 | 580–581 | 583–584 |
| Balanced, frame | 231–237 ms | 223–237 ms | 221–233 ms |
| Low, frame | 174–186 ms | 152–170 ms | 154–159 ms |

The differences in frame time are the machine's own noise; a software renderer says nothing about a tablet's frame rate. The script takes about 0.02 ms per frame while turning. Painting the wheel in a new trim takes 4–5 ms, once, when the sign changes.

## Still to check

- **A physical tablet:** frame pacing while it turns beside a full garden with a pet, and whether small fingers find it without being told.
- **The browser build.** No web export was made for this branch.
- **The sound by ear,** against the garden's music and birds.
- **Together with assignments 1 and 3,** which were not on the remote when this was finished.
