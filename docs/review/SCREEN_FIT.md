# The garden on different screens

[See the finished doorways and opening screen](#the-six-doorways-from-the-path) for the current views. The earlier studies and the initial camera work below show which problems remained on the way in.

## Menu artwork

The original paintings are 16:9. In the first picture the backpack was fitted to a 4:3 tablet by making it a third taller. Compare the round brass buttons, the kitten and the embroidered label. Now the page and its controls stay together, with strawberry endpapers in the extra space.

| Before on a tablet | After on a tablet |
| --- | --- |
| ![Tall backpack with an oval close button](screen-fit/apack.jpg) | ![Six pockets with a round close button](screen-fit/tabpack.jpg) |

| Opening and journal | Piano and letter |
| --- | --- |
| ![Saved garden with all five desktop choices and the bluebird](screen-fit/tabtitle.jpg) | ![Piano and sounds on a 4 by 3 tablet](screen-fit/tabpiano.jpg) |
| ![Journal on the tablet](screen-fit/tabjournal.jpg) | ![Letter on an ultrawide display](screen-fit/wideletter.jpg) |

[Portrait journal](screen-fit/talljournal.jpg). In portrait the title sits above the buttons. The book and backpack keep their full edges because a child needs the corners. Longer cards can use more of the desk by cropping decoration at the sides. Scenery behind the calendar can fill the screen in the same way. The extra decoration uses a single repeating 144-pixel tile. There is no new shader, 3D view or per-frame layout loop.

### Checks to repeat

- Resize the game with the book open. The corner buttons should stay on the painting. The loading screen tests now turn a live page from 4:3 through ultrawide, portrait and 16:9 and check the target position.
- With a test garden, open each of the six backpack pockets. Check the cover over a locked pocket, the top right close button and a tap on the outer binding. In Godot, simulated pointer presses on all six buttons, both close buttons and the margin passed at 1024×768, 1280×720, 1536×648 and 720×960.
- Check a saved garden, large text and Christmas Mode. Check the bottom row of the piano, a long letter, the calendar, the book shelf and the Parent Garden gate. The captures above are Godot renders on a virtual display. A physical tablet remains a separate check.
- After the performance merge, match the browser's initial download image and its flower to the in-game cover. The old browser page still sets width and height independently. The browser shell is reserved for the performance work.

## Six entrances

These are **review images**. The left column shows the return spot on main at `ee710e2`. The right column is a temporary camera study at the same spot in the same game. No world or camera changes ship with the menus. All six use the 4:3 shape. The camera study uses 26° pitch, 5.1 m distance and 1.18 m target height. The angles below are absolute yaw in degrees.

| Door and next step | Return view | Camera study |
| --- | --- | --- |
| **12 · Harvest Mill**. At 65° the child stands to the left of the door and the sacks stay visible. | ![Looking away at the fence](screen-fit/t12.jpg) | ![Mill entrance from the path](screen-fit/y12_30.jpg) |
| **13 · Red Barn**. At 30° we see a blank wall between the cart and the hay. Align the door art with the entry point before tuning the camera. | ![View through barn timbers](screen-fit/t13.jpg) | ![Red wall between cart and hay](screen-fit/y13_30.jpg) |
| **14 · Grain Store**. At −30° the ladder is readable. Give it a clear hatch or move the entrance to an actual door. | ![Child against the grass](screen-fit/t14.jpg) | ![Silo and ladder](screen-fit/y14_-30.jpg) |
| **23 · Sailors’ Inn**. At 90° the stairs lead to the door. Check the dark stripes visible on the steps. | ![Looking past the inn](screen-fit/t23.jpg) | ![Inn porch from the front](screen-fit/y23_0.jpg) |
| **27 · Map Maker’s**. At 30° the intended steps are distinct from the inn next door. | ![Edge of the steps](screen-fit/t27.jpg) | ![Both separate sets of steps](screen-fit/y27_30.jpg) |
| **39 · East Tower**. At 30° the camera clears the neighbouring roof, but the tiny entrance reads like a post box. Add a full-height arch at the base. | ![Tower entrance above the child's head](screen-fit/t39.jpg) | ![Tower wall with the small marker](screen-fit/y39_30.jpg) |

Try a local framing near the threshold before moving any building. Check the approach as well as the return tap, in both motion settings. Avoid swinging the view behind the child mid-walk. Verify the tap using the actual drawn door after the owner merges the walking changes.

## Placement and light

These are placement studies using main's models at the proposed coordinates, based on the handoff at `477e24f`. The performance branch itself was not run. The new animal cut-outs, interaction choices, navigation and batching still need an integrated check.

- The [feed tub](screen-fit/looktub2.jpg) clears the ladder and the [roof job](screen-fit/lookroof.jpg) leaves the coop visible. The [farm sign](screen-fit/lookfarmfront.jpg) has room in front of the fence. The barn roof fills much of the left side on approach. Check the nearer edge of the cart when the final cut-out is present.
- The [tree](screen-fit/looktree.jpg) leaves a gap between the pigs and the piano. The [sack](screen-fit/lookmill.jpg) reads separately from the mill wheel. Verify that the interaction glow lands on the sack with the new picking code.
- Keep the smaller reflection. With the same camera and no game-time steps between captures, the largest absolute channel changes from 256 to 32 pixels with incremental updates were 2/255 by day, 1/255 at dusk and 1/255 in rain. These 800×600 comparisons used the compatibility renderer. Measure frame times separately on the target device.

## Answers from the walking and loading branch (2026-12-23)

This was built on `claude/play-performance` with `main` up to `4eedd6c` in it, and is on `main` since 2026-12-23. All numbers are simulated.

### The download page

Done. `html/shell.html` crops the picture, fills the margins with the strawberry endpapers and places the flower by the same rules as `PaintingFit`. At nine screen shapes the picture lies within half a pixel of the cover in the game. The page carries its own copy of `endpaper.svg`, because it shows before the game is there. **After changing that file, put the new one into the page too**; a test in `tests/loading_screen.gd` fails while the two differ.

### The six entrances

Done, without moving a building.

![Six doors as a child comes out of them now](screen-fit/doors_now.jpg)

| Door | Now |
| --- | --- |
| 12 Harvest Mill, 23 Sailors’ Inn, 27 Map Maker’s, 39 East Tower | A child who comes out is seen from a side with room: 105°, −30°, −30° and 30°, 20° down and 6.5 m away. The mill's spot is 0.45 m closer to its door, so that the light lies on the door. |
| 13 Red Barn, 14 Grain Store | The way in is on the side that the farm's own view shows. The barn is entered through its wide painted door. The silo is turned round, and its ladder is the way in. One farm tree moved 1.5 m, clear of the barn door. |

Three of the angles differ from the study. The place's own view stays as it is for everyone who walks through, and none of the four starts more than 75° away from it. From the study's angles the view would have to turn by up to 180° once the child walks on. Now it comes round between 2 and 8 metres from the step, by at most 59° a second. With Less motion it is one cut, half way.

- **The way in.** The view does not turn for a door. All 191 taps on these doors from 2 to 8 metres away led in, in both motion settings, and the view never turned. It still comes close behind the child on the last two or three metres at 12, 23, 27 and 39. A framing that begins on the way in would turn the view for everyone who only passes, so there is none. The inn's door can be seen from close by only: from none of 17 places 5 or 8 metres away.
- **The tap back.** What is drawn answers at all six: both wings of the barn door, the silo and its ladder, the steps and door at the mill, the inn and the Map Maker’s, and the tower's sign.
- **When you move one of these doors,** change `Visits.HOMES`, look at `Visits.VIEWS` and run `tests/door_views.gd`. It checks the room for the camera, that the door is in the picture, and that a tap on it opens it.

Two faults came up on the way, both older than this work. They are fixed:

- Coming out of any room, the view stood nearly 2 km away for three frames, then flew to the door for about a second and spun by up to 280°. It is right from the first frame now (`World.settle`, `CameraRig.arrive`).
- A finger or arrow key held on the way into the farm or to the coast led out again, over and over, because the view turns there: 3.8 m in five seconds, with seven turns. A push keeps its way now until it points somewhere else (`Player._pushed`): 16.8 m, no turns.

### The dark stripes on the inn's steps

They don't show here, in the same view and size, on `7cb7f3e` or on this branch, with high or low scenery (Mesa 25.2.8, llvmpipe). A guess, not a finding: each of those top faces takes its colour from a single point of the texture, and a software renderer may filter that badly. To check it, change `filter_linear_mipmap_anisotropic` to `filter_linear_mipmap` for `albedo_texture` in `shaders/storybook_common.gdshaderinc` for one picture on your side. If the stripes go, it is the renderer. A real tablet decides.

### Props and light

![The mill's sack, the farm sign, the coop and the tree in the combined game](screen-fit/props_now.jpg)

- The light and the picture lie on the sack. The sack and the mill's door each answer their own taps.
- The egg over the farm sign is clear of the cart's wheel. The barn roof does fill nearly half of the picture on the way there; that is left as it is.
- The feed tub is clear of the ladder, and the hen sign beside the ladder is the only one.
- The tree leaves the pigs and the piano free.
- One more thing moved: the crate for the coop's roof stood where the hens walk, and a small finger (one that lands about 2.5% of the screen's height off) found it 55% of the time. It is left of the nest box now, at (−11.5, 8.8), and is found 93% of the time.
- 159 of the 165 job spots were measured on their own day; the other six open later in theirs. After that move, each is found by at least 87% of such taps, nearly all by more than 90%.
- The smaller reflection stays.

### Art notes from the initial merge

Items 1–3 are addressed in the [doorway update](#the-six-doorways-from-the-path). Item 4 is separate.

1. The silo has no hatch. A small door at the foot of the ladder would make the way in plain. The ladder faces −z now, and the way in is at (20, −20.9) in the farm's own numbers.
2. The East Tower's full-height arch, as you wrote. The sign is all that marks it.
3. If the mill were turned until its sails and door face the farm's own view (180°), it would need no view of its own.
4. On 16:9 and wider screens the Parent Garden's contents reach the very edge of the painted paper: "Week 2" on the left, the tabs and the More and Up arrows on the right. It is the same on `main`.


## The six doorways from the path

Start at the farm lane, then visit the coast and the east wall in Bellhaven. On the coast, the blue-green door under the barrel leads to the inn. Look farther down the lane for the red door of the Map Maker’s. Both doors have their own wooden steps. You can see which building you chose before you have to walk up to it.

These are 960 × 720 gameplay captures with the HUD visible. The left picture shows the approach before the first tap. The right shows the view on returning outdoors. Select a picture to enlarge it.

| Place | From the path | Back outside |
| --- | --- | --- |
| **12 · Harvest Mill** | ![Harvest Mill from the path](screen-fit/entrances/12-path.jpg) | ![Back outside Harvest Mill](screen-fit/entrances/12-return.jpg) |
| **13 · Red Barn** | ![Red Barn from the path](screen-fit/entrances/13-path.jpg) | ![Back outside Red Barn](screen-fit/entrances/13-return.jpg) |
| **14 · Grain Store** | ![Grain Store from the path](screen-fit/entrances/14-path.jpg) | ![Back outside Grain Store](screen-fit/entrances/14-return.jpg) |
| **23 · Sailors’ Inn** | ![Sailors’ Inn from the path](screen-fit/entrances/23-path.jpg) | ![Back outside Sailors’ Inn](screen-fit/entrances/23-return.jpg) |
| **27 · Map Maker’s** | ![Map Maker’s from the path](screen-fit/entrances/27-path.jpg) | ![Back outside Map Maker’s](screen-fit/entrances/27-return.jpg) |
| **39 · East Tower** | ![East Tower from the path](screen-fit/entrances/39-path.jpg) | ![Back outside East Tower](screen-fit/entrances/39-return.jpg) |

- The mill faces the farm lane at 150°. The barn has a low split gate between the sliding doors. A green hatch with a golden ear of wheat sits below the ladder at the grain store.
- The inn and map shop now face the walkable side of the quay. The tops of the steps use solid wooden treads. Touch the panel above the steps or the stairs below. The landing is still on level ground.
- The east tower stands behind its new blue arch. The small sign is gone. Follow the paving back along the wall. The neighbouring Golden Inn is 20% smaller with its front step held in place so the roof and barrels leave the passage clear.
- The camera stays in the region’s normal view on the way in. On return, 12, 23, 27 and 39 start at 162°, −68°, −74° and 15°. The largest difference from the normal view is 22°. The existing gradual return and single cut for Less motion remain in place.
- The model, upright tap area and ground landing use the same local measurements in `scripts/world/doorfronts.gd`. The framing is static on approach. The new trim, paving and lamps join the existing scenery batches. There are no additional real-time lights or per-frame checks.

### What was checked

Two walks with low scenery, ordinary motion and Less motion. In each, six pairs of press and release events landed on the painted panels from the path. After leaving each room, the panel was tapped a second time. The exit and a tap on open ground led back toward the path. All 24 entries and exits and 12 walks away worked. The shortest camera-to-child distance sampled during the approaches was 7.34 m. The regional heading did not turn. This covers the pictured routes on a simulated tablet. A physical iPad and approaches from other directions remain useful checks.

The regression in `tests/door_views.gd` runs during the tablet visits with the roads open. It projects each panel, checks what receives the tap, follows the walk into the right room, checks the panel on return and taps the ground to leave. The original checks of the 52 doorways, room navigation and held direction are still in place.

### From the last flower to the title

The browser already contained the proportional cover from `919da04`. These Chromium captures use the published build `9bc13c3` with that same shell. A test-only copy of the final loading frame was held on screen to measure it at four sizes. The game underneath drew the title. The picture stays at 16:9, the full lettering and kitten remain visible, and the flower fits in the viewport. In portrait the flower and buttons use the space below the picture.

| Browser viewport | Last loading frame | Game title |
| --- | --- | --- |
| 960 × 720 | ![Flower at 960 by 720](screen-fit/entrances/bloom960.jpg) | ![Title at 960 by 720](screen-fit/entrances/title960.jpg) |
| 720 × 960 | ![Flower at 720 by 960](screen-fit/entrances/bloom720.jpg) | ![Title at 720 by 960](screen-fit/entrances/title720.jpg) |
| 1360 × 600 | ![Flower at 1360 by 600](screen-fit/entrances/bloom1360.jpg) | ![Title at 1360 by 600](screen-fit/entrances/title1360.jpg) |
| 1024 × 576 | ![Flower at 1024 by 576](screen-fit/entrances/bloom1024.jpg) | ![Title at 1024 by 576](screen-fit/entrances/title1024.jpg) |
