# My pets

Open **Backpack → Pets**. Children can see every face before they know the animal’s name. Teal frames show who has come home. A question mark means “Where can I find this friend?” Tap anywhere on that card. A gold outline connects the animal to its clue. The clue leaves the garden unchanged.

| Before | Tap the bunny |
| --- | --- |
| ![The old album with seven silhouettes](pet-portraits/before.webp) | ![The bunny has a gold outline and a clue about the clover](pet-portraits/meet.webp) |

## A pet of their own

The album reflects the chosen coat. A pin shows a collar or a bow, and paw prints mark the one pet walking with the child. The small clover on the live portrait is Clover’s picture name. Children who name a pet with letters keep the same display-only privacy they had before.

![The eight named friends with Clover on a walk](pet-portraits/friends.webp)

The boots start a walk. The button turns teal and tells the child how to have the pet stay home. The parent’s walking setting still applies. The tag opens naming, and the palette opens coats, markings and accessories. Sending an animal back to its first home still takes a two-second hold.

![Clover’s boots, tag and paint box](pet-portraits/pet.webp)

The painting shows the coat. The small drawings in the middle row show how a marking changes the fur. The live model shows everything together. Drag to turn the animal, then tap to bring its face back.

![A grey kitten with stripes and a red collar](pet-portraits/looks.webp)
![Guide bird feathers and scarves at the largest text size](pet-portraits/guide-looks.webp)

## Tablet cost and checks

- Two sheets hold 32 paintings. Two smaller sheets hold the actions, guide feathers and accessories. Together the four imported textures occupy 1,148,138 bytes in Godot 4.3. The menu loads them on demand. It retains them through page turns and releases its references when closed.
- The album no longer builds a 3D scene for eight pets. One live preview serves all the detail pages. Only idle turning is capped at 30 updates a second. Changing a look or dragging requests an immediate redraw. Less Motion keeps the pet still between edits and touches.
- The kitten’s collar, face and pose are clearer. The guide bird fits the frame and the robin’s breast sits clear of its body mesh. Existing shaders, materials and save format are unchanged.
- The pet tests cover the printed faces and pins, clue selection, the closed album, preview redraws, keyboard and touch layout, walking permissions, naming and the pen. The layout sweep checks 1280 × 720 and 1280 × 960 at 1.0 and 1.6 text size, including a minimum 64-unit touch target and no scrolling.
- These are actual Godot captures from a disposable garden on Linux with OpenGL software rendering. For another set, use a fresh XDG_DATA_HOME and a graphical display. Run `PET_OUT=/tmp/pets PET_SCALE=1.6 godot --resolution 1280x960 res://tools/pet_walk.tscn` with Godot 4.3. The helper uses fictional pets.
- A physical iPad Safari check is still useful. Open the album, try a clue, switch coats quickly, drag the preview and reopen the garden. Check the first opening and dragging for pauses.

## Touch release

In the first live check, tapping a pet and opening **Looks** saved the coat but printed a Godot `can_process` error. The outgoing button had already left the tree when the engine finished dispatching the touch. Page-changing signals now defer the turn until after the release. Choosing a coat still takes effect immediately.

I replayed the same ten touches on both revisions in Godot 4.3 using `InputEventScreenTouch` with mouse emulation. I tapped the bunny clue, cat, Looks, back, Name, My own name, back twice, My pets and the guide bird. Both runs reached the expected pages. The eight dispatch errors on `44ef83d` fell to zero on `58787aa`. The focused suite passed 308 checks.

## Published build

[Play on ToshiroPlay](https://toshiroplay.com/play/the-good-garden/) · [Godot tests and web export](https://github.com/Dsoto1/goodgarden/actions/runs/53077853016) · [Release](https://github.com/Dsoto1/toshiroplay/actions/runs/53078316503)

The published build is `58787aa`. All 10,633 checks passed including the count guard. The web bundle grew by 1,148,912 bytes from `2fa1a12` before transfer compression.

A fresh Chromium profile using touch opened the live album, got the bunny clue without adopting it, changed the kitten from ginger to grey and closed the game. The grey portrait returned on reopening. The test chose Clover, turned walking on and off and found no browser errors. The same run checked saving immediately after reading the first letter, audio output, pause, journal and fullscreen resizing. This was a software-rendered Linux session. No device frame rate is inferred from it.

| The live pet book | Picking a picture name |
| --- | --- |
| ![Backpack pet album on ToshiroPlay](pet-portraits/live-initial-gallery.webp) | ![Clover's name in the live game](pet-portraits/live-clover.webp) |
