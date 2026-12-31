# A ribbon, a fishing spot and a farm lane

[Play The Good Garden](https://toshiroplay.com/play/the-good-garden/) · [How a lesson begins](ACTIVITY_STARTS.md)

**The farm has moved.** The rest of this page describes the original release. [The second Monday](MONDAY_FARM.md) shows where to find the three baskets and how to get back.

## One last move

In **Bread for Every Family**, try **Done** while a loaf is still on the tray. The child can keep playing. Once the five baskets each have three loaves, **Done** records the lesson immediately. The board stays just long enough to see the result. No closing pages, no unrelated invitation to Lantern Night and no button to dismiss.

| One last choice | Back to the garden |
|---|---|
| ![Three loaves in every basket](river-farm/baskets.jpg) | ![The bluebird speaks after the ribbon disappears](river-farm/return.jpg) |

![The lesson returns to the cottage with Anna's ribbon](river-farm/ribbon.jpg)

- Everyday work gets a golden ribbon with a picture of the work and the child's name, a chime and a few petals. With less motion the ribbon is still. The name stays out of speech.
- The child can walk away while the ribbon fades. The next job stays on the HUD. The bluebird waits for the ribbon before calling on its own.
- Lessons from home count toward the plan. They leave the village and its journal alone. Village jobs still change the world and leave a stamp on today's journal page.
- All 209 hands-on activities return without extra closing taps. Seeds still tuck under the soil. The three prayers end quietly. The 16 illustrated chapel stories keep their own closing words and **Stand up**.

## A quiet bend in the river

Follow the fish on the map to **The Fishing Spot**, west of the chapel. Choose **Sit and fish**, then tap a fish in a ripple. Tom comes along on some days.

![Three places to cast from the riverbank](river-farm/river.jpg)

| Wait for a nibble | Let it swim home |
|---|---|
| ![The wooden reel appears beside the child](river-farm/bite.jpg) | ![A minnow leaps into view](river-farm/fish.jpg) |

The float and line move toward the chosen fish. The nibble waits as long as the child likes. Tap the fish or the wooden reel twice, pausing as long as you wish. A first catch leaves a picture in the journal. The fish goes free. **Stand up** works in the middle of a turn.

The left ripple has minnows and roach. The middle has perch and trout. Look for a golden carp on the right, and a surprise for the next cast. Each pool shows its unfamiliar catches first. With less motion, the catch picture replaces the leap.

## Follow the sheep on the map

**The Village Farm** is open on the first morning. Follow the lane past the sheep to the pigs, the horse and the cows. Tap a basket on the fence to share an apple, a carrot or hay. The animal comes to the rail. There is nothing to earn or keep up with.

![The child shares an apple on the new farm lane](river-farm/farm-approach.jpg)

| A carrot for the horse | Sweet hay for the cows |
|---|---|
| ![A carrot over the horse gate](river-farm/carrot.jpg) | ![Hay at the cow pasture](river-farm/hay.jpg) |

The cottage hens stay at home for early jobs. The Farmlands still open later, with hens to pet there too. The farm is part of the village, with a map pin, paths and signs. There's no loading screen at the gate.

![Older animal faces above the new eyes, muzzles and ears](river-farm/farm-faces.jpg)

## Eight friends at home

Pet a cow or the horse. Tap **Come home with me** on the little cottage heart to welcome a calf or foal. The grown animal stays on the farm. The child can meet the little one in the pen back home.

![Eight pets with picture names in the backpack](river-farm/pets31-friends.webp)

Open **Backpack → Pets**, pick a friend, then **Looks**. Turn the little model with a finger. For the lamb, puppy, piglet, calf and foal, try a coat, a marking and a collar. The same animal appears on walks. A parent can keep walking pets at home in the play settings.

![Bramble the foal with a white blaze and a blue collar](river-farm/pets31-foal.webp)

## Checks

- Godot 4.3 validated 225 activities, 253 days and 10 dialogues. The full suite ran 10,519 checks plus its count guard, with zero failures. The rehearsal was baked again for the animal materials.
- A separate layout pass measured 206 ribbons in both text sizes at 1280 × 720, 1024 × 768 and 768 × 1024. All 1,236 fit. The other three practical activities are prayers.
- The first village pass caught two borders in the new path and a tap on the treehouse ladder that found the pig sign. Both flower groups are now outside the cow pasture. The sign sits on the back rail. The original path, ladder and reach checks pass.
- Tested fishing by touch and keyboard. The regression test waits two minutes before each turn of the reel and checks for a single journal entry. Tapping each farm basket in the rendered village shared one snack per tap.
- I replayed the bread lesson on the local export and again on ToshiroPlay. One tap on **Done** took the lesson from planned to done on the last correct board. The save held the same revision and two observations after the ribbon faded. There was no second tap, extra invitation, duplicate result or browser warning from replacing the button during input. In another disposable garden on the public build, the browser closed immediately on saving the first letter. The Growing level and the scrapbook entry survived. Checks included movement, audio output, keyboard focus, pause and the journal in fullscreen at 960 × 720, 720 × 960 and 1360 × 600.

### What the tablet has to draw

The same five camera positions on day one in Balanced at 1024 × 640. Each garden has every available pet, with the puppy walking alongside. The earlier garden has six friends and this one has eight. Both runs use the same Godot performance probe, with a stop at the farm added to the two test copies.

| View | Draw calls before | Now | Triangles before | Now |
|---|---:|---:|---:|---:|
| Beside the sheepfold | 342 | 408 | 513,997 | 575,470 |
| Home | 383 | 381 | 346,991 | 350,629 |
| All pets at home | 691 | 686 | 779,235 | 813,207 |
| Miriam’s garden | 805 | 823 | 911,074 | 936,920 |
| Riverbank | 705 | 698 | 677,958 | 683,432 |

Bringing the paddocks together puts more animals and fencing in the farm view. Faces share a mesh per species. Each new little companion has one skinned surface. A basket wakes while a snack is being shared. The river measurement is the normal walking view. Check the active reel, full pen and farm lane on a tablet. The software renderer here cannot predict frame rate on a device.

The images come from the running game and isolated game controls, with disposable gardens. The pet page uses a fixture with eight adopted friends. These checks used Godot 4.3 and Chromium on Linux with simulated taps and keyboard input. Physical tablet frame pacing and Safari still need a device check.

[Changes](https://github.com/Dsoto1/goodgarden/compare/29773614268a9e843dab4ff85626ece82f571454...6aa53ac3e64ea4d8a24924318c5a208ca6a1baa6) · [Branch checks](https://github.com/Dsoto1/goodgarden/actions/runs/53004904929) · [Main build](https://github.com/Dsoto1/goodgarden/actions/runs/53006751210) · [Publish](https://github.com/Dsoto1/toshiroplay/actions/runs/53008442706)
