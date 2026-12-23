# Kindness blossoms

Give Miss Miriam a bouquet, sleep at home, then follow the flowers. The ones you picked are growing in her planter by the garden gate. In the square, look for the same colours in the Honey House window with the blue shutters.

| Before the gift | The next morning |
| --- | --- |
| ![Cream and yellow flowers in the Honey House window](kindness-blossoms/donebefore.jpg) | ![The child’s three roses and two sunflowers in the same window](kindness-blossoms/doneafter.jpg) |

| By Miriam’s gate | After watering |
| --- | --- |
| ![The original roses and sunflowers planted together](kindness-blossoms/donegate.jpg) | ![A blue flower and a white flower open at the sides](kindness-blossoms/donewatered.jpg) |

The pictures above come from one garden. The child picked three roses, filled the last two places with sunflowers, saved, went back to the title and continued. The lavender stayed in its bed while the child's hands were full. After Miriam received her flowers, the child picked the lavender for Tobias.

## Look around the square

| Tobias's bakery | Amos's workshop |
| --- | --- |
| ![Lavender above the bakery and a trio of little pennants](kindness-blossoms/finalside.jpg) | ![Sunflowers above the workshop, clear of the lumber](kindness-blossoms/finalwork.jpg) |
| ![Wheat and a heart in the evening light](kindness-blossoms/finalwarm.jpg) | ![A toy sailboat under three stars at dusk](kindness-blossoms/finaltool.jpg) |

| Honey House | Wool Cottage |
| --- | --- |
| ![Five kinds of flowers under painted leaves](kindness-blossoms/finalsill.jpg) | ![Heart shutters and a little pennant by Ruth’s door](kindness-blossoms/finalwool.jpg) |

These close views use a test garden with past gifts and completed work. Up to three different kinds of work for a friend add gold-edged pennants below their sill. Helping again with the same job keeps its pennant. These are quiet decorations. There is no new prompt, checklist or tap target. The child's own Harvest Home bunting still hangs across the street.

| Friend | Where to look |
| --- | --- |
| Miss Miriam | Planter by her gate and the Honey House |
| Mr. Tobias | Upper left bakery window |
| Mr. Amos | Upper right workshop window |
| Mrs. Ruth | Wool Cottage |
| Pip, Rosie and Tom | Blue Music Room, Quilt Maker's and Clockmaker's windows respectively |
| Other friends and travellers | Shared window at the River Cottage |

The windows display gifts from the previous mornings. The latest five stems fit, with the central spot filled first. Each day’s last bouquet stays on the recipient’s clothes for that day. The names of homegrown flowers appear in the journal when the bouquet is all one variety. A second gift on the same day updates the one entry for that friend.

| Winter visit | The everyday view |
| --- | --- |
| ![Christmas greenery framing the same five gifted flowers](kindness-blossoms/donesnow.jpg) | ![Village square from the follow camera](kindness-blossoms/finallane.jpg) |

## Save and performance checks

- The current bunch travels in the existing world save. The gift uses optional `details.blooms` alongside `details.flowers` in the journal. Older saves retain counts and the original colour order. Unrecognised stems fall back individually. The save format version is unchanged.
- Continue on the gift day to check the pin and unchanged windows. Return the next day to check the individual sills. Water Miriam's flowers, save, continue and try another gift. Check that the grown planter stays grown. The game tests exercise this in `tests/friendship_review.gd`.
- Changing Christmas mode repaints the seasonal flowers and keeps gifted stems. Ordinary seasonal colours fill the remaining spaces. The eight displays share one mesh, rebuilt only when their flowers, pennants or season change. Shutter and window artwork joins the existing static batches. No extra lights, textures, animations or per-frame callbacks.
- Eight matching 960 × 720 low-scenery views, using the [same route and counters](VILLAGE_STITCHES.md) as build `915f4fc`, each added one visible draw call. With all eight sills full and pennants on four houses the visible primitive count rose by 0.35–0.73%. In the fountain view the change was 314 to 315 draws and 391,929 to 393,376 visible primitives. These are desktop Godot 4.3 measurements. Check frame pacing and heat on a physical tablet.
