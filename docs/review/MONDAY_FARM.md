# The first trip up Farm Road

**Updated in [Follow the wagon tracks](FARM_ROAD.md).** The screenshots below show the earlier release. In the current letter choose **Walk there** to follow the lane, or **Go by map** for the original quick trip. The Farm and Home signs work by touch.

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [Game revision `adfa776`](https://github.com/Dsoto1/goodgarden/commit/adfa77664f3e91470fe927b189c2b59e8f371d1b) · [Previous farm layout](RIVER_FARM.md)

**Try it today.** In Parent Academy choose **Try a day → Creation & Home → Mon 8 → Morning → Open day 8**. Open the letter by the door. This uses the sample garden and leaves the child’s own days alone. Starting a new sample replaces the previous sample.

## Start close to home

| A green door by the garden | Inside Miriam’s cottage |
| --- | --- |
| ![Miriam outside the cottage, with her three planting beds on the right](monday-farm/cottage.jpg) | ![The table, bee rug, books, herbs and flowers inside the cottage](monday-farm/inside.jpg) |

Miriam lives beside the garden gate. Enter the door under the sunflower and try matching the flowers. Look at the doorway on the way out. Her bluebird story now leads here. The boat game remains at River Cottage.

![Matching flower pairs frame the green front door](monday-farm/porch.jpg)

- **Tuesday** — Make the animal signs at the bench by the child’s door. Miriam promises to send the pig sign ahead.
- **Friday** — Shop for supper at the square, feed the hens and set the table. Ruth brings news of Monday’s opening.
- **Saturday and Sunday** — The first picture planner offers nearby ideas. The child can still explore freely. Sunday’s letter mentions the sound of hooves.

## The second Monday

| A choice in the letter | Looking down the lane |
| --- | --- |
| ![Hannah invites Anna to the farm with Later and Visit the farm buttons](monday-farm/letter.jpg) | ![Arriving between the barn and the farmhouse with a bluebird to follow](monday-farm/arrival.jpg) |

**Visit the farm** takes the child to the lane between the farmhouse and the barn. **Later** leaves the child where they are. The path is open either way. Walk south from the valley, following Farm Road as it bends west. The Wilderness has its own road. Walking keeps the same outdoor world and camera. The shortcut uses the existing travel transition.

Use **Backpack → Map → Farm** when in the valley, or **Home** on the map out at the farm. The calendar opens the road after seven garden days even if the child missed invitations or the parade. A family past day 8 can use the map straight away.

| Look for a hay basket | Find the carrot | Offer an apple |
| --- | --- | --- |
| ![Cow gate beside the haystack](monday-farm/cows.jpg) | ![Horse paddock and its shelter](monday-farm/horse.jpg) | ![Pig gate by the pumpkins](monday-farm/pigs.jpg) |

Hannah’s first invitation asks the child to share hay, pet the horse and help grind wheat at the river mill on the way home. Tuesday’s letter carries the flour into the bakery. On day 18, Miriam’s pattern of flowers leads to grouping wheat and visiting the pigs.

Ruth’s lambs keep their sheepfold, the child’s hens stay by the cottage and adopted companions keep their home pen. The three other pastures and their baskets have moved. A sign made before the move still counts.

| Hay in the manger after sharing | Bundles standing by the grain field |
| --- | --- |
| ![The full manger beside the cows](monday-farm/manger.jpg) | ![The sheaves are standing together beside the field](monday-farm/gold.jpg) |

## Something to find at the hen house

| Look for an egg | Put the hen’s pictures in order | Come back to the nest |
| --- | --- | --- |
| ![Eggs waiting by the hen house](monday-farm/before.jpg) | ![Egg, hen and chick picture cards ready to be sorted](monday-farm/lesson.jpg) | ![Chick in the nest near the coop](monday-farm/bird.jpg) |

**From Egg to Hen** is optional from day 8. Tap the nest, put the egg, chick and hen in order, then look for the chick in the straw. It stays until the next morning. In Parent Academy this is a nature encounter under Farm animals. The wheat activity opens on day 9.

For later visits, try **day 85** for packing apples and **day 184** for pouring milk. The original winter and market lessons still run on their own mornings. Later trips include weighing sugar, boxing eggs and labelling jars.

## Checks for the next visit

- Can a child find the flower game, then point to what changed outside?
- After choosing Later, can a child recognise the cow on the map and get home again without help?
- Try a small tablet with large text, reduced motion and the autumn parade. Check frame pacing as the road appears and when walking in and out of the paddocks.


## What was tested

Godot 4.3 ran **10,569 checks including the count guard, 0 failures**. The content check covered 226 activities, 253 days and 10 dialogues. [Branch run](https://github.com/Dsoto1/goodgarden/actions/runs/53017433205) · [Main build](https://github.com/Dsoto1/goodgarden/actions/runs/53018003307)

- A quiet week, the day 8 route from home, letter choice, navigation to the three baskets and six animals, the projected nest target, completing the picture sequence, waking up the next morning and going home from the map.
- Miriam’s door and shed targets, the flower game, the garden walk and the first week through the farm and bakery. The later return visits the wheat and pigs.
- The new work props use one batched surface per station and update on changes to their facts, day or visibility. The doorway flowers are batched too. The graphics rehearsal was rebuilt.
- The gallery above uses the Linux desktop build at 1024 × 640. The capture script positions the player for each view and sets completed states for the close views of the porch, nest, manger and sheaves. The play checks run separately.

## The trip on a small screen

The local web export ran in Linux Chromium with an 800 × 450 viewport, touch emulation and a disposable day 8 save. I used the keyboard to open the letter and the first map, and touch for **Visit the farm**, **Home**, **Backpack**, **Map** and **Farm**. The return trip reached the same lane. The invitation to feed the cows was still there after travelling home.

| Leave by letter | Arrive at the lane |
| --- | --- |
| ![The illustrated letter with Visit the farm](monday-farm/letter-web.jpg) | ![The browser arrival at the farm](monday-farm/visit.jpg) |
| **Home** on the wider map | **Back at the doorstep** |
| ![The Home button on the wider map](monday-farm/map.jpg) | ![Back home with the open invitation](monday-farm/back.jpg) |
| **Map** in the backpack | **Farm** on the valley map |
| ![Backpack and Map](monday-farm/pack.jpg) | ![Farm button at the bottom of the valley map](monday-farm/valley.jpg) |

The browser used software rendering. These checks establish layout and input behaviour. Frame rates, battery impact and Safari on a physical iPad still need a device pass.

## Public check

[Publication to ToshiroPlay](https://github.com/Dsoto1/toshiroplay/actions/runs/53019488802) used the exact tested revision. Both the public pointer and the game frame matched it.

1. Created a disposable garden in Chromium. Closing the tab at the first letter save and reopening it kept the selected level, the read letter and one journal entry. The pause screen and scrapbook opened. The Web Audio output meter registered sound. Full screen and layout changes at 960 × 720, 720 × 960 and 1360 × 600 worked with no browser script errors.
2. In a separate temporary profile I supplied the day 8 morning state, opened the letter with the keyboard and tapped **Visit the farm → Backpack → Map → Home** on the public build. The child returned to the doorstep with the cow invitation still active.

The headless engine still logs diagnostics. The previous public revision and this one each logged 190 null tree parameters, two transform requests outside the tree and one zero rotation axis. The content validation and all counted tests passed on both. The pictures and touch checks above used a renderer.
