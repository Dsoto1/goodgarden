# A face to greet the child

Open **Backpack → Pets** and choose a friend who lives at home. Drag the big picture to turn the animal. Tap to say hello. [Watch the kitten, puppy and lamb respond](living-pets/hello.webp). The child can take over mid-hop with another drag. Less Motion brings the face straight back in one still picture.

| Earlier models | The new models |
| --- | --- |
| ![Eight earlier pets and their guide with plain coats](living-pets/before.webp) | ![The same nine models with softer coats and new faces](living-pets/book.webp) |

These are captures of the game's models with the pet book camera and lighting. The plain paper makes outlines easier to inspect. The album still uses the [painted portraits](PET_PORTRAITS.md). The live model on a friend’s page wears all of the child’s choices together.

![The brown puppy in the pet book](living-pets/puppy.webp)

## What to try

- Tap a friend. Both eyes crinkle into little crescents. The kitten at home still has independent pupils, lids and ears for its game with the sunbeam.
- Turn the puppy and piglet sideways. Their long noses should stay in the picture, with room behind the tail. Try white socks on a dark coat, a patch around one eye and a bow on the bunny’s ear.
- Come home to a full pen. The friends spread out near their own houses. Watch for the puppy’s head tilt and wag, the piglet sniffing twice, the lamb dipping its head, the calf looking around and the foal flicking its tail.

| A tap, paused at the smile | Dark coats and white socks |
| --- | --- |
| ![Nine smiling pets](living-pets/smile.webp) | ![Coat and accessory examples](living-pets/colors.webp) |
| Turned sideways | The dressing page at 160% text |
| ![Profiles with room for noses and tails](living-pets/side.webp) | ![A grey kitten with stripes and a bell](living-pets/looks.webp) |

The full pen below uses a closer inspection camera. The second picture uses the normal walking camera with a puppy following the child. Both use the low scenery setting.

![Seven friends spaced apart in the home pen](living-pets/gate.webp)
![Walking with the puppy near the cottage](living-pets/walk.webp)

## Drawing cost

The same meshes serve the pen, walks and the book. The five young farm companions keep their seven joints. The guide's wings still move separately. Adult livestock and the separate wild encounters keep their own designs.

| Nine default models, one of each | Before | Now |
| --- | ---: | ---: |
| Mesh surfaces, graphical renderer | 12 | 11 |
| Vertices | 20,941 | 18,944 |
| Triangles | 31,430 | 28,110 |

The shorter coat, wavy locks, wool and feathers share one original 512 × 512 greyscale texture with mipmaps. The imported file took 108,434 bytes in the local Godot 4.3 build. The material samples that texture once on fur. The iris and both highlights are painted on the curved lens. No transparency pass, strands, extra lights or per-pet update loop. The greeting uses the existing preview redraw budget of 30 per second. The still gallery has no spinning 3D models.

In six alternating headless Linux launches per version, creating and freeing all nine models with the same looks took a median of 3.8 ms before and 2.0 ms after, once cached (20 repeats per launch). The first build was noisier. The ranges overlapped, at 51–129 ms before and 58–103 ms after. This measures model assembly only. No rendering or network cost is included.

These are totals. The bunny and small bird each gained detail. Added shading also costs work. Triangle counts alone cannot predict an iPad frame rate. The physical-device check is still open. On iPad Safari, try alternating fast drags with taps, changing coats straight after loading, and returning to a full pen in the rain.

## Repeating the review

Run Godot 4.3 in a fresh disposable data directory. Set `PET_OUT` to a writable directory and run `res://tools/pet_study.tscn` to capture the nine default poses. Try `PET_SMILE=1`, `PET_TURN=54` or `PET_COAT=3 PET_MARK=1 PET_EXTRA=2 PET_TURN=-4`. Use a graphical renderer for the surface comparison. An older guide material merged differently on the headless renderer.

`tests/pets_page.gd` checks the surface and triangle budgets, eye and coat markers, full rotation, greeting and Less Motion. `tests/pets_pen.gd` checks spacing, and the cottage tests exercise the jointed kitten. After changing the material, run `res://tools/bake_rehearsal.tscn` again to cover the garden and lamplight.

## ToshiroPlay

[Game revision `e9f6ad3`](https://github.com/Dsoto1/goodgarden/commit/e9f6ad32f41915e4702ea9b82842a62401f1070f) went live on 1 January 2027. The [release build](https://github.com/Dsoto1/goodgarden/actions/runs/53144111603) passed 10,684 checks including the guard. The validator found no problems across 226 activities, 253 days and 10 dialogues. [Website publication](https://github.com/Dsoto1/toshiroplay/actions/runs/53144853248) used that exact revision.

These images come from the released game in a fresh Chromium profile with touch emulation. The same kitten turned with a finger drag, then faced the child again on a tap.

| Facing the child | After dragging |
| --- | --- |
| ![Ginger kitten in the live game](living-pets/live-face.webp) | ![The kitten's back and curled tail](living-pets/live-turn.webp) |

The gray coat survived closing and reopening the garden. The album picture matched the one saved before closing. Selecting the Clover picture name and toggling the boots on and off updated the save. The same walk checked the bunny clue, first letter, journal, keyboard controls, audio output, fullscreen and rotation. No browser or game script errors were observed.

![Clover in the selected gray coat with the walking boots on](living-pets/live-walking.webp)
