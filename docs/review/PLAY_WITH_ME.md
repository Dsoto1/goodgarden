# Play with me

[The Good Garden on ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) · 1 January 2027 · `fffce33`

## One tap to throw

Go outdoors. Open **Backpack → My pets**, pick a friend who lives with you and tap **Play**. You can also walk with a familiar puppy and pause when it brings a stick. Tap the puppy itself. There is no need to find the stick in the inventory.

| Choose Play | Choose a paw |
| --- | --- |
| ![The puppy’s page with a leafy stick, boots, name tag and paints](play-with-me/puppy-book.webp) | ![Two paw marks in the cottage yard](play-with-me/puppy-ready.webp) |
| **The stick is in the air** | **The puppy brings it back** |
| ![Throw from the child's hand](play-with-me/puppy-go.webp) | ![Return along the path](play-with-me/puppy-back.webp) |

Choose again, tap **Stop** or walk away. Nothing gets lost if you stop partway. If it is too crowded, step into a clearing and try again. The stick has no timer, score or place on the day's list.

## A different invitation for each friend

![Eight toys shown close up in a separate Godot study](play-with-me/toys.webp)

The toys above are a close-up study. Below are the normal game views.

| Friend | What to try |
| --- | --- |
| Puppy | Throw the forked stick to either paw. Watch the puppy carry it home. |
| Kitten | Roll yarn to a paw and watch for the pounce. |
| Calf | Send the patchwork ball over and wait for a nudge back. |
| Bunny | Pick a daisy. The bunny hops over and brings it back. |
| Bird | Choose a sunflower and listen. Each spot has its own whistle. |
| Lamb | Choose a little garland and watch the lamb spring over it. |
| Piglet | Pick a pile of leaves. Look for the acorn under the piglet’s nose. |
| Foal | Choose a pennant. The foal gallops across and does a little dance. |

| Choosing a daisy | Yarn on the path |
| --- | --- |
| ![Daisies clear of the garden sign](play-with-me/bunny-ready.webp) | ![Rolling yarn with the cat](play-with-me/cat-go.webp) |
| **Sunflowers** | **Flower garlands** |
| ![Two singing spots](play-with-me/bird-ready.webp) | ![A lamb by two garlands](play-with-me/lamb-ready.webp) |

Play remembers one completed round a day in the existing friendship record. Repeating a favorite on a later day can shape the pet’s greeting. Walkers like a longer run where space permits. A sleepy friend lingers at the end. A pet that likes pats closes its eyes a little longer, and one that loves play runs faster. These are small variations. Each pet’s game is available from the start of its stay. The guide bluebird still has its own work.

## The bedroom mirror

| Before | Facing the rug |
| --- | --- |
| ![Mirror facing out of the cottage](play-with-me/mirror-before.webp) | ![Mirror turned in toward the rug](play-with-me/mirror-after.webp) |

Tap the glass, close it and tap the daisy on top. Both open the mirror, even with the hat pegs behind it. The frame now stands 10 cm farther inside the room, turned to −72° with a slight backward lean.

## Screen and touch checks

| Snowy Farm Road | Portrait |
| --- | --- |
| ![Chalk paws on sloping snow](play-with-me/snow.webp) | <img src="play-with-me/portrait.webp" alt="Fetch on a portrait tablet" width="320"> |

* Godot 4.3 on Linux, Compatibility renderer, software graphics. Simulated touch at 1024 × 768 opened all eight games from the book. In separate world runs each game started with a tap, finished, replayed and stopped. At 768 × 1024 the puppy, bird and lamb repeated that sequence. A snowy walk tested the puppy’s own invitation. The mirror walk tested the oval and daisy on consecutive visits.
* During play the existing walker becomes the visitor. No extra follower or permanent toy physics runs in the village. Ground and view checks run when the child starts the game. The toy meshes and both chalk designs are cached. Each toy uses one opaque mesh with shadows off. The winter trail reuses the walker’s existing limit. The rehearsal bake ran again.
* Two marks where space allows, one in a tighter space. In a blocked spot the child gets a short hint. The parent setting for pet walks also controls these games. Less Motion keeps the choices and return, with no extra bouncing, spinning or throwing gesture.
* [Branch checks](https://github.com/Dsoto1/goodgarden/actions/runs/53160265719) and [main Web build](https://github.com/Dsoto1/goodgarden/actions/runs/53161057367) ran 10,868 checks including the guard, with zero failures. Added 110 checks covering play, toys, the book and the mirror.
* [Publication](https://github.com/Dsoto1/toshiroplay/actions/runs/53161569576) used `fffce33cf9f6fff29ab2850ffbdb7e78aee79046`. A fresh Chromium touch profile checked the live revision, instant close after the first letter, reload, cat appearance, name and walking choice, the indoor hint, sound output, pause, keyboard movement, full screen and rotation.

## In the live playtest

| Inside the cottage | On the path by the gate |
| --- | --- |
| ![Clover’s yarn button with a reminder to step outside](play-with-me/inside.webp) | ![The child holding the yarn, with Clover waiting in the grass](play-with-me/clover.webp) |

In a disposable garden on day one the cat kept the new gray coat. On the grass
at the outer edge of the garden the game asked for a more open spot twice.
Looks can be misleading at the edge of walkable ground. On the path between
the cottage and Miriam’s fence, Play immediately showed two marks. A tap rolled
the yarn. The cat returned and the garden saved `bond.cat.play` for day one.

In the live browser a pair of quick taps near the farther paw followed by Stop
left the child standing by the village sign. The memory still counted once.
A separate 740 × 696 Godot test with two taps on a single paw stayed in play
and counted one turn. Check the second tap on device, especially near a sign.

The headless build log still reports the same 46 missing global shader uniform
errors as the previous release. The rendered Godot runs and the live Chromium
console showed no shader errors.

**Still to check on hardware** — iPad Safari with finger and Apple Pencil. Try a quick second tap and Stop during the lamb’s jump, then walk back to the garden. These simulated runs do not measure tablet frame times.
