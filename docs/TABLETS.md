# Playing on a tablet

Three ways to get The Good Garden onto a tablet for playtesting. All of them
play the same game as the desktop builds; touch works everywhere (tap to walk
and use, drag pieces, hold a button to hear it).

## Android tablet (or Amazon Fire)

`GoodGarden.apk` installs directly. It needs Android 5.0 or newer and asks
for no permissions.

1. Copy `GoodGarden.apk` to the tablet (email it to yourself, or use a USB
   cable or cloud drive) and tap it.
2. Android asks whether to allow installing apps from that source (Files,
   Chrome, Gmail…). Allow it for this one install. On a Fire tablet:
   **Settings → Security & Privacy → Apps from Unknown Sources**.
3. Tap **Install**, then **Open**. The Good Garden appears on the home
   screen with its sprout icon.

Playtest builds are signed with a playtest key. A newer build signed with the
same key installs over the old one and keeps the child's garden; if Android
refuses to update, uninstall the old one first (this clears the save).

## iPad, in Safari (no Mac needed)

`GoodGarden-Web.zip` is the web version. It needs to be put on a website once;
then the iPad opens a link.

The easiest free host is **itch.io**:

1. Make a free account at itch.io, then **Upload new project**.
2. Kind of project: **HTML**. Upload `GoodGarden-Web.zip` and tick **This file
   will be played in the browser**.
3. Under *Embed options* choose **Click to launch in fullscreen**, and under
   *Visibility* choose **Restricted** with a password, so only your
   playtesters can open it.
4. Save, then open the page's link in Safari on the iPad. Tap **Share → Add to
   Home Screen** for an app-like icon.

The first load downloads about 40 MB (the game files are 67 MB before the
host compresses them), so use Wi-Fi the first time; after that it loads from
the browser's cache. The game saves in Safari's storage for
that site; clearing Safari's website data clears the garden.

## iPad, as a real app (needs a Mac)

`GoodGarden-iPad-Xcode.zip` is a ready Xcode project. Apple only allows
iPad apps to be built on a Mac with Xcode.

1. On a Mac, install **Xcode** from the App Store, and unzip the project.
2. Open `GoodGarden.xcodeproj`. Select the **GoodGarden** target, then
   **Signing & Capabilities**: tick *Automatically manage signing* and choose
   your **Team** (sign in with your Apple ID; the project's placeholder team
   is replaced).
3. Connect the iPad with a cable, choose it as the run destination at the
   top, and press **Run** (▶). The first time, the iPad asks you to trust the
   developer: **Settings → General → VPN & Device Management**.

With a free Apple ID the app runs for 7 days before it must be installed
again from Xcode. A paid Apple Developer account ($99 a year) removes that
limit and allows TestFlight, which sends the app to other families' iPads
without a cable.

## Performance check (December 2026)

`tools/perf_probe.tscn` on the tablet ("low") tier, compared with the build
before the play features (fishing onward), with the same imported assets:

| View | Draw calls before | Now | Triangles before | Now |
| --- | --- | --- | --- | --- |
| Home | 254 | 259 | 307k | 309k |
| Garden | 938 | 913 | 740k | 741k |
| Village | 546 | 517 | 652k | 662k |
| River | 775 | 752 | 549k | 550k |
| Overlook | 275 | 272 | 441k | 454k |

The new things at home and in the village hide until needed and add
nothing measurable. The one real risk was sound: music notes are made in
GDScript (about 50,000 samples each), which could stall a slow tablet for a
moment the first time a tune played. They are now made a little each frame
from startup. When measuring an older commit in a git worktree, copy the
`*.import` files across (they are git-ignored), or models fail to load and
the numbers come out too low.

## Performance pass (December 2026)

Draw calls from `tools/perf_probe.tscn`, before and after the pass. "Medium"
is what tablets, phones and the web choose by themselves ("auto"):

| View | Low before | Low now | Medium before | Medium now |
| --- | --- | --- | --- | --- |
| Home | 270 | 258 | 292 | 272 |
| Garden | 961 | 789 | 1117 | 912 |
| Village | 546 | 482 | 761 | 611 |
| River | 791 | 706 | 862 | 735 |
| Overlook | 271 | 224 | 309 | 258 |

What changed:

- **People far off** are no longer drawn on the low and medium tiers
  (`Quality` "character_range": 45 m and 70 m); they are a few pixels there.
