# The first visit: both discoveries together

Assignment 3 of the [curiosity briefs](../design/CURIOSITY_BRIEFS.md), 2026-12-24. For Codex.

**Verdict: no blockers. Both can go in together.** One small touch fix is open (the grain bin). The kitten left early in the version reviewed here; that is decided and changed.

| Reviewed | Commit |
| --- | --- |
| `main` | `8c44193940c67887d0d99734a7733d9d33f6eff2` |
| `claude/cottage-sunspot` | `4a989509c672f565b5c260bf6e829faac67e494c` |
| `claude/garden-pinwheel` | `e1ef48b067bd4eb4f0a74d79f019c613dcc3c212` |

The two merge without a conflict. The combination was a local throwaway branch and was not pushed. The cottage session was still working on how close the kitten passes to the furniture when this was written. **Anything newer than `4a98950` has not been reviewed.**

## The first confusing moment

**The kitten is gone before most children will touch the amber.** Each morning it leaves its basket and is out of the door about 6 seconds after the child wakes, as on `main`. A tap at 5.5 s still got the pounce. A tap at 7 s did not, and neither did one after 20 seconds with the letter. The light then hops over the rug by itself, which works, but the kitten is the heart of the scene.

- **Smallest fix:** let the kitten stay in its basket or in the warm spot longer on a sunny morning. This changes the morning route that brief 1 asked to keep, so it is a decision for the owner or Codex.
- **Decided, 25 December:** the owner chose to let the kitten stay. It now lies in its basket until the child goes out. The change, its checks and the new check counts are in [the cottage note](COTTAGE_SUNSPOT.md). It builds on `cb2b5d9`.
- **Related:** the bright spot on the rug is easier to see than the amber. Tapping the spot only walks the child onto it, as designed.
- **Observed:** the times and the taps above. **A guess:** that children will read the letter first, or tap the spot. Watch a child before changing more.

## The grain bin

From the far end of the garden path, where the map also sets the child down, the pinwheel stands just in front of the grain bin. The bin's touch area falls from 92 to 46 sample points, and a tap on its lower right spins the wheel. Its middle still works. From three closer places, all or nearly all of the bin answers. **Smallest fix:** move the pinwheel a little away from the bin, or trim its touch box on that side.

![The pinwheel just in front of the grain bin](curiosity-joint/grain-bin.jpg)

## What a child sees

| Before | During | After |
| --- | --- | --- |
| ![The kitten in its basket and the light on the rug](curiosity-joint/cottage-before.jpg) | ![The kitten has pounced on the light](curiosity-joint/cottage-during.jpg) | ![The kitten asleep in the warm spot](curiosity-joint/cottage-after.jpg) |
| ![The pinwheel at rest](curiosity-joint/garden-before.jpg) | ![The pinwheel turning](curiosity-joint/garden-during.jpg) | ![At rest with another colour on top](curiosity-joint/garden-after.jpg) |

The garden pictures are from `e1ef48b` alone, the cottage ones from the combination.

## What was tried

Presses and releases were `InputEventScreenTouch` events at 1024 × 768, in throwaway gardens.

- **Ignoring both:** letter, out of the door, plant, water, sleep. One tap each for the letter and the bed. Between the door and the garden the child was moved by the script.
- **Playing in either order:** each answers the first tap. Neither leaves anything in the save.
- **Fingers:** twelve quick taps all count. A slip of up to 20 canvas pixels is still a tap; at 30 (pinwheel) and 60 (amber) it steers.
- **Broken off:** the chase stopped at five moments in nine ways: letter, backpack, pause, going outside, sleep, title and back, new coat, walking along, Less motion. In all 45 there was one kitten, back at its morning, with nothing left running. The pinwheel came through planting, walking off, backpack, pause, sleep and title.
- **Two gardens:** each kept its own coat and trim, with one kitten.
- **Weather:** rain gives a raindrop, evening a glint, winter still has light. The pinwheel turns in rain and snow, and with a bouquet in hand. The butterfly lifts and lands.
- **Neighbours:** in the cottage the amber takes 22 of the bed's 124 sample points, at its edge. The letter, mirror, table and calendar are unchanged. In the garden every other target keeps its middle.
- **Browser:** the combined Web export in Chromium at 800 × 600 with touch: new garden, amber, bed, prayer, next morning's chase, a walk outside and the pinwheel. No page errors.

![The chase in the browser](curiosity-joint/browser-chase.jpg)

![The pinwheel in the browser](curiosity-joint/browser-pinwheel.jpg)

## Numbers

All on a software renderer. They say nothing about a tablet's frame rate.

| Same view and settings | `main` | With the feature |
| --- | --- | --- |
| Cottage at rest, draw calls | 569 | 579 (both features) |
| Garden at rest, draw calls | 1,088 | 1,098 (pinwheel only) |

- Turning the wheel added no draw calls beyond the drift `main` shows over the same frames.
- Script time while either one plays is within the noise of the idle game.
- Suite on the combination: **6,289 checks, 0 failures**. Content validation: 0 problems.

## For the merge

- `MIN_CHECKS` in `tests/test_runner.gd` was **6288** for the two commits above. With the kitten that stays, and `claude/nifty-brown-a73kyb` at `c91861d` as well, it is **6454**.
- `assets/rehearsal.tres` needs no change: a bake from the combination finds the same 65 looks.
- `tests/guide_route.gd` passes with these two together. The `claude/play-performance` session reports that it needs a correction once that branch is in as well. That combination was not tested here.

## Not tested

A physical tablet, Safari, sound by ear, and a real child's first visit.

## Try it again

1. `git switch -c review/curiosity origin/main`, then merge the two commits above.
2. Import, set `MIN_CHECKS` and run the suite as in [HANDOFF.md](../../HANDOFF.md).
3. Begin a new garden. Tap the amber within 5 seconds for the pounce. Begin another, read the letter first, then tap it. (With the kitten that stays, both give the pounce.)
4. Walk down the garden path to its far end. Tap the lower right of the grain bin from there.
