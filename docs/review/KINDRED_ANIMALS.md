# Little friends in The Good Garden

[Play on ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) · 1 January 2027

![A golden puppy offers a forked stick on the farm road](kindred-animals/stick.webp)

The puppy walked with the child from the garden, stopped in the snow and turned to show its find. This close-up uses a study camera. Here is the same stop at normal play distance, with a closer look at the trail.

| Farm road | Paw prints beside the child's boots |
| --- | --- |
| ![The child pauses in the snow beyond the gate](kindred-animals/walk.webp) | ![Paw and boot tracks in the snow](kindred-animals/prints.webp) |

## Try it together

1. Pet the little dog in the village and invite the puppy home. Choose **Backpack → Pets → Puppy → Walk with me**. Give the puppy a pat once it is yours.
2. Take a short walk outdoors. Stop on a clear patch with the puppy beside you. After about five metres together, the puppy can offer a stick. Tap the puppy for a line about the find. The stick needs no pickup.
3. Walk a little farther on a sunny day and pause again. A butterfly can settle on a nose. The kitten and lamb need no earlier gift. In rain, try looking down at the soft ground. In Christmas mode look for tracks in the snow.
4. Try sitting with a lamb you have patted. Watch its eyes when you stand. Try kind hands on two different days with the kitten at home.
5. Tap the animal's picture in **Pets** after returning on a later day. A friend who likes pats leans into a scratch. A walker gives a playful turn. A sleepy companion bows. The guide bird remembers completed trips.

![Godot study of five gifts, two butterfly visits, the hen and the little bluebird](kindred-animals/finds.webp)

The model sheet uses the book lighting and the actual walking models. The puppy has a stick, the bunny a daisy, the piglet an acorn, the calf clover and the foal a stalk of oats. The butterfly lands on one friend at a time. A find can appear once per friend per play day, a butterfly once per day, within a continuous session. Reopening can repeat a visit after a fresh walk. Trust and favorite activities persist across sessions. Nothing counts down while the child is away.

In two 1024 × 768 runs, a simulated screen tap on the visible pet from the play camera walked the child into patting range. The usual caption showed the find. The first greeting was set up in the Godot harness.

| A winter walk | A spring pause |
| --- | --- |
| ![A little forked stick, just for you](kindred-animals/tap-puppy.webp) | ![A butterfly kiss, right on the nose](kindred-animals/tap-lamb.webp) |

## A place of their own

| The cottage | Seven small homes |
| --- | --- |
| ![Tiled stove, named basket, dish and ball of wool](kindred-animals/basket.webp) | ![Friends at the gate with their own toys and beds](kindred-animals/gate.webp) |

These closer camera views show the thread colors. Try a new collar and check the dish, toy or blanket. The bird's perch has a seed shelf. A grown-up can turn following off. The friends still live at home.

## Farm families

| Earlier | Now |
| --- | --- |
| ![Original sheep, lamb, cow, horse, pig and dog](kindred-animals/farm-before.webp) | ![New coats, muzzles, eyes and ears on the same six models](kindred-animals/farm.webp) |

The portraits fit each model to its own tile. The lamb is smaller in play. At Ruth's meadow a lamb follows a particular ewe. When the farm opens on the second Monday, look for a calf, foal and piglet. They stay in their own paddocks and pause for a pat. A little one can come home through the existing invitation and will be gone from its paddock on the next visit. The grown-ups keep their feeding and naming jobs.

![Close view of the calf with its mother](kindred-animals/calf.webp)

| By the pig pen | The foal and mare |
| --- | --- |
| ![The piglet on the farm at play distance](kindred-animals/piglet.webp) | ![Horse and foal at play distance](kindred-animals/foal.webp) |

## A walk in the woods

![Study of the meadow rabbit, deer family, squirrel and fox](kindred-animals/wild.webp)

Look beside the fallen log and the fern bank in the Wilderness. The squirrel pauses with its acorn, the fox listens and the deer slow together near the child. The meadow rabbit keeps its own routine. The animals leave the path and every tap free.

![The deer at the woodland clearing in normal play on Low](kindred-animals/glade.webp)

## Rendering and checks

These figures are geometry counts from Godot 4.3. A surface can require additional passes for lights and shadows. The numbers do not predict iPad frame rates.

| Scene | Earlier | Now |
| --- | --- | --- |
| One of each of the six farm models above | 18 surfaces, 13,048 vertices, 10,620 triangles | 12 surfaces, 9,347 vertices, 12,928 triangles |
| Woodland glade | 3 deer, 45 surfaces, 2,400 triangles | 5 animals, 5 surfaces, 10,786 triangles |
| Meadow rabbit | 6,914 triangles | 2,514 triangles |
| Furnished pen structures, all seven homes | 1 surface, 920 triangles | 2 surfaces, 2,442 triangles |
| Scattered grain | 26 separate grains | One reusable batch of 26 |

- The farm and glade trade more triangles for fewer surfaces. The three new paddock babies are additional. Each uses one shadowless coat and a two-triangle patch when nearby. They first appear when their paddock is on screen and close. The woodland adds one model at a time and shares one clock. Facial movement pauses at a distance.
- The cottage stove, wool and bowl add 776 triangles to the basket batch with no new light. The walker reuses up to 16 impressions. At most one gift or butterfly rides on the model. Gifts use one cached mesh per kind.
- No new start screen, texture pack, physics body or permanent HUD. The personal history skips region refreshes. The garden saves it as ordinary facts. [Memory rules](../design/PLAYTEST_FUN.md#how-they-get-to-know-each-other).
- Linux Godot Compatibility with software OpenGL, including Low at 1280 × 800. The pictures are captured from game scenes or isolated Godot model studies. No physical iPad test. Check Safari on an iPad with a Pencil next, particularly the first approach to the farm, footprints during a fast drag and a tap on a friend carrying a find.

The game runs [`1dab688`](https://github.com/Dsoto1/goodgarden/commit/1dab68819a153a4ff131f31ebf15b9e773f3b54e). The [branch](https://github.com/Dsoto1/goodgarden/actions/runs/53151368098) and [main](https://github.com/Dsoto1/goodgarden/actions/runs/53152101273) suites each passed 10,758 checks including the guard. [ToshiroPlay deployment](https://github.com/Dsoto1/toshiroplay/actions/runs/53152935825) used that exact revision. A fresh Chromium profile verified the live frame, letter save after immediate close, restored coat, name, pet walking toggle, portrait turn, sound activity, keyboard focus, fullscreen and resizing. The new animal encounters were checked in Godot.

**Build log follow-up.** Godot's automated headless build still reports 46 missing global shader uniform errors, the same names and counts as the [preceding release](https://github.com/Dsoto1/goodgarden/actions/runs/53144111603). The uniforms are declared in `project.godot`. The dummy renderer also logs null mesh messages. The rendered Godot farm road walks and the public Chromium run had no shader or script errors. Keep a graphical check alongside the headless suite.