- **The see-through walls and roofs** of the cottage and the chapel (the
  "cutaway", which hides and shows as one) are merged into a few meshes,
  and so is the grove's leaf pile.
- **Faces don't cast shadows** (eyes, brows and mouths are lost inside the
  head's shadow anyway).
- **Signs and name boards** stop drawing beyond 30 m (`World.LABEL_RANGE`).
- **Choosing what is in reach** (`Interaction.update_focus`) checks
  distance before anything else: 0.44 ms a frame down to 0.05 ms. It was
  most of the game's steady CPU work.

The game's own CPU work is small: under 1 ms a frame on this machine
(headless Godot sleeps about 6.9 ms a frame by itself, so subtract that when
timing frames). The GPU is the budget that matters on a tablet.

## Route timing at dusk (December 2026)

`tools/route_probe.tscn` walks the same route every time and times every
frame: from the cottage door, through the busy village square, to the
chapel door and the garden gate, at dusk (`set_evening(1.0)`), on the
Balanced (medium) tier with the adaptive budget off. It uses a throwaway
save under `user://route_probe/`, never a player's save. It prints
"ROUTE" lines: per stretch, the mean, middle (p50), p95, p99 and worst
frame, script and physics time, render submission time and draw calls, then
the 12 longest frames with where they happened.

    xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1024x768 \
      res://tools/route_probe.tscn -- --tier=medium

Options: `--ablate=shadows,sky,...` switches a cost off for the whole walk;
`--spot=x,z` stops there and times each `--kinds=` item switched off one at
a time (15 frames each) and then put back; `--shots=dir` saves a picture per
kind; `--still` sets reduced motion for picture comparisons; `--laps=2`
walks it twice. On the web, export with `tools/*` left in and pass the same
arguments through `GODOT_CONFIG.args` in the exported `index.html`.

**Where it was measured (and the limits).** Tested at commit 1bc4fc8. A
Linux container with 4 CPU cores and **no GPU**: the web build ran in
headless Chromium (Playwright) on SwiftShader, which is software WebGL 2, at
1024×768 and device pixel ratio 1. The native build ran on llvmpipe, which
is also software. Every frame is far slower than a real tablet, so frame
counts over 33 ms say nothing. Only the relative changes, and where the
time goes, carry over. Separate web runs differ by about 15%, so the
before and after runs were alternated. Nothing was measured on a real iPad
or Android tablet, and in Safari not at all.

**Where the time goes.** On the web, scripts take about 3 ms a frame,
physics about 8 ms and render submission about 6 ms. The rest is the
emulated GPU. Draw calls average about 540 (up to about 765). The garden
is the slowest stretch. Switched off one at a time near the garden
(3, −6): half resolution saves about 25%, sun shadows about 17–28% (draws
621 → 451), the sky about 15%, the sky's reflection about 14%, the people
about 13%. Ground cover, the forest, glow and colour adjustment made no
measurable difference.

**The cheapest win: the sky reflection.** The sky shader animates its clouds
with `TIME`, so Godot rebuilds the sky's reflection map every frame. The
storybook materials hardly use it. Turning it off
(`environment.reflected_light_source = REFLECTION_SOURCE_DISABLED` in
`World._build_environment()`, `docs/patches/sky-reflections-off.patch`)
gave this on the web route (ms per frame, two runs each, alternated):

| Run | Mean | p50 | p95 | p99 | Worst |
| --- | --- | --- | --- | --- | --- |
| Before, run 1 | 653.0 | 615.6 | 841.8 | 1225.0 | 3658.5 |
| After, run 1 | 571.6 | 540.3 | 765.1 | 1089.7 | 2803.0 |
| Before, run 2 | 611.2 | 575.1 | 780.8 | 1206.8 | 3070.9 |
| After, run 2 | 537.4 | 504.1 | 716.3 | 993.7 | 2747.2 |

Each stretch, mean before → after (runs 1 / 2): garden 741 / 683 → 642 /
602, square 653 / 578 → 543 / 513, chapel 566 / 577 → 526 / 507, cottage
512 / 476 → 481 / 389. That is about 12% off the mean and middle frame
and about 9% off p95. Draw calls stay the same. In still pictures the
world comes out about 3 levels in 255 darker (about 2%), evenly across
it, and the UI is untouched. Side by side the two look the same. Two
pictures taken without the change differ by under 0.5 levels.
`world.gd` was being changed by another session, so this is left as a
patch, not applied.

