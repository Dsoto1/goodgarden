# Light in the valley

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game changes](https://github.com/Dsoto1/goodgarden/compare/144f6c5867b6f7f97671a477bb626e490f9d90cb...3ac271f221780ee15e1cc0698de1fca39d1d6a76) · [Measurements](#measurements)

**Before on the left, after on the right.** Open a pair for the full 1024 × 640 views side by side. These are Godot captures with the HUD hidden. The same garden, camera, time of day and graphics settings are used on both sides. Moving lights, animals and villagers can be a few steps apart.

### Cottage door

[![Cottage door, before at left and after at right](storybook-light/porch.jpg)](storybook-light/porch.jpg)

### The child’s garden

[![The child’s garden, before at left and after at right](storybook-light/garden.jpg)](storybook-light/garden.jpg)

### Village square

[![Village square, before at left and after at right](storybook-light/square.jpg)](storybook-light/square.jpg)

### Chapel

[![Chapel, before at left and after at right](storybook-light/chapel.jpg)](storybook-light/chapel.jpg)

### Farm Road

[![Farm Road, before at left and after at right](storybook-light/farm.jpg)](storybook-light/farm.jpg)

## From the kitchen to Christmas

### Inside the cottage

[![Inside the cottage, before at left and after at right](storybook-light/kitchen.jpg)](storybook-light/kitchen.jpg)

### Last sun on the garden

[![Last sun on the garden, before at left and after at right](storybook-light/golden.jpg)](storybook-light/golden.jpg)

### Lamplight in the square

[![Lamplight in the square, before at left and after at right](storybook-light/dusk.jpg)](storybook-light/dusk.jpg)

### Moonlight

[![Moonlight, before at left and after at right](storybook-light/night.jpg)](storybook-light/night.jpg)

### Christmas

[![Christmas, before at left and after at right](storybook-light/snow.jpg)](storybook-light/snow.jpg)

## When the tablet turns off shadow maps

These are both from the new build. On the left the child can see the planted beds and the path to the door. On the right the lighter lanes between stalls lead into the square. This check forced the second step of the adaptive budget on the same renderer, with the 3D scale at 63% and no real-time sun shadows.

[![Garden and square with the shadow map disabled](storybook-light/fallback.jpg)](storybook-light/fallback.jpg)

## Measurements

The ten views matched one for one in draw calls and primitive counts. No lights, textures, post-processing steps or geometry were added. The two busiest views remain the cottage door and the child's garden.

**The cost on an iPad is still unknown.** The first run recorded a higher median wall time across 90 samples per build, rising from 1,072.2 to 1,198.2 ms (+11.8%). Some scenes got quicker and others slower. The five main daytime scenes alone went from 856.7 to 1,042.2 ms. These are short software renders on a shared machine.

In a second run the two builds ran side by side, each with llvmpipe worker threads disabled. The median process time per frame moved from 3,460 to 3,435 ms. Summed across 90 frames, process time fell 3.3%. The garden and farm each used 7.9% more, and the square used 6.4% less. Processor time measures the work charged to each process. It is a separate experiment with a different thread count, so its absolute numbers cannot be compared to the wall times below. Check the garden and the farm first on a physical device.

[Second run data](storybook-light/process.json) · [Linux measurement script](storybook-light/cpu_study.py) · [Tablet walk](../TABLETS.md#playing-on-a-tablet)

The script takes an imported checkout and a fresh directory outside that checkout. It instruments a temporary copy of the scene and samples the Godot process’s user and system CPU ticks at draw boundaries. Both checkouts need the same study files. The original and candidate runs shared the machine with the local Godot test suite during this second experiment.

| View | Draw calls before → after | Primitives before → after | Median frame time before → after, ms |
|---|---:|---:|---:|
| Cottage door | 816 → 816 | 869,006 → 869,006 | 1,719.3 → 1,408.6 |
| The child’s garden | 793 → 793 | 839,199 → 839,199 | 856.7 → 932.9 |
| Village square | 476 → 476 | 716,844 → 716,844 | 1,325.8 → 1,603.8 |
| Chapel | 222 → 222 | 241,138 → 241,138 | 607.1 → 577.0 |
| Farm Road | 260 → 260 | 317,628 → 317,628 | 609.3 → 801.7 |
| Inside the cottage | 344 → 344 | 364,402 → 364,402 | 714.4 → 659.3 |
| Last sun on the garden | 787 → 787 | 802,533 → 802,533 | 1,009.6 → 1,177.5 |
| Lamplight in the square | 443 → 443 | 700,823 → 700,823 | 1,197.5 → 1,478.0 |
| Moonlight | 444 → 444 | 705,216 → 705,216 | 1,144.6 → 1,230.7 |
| Christmas | 531 → 531 | 793,599 → 793,599 | 1,507.3 → 1,405.4 |

[All samples and counts](storybook-light/measurements.json) · [Repeatable scene](../../tools/light_study.gd)

The left side uses the game code in `144f6c5` and the right side uses `3ac271f`. The baseline checkout includes the subsequent notes and the same capture tool. The tool is excluded from player builds. Both runs used Godot 4.3 Compatibility, Linux Mesa llvmpipe with three worker threads and an Xvfb display. Balanced renders the 3D scene at 85% of the viewport dimensions. The fixture opens day eight with eight mature crops and ends on winter day 110.

Each view settles with drawing paused, renders four warm-up frames and records one screenshot with Godot’s total draw calls and primitive count. The separate shadow counter returns zero on this renderer even when the sun casts shadows. It is kept in the raw file and excluded from the totals here. Nine wall-clock intervals between completed draws follow one more frame to leave out capture and PNG encoding. The fixed 30 Hz setting controls simulation time only. The software renderer runs much more slowly than a graphics chip. Timing includes game updates and host scheduling.

### Repeat the comparison

Copy the two `tools/light_study.*` files from this release into the baseline checkout too. Run each in turn from the corresponding imported project with its own empty user directory and a working OpenGL display.

```sh
dir="$(mktemp -d)"
XDG_DATA_HOME="$dir/data" XDG_CONFIG_HOME="$dir/config" LP_NUM_THREADS=3 \
  godot --path . --audio-driver Dummy --fixed-fps 30 --resolution 1024x640 \
  --rendering-driver opengl3 res://tools/light_study.tscn -- \
  --out="$dir" --samples=9 | tee "$dir/study.log"
```

For the two lower-detail pictures use a fresh directory and replace `--samples=9` with `--samples=0 --fallback`. Check the STUDY line for the active scale and sun shadow setting.

### What changed

* The sun keeps its original direction. An early trial cast a heavy roof shadow across the child at the farm entrance.
* Daylight warms the painted upper surfaces. Violet fill returns in the shade. Dusk mist picks up peach from the lanterns, and blue night light keeps the walk home visible.
* One soft shadow mesh already covers permanent footprints on the valley floor. A fixed inset leaves shade visible around wide buildings. A short dark center and a softer outer edge fit the existing geometry. The raised farm uses the common sun and sky lighting.
* Both shadow settings use the same shade color. The fallback still skips the shadow map. Brush marks use the existing pigment texture, and cheeks receive less of the passing cloud tint.

## Release checks

The [candidate](https://github.com/Dsoto1/goodgarden/actions/runs/53034858224) and [main build](https://github.com/Dsoto1/goodgarden/actions/runs/53036791834) both passed 10,581 Godot checks including the count guard. The clean local web export passed too. Content validation covered 226 activities, 253 days and 10 dialogues. The rehearsal sheet was baked again. The two new checks cover indirect light with the sun shadow map disabled and the single contact mesh.

The GitHub headless web export reports the same 42 missing-global shader diagnostics as the earlier build, plus null-mesh messages from the dummy renderer. Those logs are noisy even on success. The actual OpenGL Balanced and reduced-detail captures had no shader or script errors.
### Public playtest

[ToshiroPlay published the tested commit](https://github.com/Dsoto1/toshiroplay/actions/runs/53037398042) on 31 December 2026. The public pointer and iframe both identified `3ac271f221780ee15e1cc0698de1fca39d1d6a76`.

In a fresh Chromium profile on Linux, a new gardener entered the cottage. Closing the tab immediately when the first letter saved and reopening it preserved the chosen level, the read letter and one journal entry. Touch opened the backpack and scrapbook. The keyboard opened pause and the scrapbook, and the audio graph produced a signal. Fullscreen checks at 960 × 720, 720 × 960 and 1360 × 600 kept the page proportions. Portrait has a smaller reading area. The browser log showed no game or shader errors. These were simulated touch and viewport checks. Physical iPad Safari performance remains open.

![Morning in a fresh garden on ToshiroPlay with the normal controls visible](storybook-light/live-cottage.png)
