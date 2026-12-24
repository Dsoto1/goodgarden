# A pawful of sunlight

The first of the two [discoveries at home](../design/CURIOSITY_AT_HOME.md). Built from `8c44193` on `claude/cottage-sunspot`, for the joint review.

![The amber swings, the light slips over the rug, and the kitten pounces on it and looks under one paw](cottage-sunspot/loop.webp)

All pictures here are frames from the game, from where the child's own camera stands. Most are zoomed in.

## What a child sees

A drop of amber hangs from the curtain by the bed. The sun through it lies on the blue of the rug. In the morning the kitten turns one ear to the light as it stretches.

**Tap the amber.** It swings on its cord and the light slips away over the rug. The family's cat looks up, hops down, creeps close, wiggles and pounces. For a moment the light is under both paws. Then the cat lifts one paw to look, and the light has slipped out. It follows, turns round in the warm spot and has a little nap before it goes out for the day.

| The light is there to find | Both paws on it | It has slipped out |
| --- | --- | --- |
| ![The cottage in the morning with a warm spot on the rug and the letter on its stool](cottage-sunspot/morning.webp) | ![The kitten has pounced on the light](cottage-sunspot/caught.webp) | ![The kitten lifts a paw and the light lies in front of it](cottage-sunspot/peek.webp) |

**Tap again** and the drop swings the other way. This time the cat pats after the light, one paw and then the other, before it springs.

| The second tap | On a rainy day |
| --- | --- |
| ![The kitten pats at the light with one paw](cottage-sunspot/pat.webp) | ![A raindrop slides down the pane while the amber tilts, and the kitten watches from its basket](cottage-sunspot/rain.webp) |

| In the evening | With Less motion |
| --- | --- |
| ![The amber catches the lamp](cottage-sunspot/evening.webp) | ![The amber glints, the light lies elsewhere and the cat looks at it from where it rests](cottage-sunspot/still.webp) |

With the cat outside, the light hops over the rug twice and comes home by itself.

## Nothing waits for it

- One can walk away, read the letter or open the backpack at any moment. The cat straightens up and goes on with its morning from where it stands.
- It is always the cat that is in the room already, in the coat and collar the child chose. A cat at the water bowl goes back to its bowl. One that walks along goes on walking along.
- The cat goes round the child and the furniture on its way to the light.
- Tapping the cat still pets it, and it leaves the light for that. Tapping the light walks into it. A drag that begins on the amber steers.
- No new screen, reward, saved fact, sound file or lamp. Right beside the amber, the usual button offers "Swing the sun catcher". The drop's notes are the game's own bells, and everything can be seen with the sound off.

## Where it lives

| File | What it does |
| --- | --- |
| `scripts/world/sunspot.gd` | the amber, its light and ray, the raindrop and the glint |
| `scripts/world/sunspot_kitten.gd` | what the cat makes of it, step by step, and how it gets back to its day |
| `scripts/world/kitten_joints.gd` | joints for the cat while it stretches or plays |
| `scripts/world/pet_follower.gd` | the morning walk to the door, which a game can now stop and take up again |

**The cat changes over unseen.** `kitten_joints.gd` hangs the same pieces of the same coat on a skeleton, in the same place. Springs move them, so one pose flows into the next. The plain mesh comes back once the cat stands square. When the cat's shape in `pet_model.gd` changes, `tests/cottage_sunspot.gd` says which piece has no joint.

**Keep the hook clear of the quilt.** The bed lies right behind the curtain on the screen. The drop hangs in front of bare boards so that both can be tapped. Its touch target is one point with the usual slack, about 1 cm all round on a 10-inch tablet.

**Changing a pose.** Each is one line in `POSES`. The order of the game is in `_play`.

## How we checked

- Godot 4.3 suite: 6,250 checks, 0 failures. The untouched game gave 6,172 in the same container. `tests/cottage_sunspot.gd` adds 78, called from `tests/pets.gd` in its disposable garden. Fingers there are real presses, drags and releases.
- The tests cover real taps from four places, a normal morning (same route, same time), a second and a fortieth tap, the cat outside, at its bowl and at the child's heels, seven moments of the chase broken off in four ways, petting, rain, sunset, evening and Less motion. Breaking the code on purpose in 20 ways turned the matching check red each time.
- Going back to the title and opening another garden, or the same one, at six moments of the chase: nothing is left behind and the next garden has its own cat. This was tried by hand and is not in the suite.
- A browser build in Chromium at 960 × 720 with simulated touch: a cat at its bowl, a black cat with socks at the child's heels, and a rainy day. No errors, and no longer frame when the cat begins to play.
- In the cottage it adds 4 draw calls to 736 and about 2,100 triangles to 810,000. At rest it sleeps. From outside it is neither drawn nor run. The cat's joints are sewn once for each coat, in about 5 ms, while the garden opens.
- `assets/rehearsal.tres` needs no change. Baked from this branch, it holds the same 64 looks.

## For the joint review

- `MIN_CHECKS` in `tests/test_runner.gd` is left at 6171. This branch alone would make it 6249.
- A trial merge with `claude/garden-pinwheel` at `e1ef48b` had no conflict and gave 6,289 checks, 0 failures. Both together would make it 6288.
- Not tried yet: a physical tablet, Safari, the sound of the bells on a device, and a first visit by a child. Watch whether they find the amber without being told, and whether the letter still comes first for those who want it.
- As before this branch, a child who stands right on the cat's way to the door is walked through. During the game the cat goes round them.