**The long garden frame was the camera jumping into a tree.** Near
(−5, −10) the path passes about a metre from a tree in the valley. Its
trunk collider is a box 0.29 m × 3.27 m × 0.31 m. For one frame the trunk
crosses the line from the child to the camera. The spring arm
(`CameraRig._clearance`), meant for walls, then pulls the camera in to its
25% minimum: 6 m forward and 2 m down, into the canopy, and back the next
frame. `--trace=-5,-10,4` shows it. On both laps, the frame before the
slow one has the camera at (−4.8, 2.4, −7.2) instead of about
(−5.2, 4.2, −1.4), and the ray hits the trunk 0.9 m behind the child,
0.27 m above the point the camera looks at. That view is mostly leaves, so
it draws fewer objects (487 against about 590) but costs far more to fill.
On a real tablet at 30–60 frames a second, the same trunk would block the
view for several frames: a visible jolt into the leaves and back.

`docs/patches/camera-thin-obstacles.patch` (for whoever owns
`camera_rig.gd`; it applies to origin/main 2d0c4e3) lets the spring arm look
past box colliders no wider than 0.8 m across the ground (trunks and posts)
and still pull in for walls. Same route, alternated runs (ms per frame):

| Run | Mean | p95 | p99 | Worst | Worst near (−5, −10) | Camera jumps |
| --- | --- | --- | --- | --- | --- | --- |
| Native llvmpipe, before | 271.7 | 313.5 | 331.1 | 397.9 | 397.9 | 9 |
| Native llvmpipe, after | 267.5 | 301.1 | 325.9 | 345.7 | under 304 (not among the 12 longest) | 7 |
| Web SwiftShader, before | 810.3 | 991.2 | 1498.4 | 4228.7 | 4228.7 | 6 |
| Web SwiftShader, after | 763.5 | 924.8 | 1417.4 | 1532.6 | 977.7 | 4 |

(The web runs on this day were slower across the board than the morning's
sky-reflection runs. Compare within this table only.) The worst web frame
drops from 4.2 s to 1.5 s. The jump pair at (1, −7) and (4, −6) remains:
there the ray meets the cottage's back wall (8.2 m wide) for about six
frames, which is the spring arm doing its job. It is now the slowest moment
of the walk (1.2–1.5 s on the web). Easing the pull-in over a few frames,
instead of snapping, would soften it. That changes how the camera feels, so
it is left for the camera's owner. The other jumps (1.9–2.5 m) come from
framing zones at doorways.

**Still open.**

- **Sun shadows** remain the largest single cost after screen size.
  Changing them changes the art, so they were left alone.
- **Fill rate.** Rendering at a lower resolution helped most of all, so
  the screen size matters. On tablets, check `render_scale` under the
  adaptive budget on real hardware first.

## Layout pass (December 2026)

Every screen was checked at three shapes: an iPad (1024×768), an iPad with
the largest text (1.6), and a phone on its side (1560×720). Fixed:

- **Cards that scroll** (`ModalPanel` with large text) measure after one
  frame, once wrapped words know their width, and the scrolling part is only
  as tall as what it holds. Before, the journal showed a short page over a
  stretch of empty paper. Scrolling text keeps a gutter so words never run
  under the scroll bar.
- **The journal page** uses the screen's height (320 to 560).
- **Speech bubbles** move off the jobs card, the place name and the buttons
  (`SpeechBubbles.avoid`), and hide while a menu or card is open.
- **The bedtime prayer** is wider on wide screens and its lines scroll on a
  short one, so "Amen" stays in view on a phone.
- **The "Done!" banner** has bigger words, sized with the text setting.
- **The corner buttons** (Journal, Map, Music, Pause) are a little bigger,
  with bigger captions.

## Rebuilding

Presets for all of these live in `export_presets.cfg` (see the README). The
Android release build reads its signing key from the
`GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD` environment
variables; the key itself is never committed.

The web build turns off Godot's threaded culling
(`threaded_cull_minimum_instances.web` in `project.godot`): the web build has
no worker threads, and in Godot 4.3 a scene with more than 1,000 objects
otherwise draws nothing but the sky.
