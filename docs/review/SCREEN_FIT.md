# The garden on different screens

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
