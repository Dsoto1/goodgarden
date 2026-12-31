# A breeze in the valley

[Play the game](https://toshiroplay.com/play/the-good-garden/) · [Phase 1 lighting](STORYBOOK_LIGHT.md) · [View code](https://github.com/Dsoto1/goodgarden/commit/ee6cc1b926ad6f6954a40b570339331bbdccb2a3)

Walk to a tree on the riverbank in fair weather. Pause for a few seconds with empty hands. Watch the grass turn, the leaves move overhead and the child's face lift. The expression happens once per quiet pause. There is no prompt to follow and nothing to collect.

[![The child pauses in the breeze](storybook-breeze/breeze.gif)](storybook-breeze/breeze.gif)

[Open the larger recording](storybook-breeze/breeze.mp4). A closer camera shows the gesture and the grass together. The recording uses a fixed simulation step, with the HUD hidden and no audio. Its playback speed is independent of the performance measurements below.

## How the movement fits into play

* Each blade stays anchored. Grass and branches share a traveling wave in world coordinates. Existing brush marks catch the light in the meadow, away from the ruts in the road.
* The tree footprint that keeps feet away from a trunk also sizes the patch of light around it. The surface uses the same two triangles as before, with a wider footprint. It reuses the pigment sheet. Rain, snow and dusk fade the effect.
* Only the player has this idle gesture. Approaching an object, a held item, a conversation, a glance, sitting down, the walking piano and the parade take priority. The gesture does not move the child's feet or the camera.
* Less Motion stops all three effects. Light and the second step of Auto skip the traveling meadow glimmer and the canopy pattern. Branches keep a smaller sway until Less Motion is turned on.

![By the stepping stones](storybook-breeze/river.jpg)

## Cost and scope

These are two fresh runs of the [Phase 1 scene](../../tools/light_study.gd). The left column uses the published Phase 1 code in `3ac271f`, with the subsequent notes. The right uses `ee6cc1b`. Both ran Godot 4.3 Compatibility on Linux with Mesa llvmpipe, three renderer workers, 1024 × 640 and Balanced at 85% scale. Each view has four warm-up draws, one still capture and a further draw before nine timed intervals. The fixed 30 Hz simulation step controls the game clock only.

All ten views matched one for one in draw calls and primitives. Dappled light reuses a trunk's existing quad, so the renderer covers more pixels around that tree and reads the existing pigment sheet. No new light, render pass or texture file was added.

In the five daytime views the pooled median went from 1,084.2 to 973.1 ms. The farm and winter square were slower individually. Prioritize those on a real tablet. All ten views also rendered on the second step of Auto at 63% scale with the sun shadow map off.

Median wall time across the 90 software draws per build went from 1,220.6 to 1,228.0 ms (+0.6%). This shared environment has highly variable timing. A [physical tablet walk](../TABLETS.md) remains open.

| View | Draws before → after | Primitives before → after | Median wall ms before → after |
|---|---:|---:|---:|
| Cottage door | 816 → 816 | 869,006 → 869,006 | 1,196.6 → 1,257.6 |
| Child’s garden | 793 → 793 | 839,199 → 839,199 | 1,329.5 → 923.7 |
| Square | 476 → 476 | 716,844 → 716,844 | 1,485.1 → 1,581.6 |
| Chapel | 222 → 222 | 241,138 → 241,138 | 429.1 → 418.5 |
| Farm Road | 260 → 260 | 317,628 → 317,628 | 844.1 → 970.5 |
| Inside the cottage | 344 → 344 | 364,402 → 364,402 | 765.6 → 804.3 |
| Golden hour | 787 → 787 | 802,533 → 802,533 | 1,096.6 → 1,113.6 |
| Lamplight | 443 → 443 | 700,823 → 700,823 | 1,647.9 → 1,759.1 |
| Night | 444 → 444 | 705,216 → 705,216 | 2,935.4 → 1,730.3 |
| Christmas | 531 → 531 | 793,599 → 793,599 | 1,504.1 → 1,820.5 |

[Raw frame samples and counts](storybook-breeze/measurements.json) · [Lighting study instructions](STORYBOOK_LIGHT.md#repeat-the-comparison)

## Verification

[Branch](https://github.com/Dsoto1/goodgarden/actions/runs/53040872977) and [main](https://github.com/Dsoto1/goodgarden/actions/runs/53041628777) passed 10,593 checks including the count guard. The rehearsal sheet was regenerated. The [published build](https://github.com/Dsoto1/toshiroplay/actions/runs/53042502007) was checked against the full revision in both the public pointer and the game iframe.

The [OpenGL study](../../tools/breeze_study.gd) compares rendered frames ten simulation steps apart. Grass, crown, meadow and dappled light each changed in normal play and remained identical under Less Motion. The canopy pattern remained still in rain and on Light. Run this in an imported project with an OpenGL display.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --resolution 640x400 --fixed-fps 12 --rendering-driver opengl3 res://tools/breeze_study.tscn
```

On the live site a disposable garden in Chromium on Linux kept the first letter, journal entry and chosen level after an immediate tab close and reopen. Touch opened the backpack and scrapbook. Keyboard input, pause, audio output, fullscreen, 960 × 720, 720 × 960 and 1360 × 600 checks passed. The browser reported no game or shader errors. The headless export still logs missing global uniforms from the dummy renderer, including the wind uniform. Check Safari on a physical iPad before drawing conclusions about tablet frame times.
