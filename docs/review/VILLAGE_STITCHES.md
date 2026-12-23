# Window gardens and market cloth

Look for the heart on the bakery, the star above the bread stall and the leaf over the fruit. A child can follow a picture before they can read a sign. Each window box mixes cream flowers with its house colour. Folded leaves trail over the corners.

| Before, on `4eedd6c` | Now |
| --- | --- |
| ![Round buds in the window box](village-stitches/presill.jpg) | ![Yellow and cream daisies with raised centres and folded leaves](village-stitches/finalsill.jpg) |
| ![Flat blue stripes at the bread stall](village-stitches/precloth.jpg) | ![Folded cloth trimmed with gold stars](village-stitches/finalcloth.jpg) |
| ![Red and white stripes at the bakery](village-stitches/preshop.jpg) | ![Hearts along the edge of the bakery awning](village-stitches/finalshop.jpg) |

| Fruit stall | Vegetable stall |
| --- | --- |
| ![Leaves along the edge of the fruit stall](village-stitches/finalgreen.jpg) | ![Hearts above the vegetables](village-stitches/finalheart.jpg) |

## From the path

![The square from the normal follow camera on a 4 by 3 screen](village-stitches/finallane.jpg)

| Last light | Christmas |
| --- | --- |
| ![Hearts against the evening window light](village-stitches/finalwarm.jpg) | ![The bakery trimmed for Christmas](village-stitches/snowshop.jpg) |

These are game captures with the HUD hidden. The close views use the focus camera. To check in play, approach the fountain, circle the blue stall to see both sides of the cloth, then walk up to the bakery. Watch for stray support beams above the roof, flicker along the trim and flowers obscuring the windows. The walkway, collision shapes and tap targets are unchanged.

## Rendering checks

Godot 4.3, low and high scenery. Counts include the planter boards or the awning rail. Each plant spray and each piece of cloth is a single static mesh using the same vertex colour material as the climbing vines. The colours and folds are set when the village is built. No extra textures, lights, particles or frame callbacks.

| Piece | Vertices before → after | Triangles before → after | Mesh surfaces before batching |
| --- | ---: | ---: | ---: |
| Window box | 373 → 351 | 464 → 180 | 12 → 3 |
| Red awning | 942 → 816 | 660 → 602 | 28 → 2 |
| Blue awning | 942 → 796 | 660 → 592 | 28 → 2 |
| Green awning | 942 → 786 | 660 → 582 | 28 → 2 |

The following are viewport counters for the visible pass at 960 × 720 on low scenery, day six, daylight, reduced motion, no HUD. Positions are X and Z offsets from the market origin with the follow camera snapped to the player. These comparisons measure drawing work. Frame rate and heat still need a real tablet.

| Position | Draw calls before → after | Visible primitives before → after |
| --- | ---: | ---: |
| 0, 4 | 319 → 314 | 393,749 → 391,929 |
| −5, 6 | 326 → 324 | 384,230 → 383,258 |
| 4, 3.5 | 306 → 301 | 354,991 → 353,201 |
| −8, −5.6 | 199 → 197 | 227,976 → 225,998 |
| −5, −6.6 | 178 → 175 | 219,952 → 218,608 |
| 1, 8 | 358 → 354 | 433,301 → 431,561 |
| −5, −1 | 259 → 257 | 307,356 → 305,906 |
| 8, 4 | 290 → 288 | 309,207 → 308,125 |
