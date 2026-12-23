# From the painted page into the garden

These are captures of the 3D game running in Godot 4.3. Fern is a fictional gardener. The first image shows the conversation camera, where the differences between the model and the painted portrait are easiest to see.

![Miriam smiles at Fern next to the sunflowers. Her teal scarf and silver curls echo the portrait in the dialogue.](watercolour/release_greeting.jpg)

## Faces and silhouettes

The upper row is the previous release, `224aaa6`. The lower row uses the same camera, light and expressions with the new art. The close-up aligns everyone at eye height and enlarges the children for inspection. The full-length lineup below shows their actual relative sizes.

![Previous versions of Miriam, Tobias and the two children](watercolour/base_close.jpg)
![Teal kerchief, fuller beard, curved plaits, individual curls and painted eyes](watercolour/painted_close.jpg)
![Full-length lineup with children at their in-game height](watercolour/painted_whole.jpg)

From behind, the running stitches, leaves and little brass clasp are part of the backpack mesh. Red, blue and green packs now carry the chosen colour onto the flap. The default tan satchel keeps its red lid.

![Two braided straps, blanket rolls and stitched flower pockets as seen from behind](watercolour/painted_back.jpg)

The shared eyes, cheeks, cloth shading and light also reach the other neighbours. Hair, hats and work clothes keep their personal details.

![Miriam, Tobias, Ruth, Amos and Greta](watercolour/painted_miriam.jpg)
![Elias, Mara, Finn, Hannah and Silas](watercolour/painted_elias.jpg)

## The walk to the square

Look at the grass in front of the beds and the colour in the sunlit plaster. Both shots use Medium with Less motion.

![Before, at the cottage gate](watercolour/base_front.jpg)
![After, with strokes in the grass, broken clay and roses over the door](watercolour/release_front.jpg)

The sign's lettering and emblem clear when the board opens a view to the child. Walking back to the garden restores both. The sign and all eight plots keep their existing touch targets.

![Walking behind the nameboard](watercolour/release_door.jpg)
![River and bridge in daylight](watercolour/release_lane.jpg)
![Lamplight in the square at dusk](watercolour/release_night.jpg)

## Rendering and handoff

The four models above use these triangle counts, measured from the meshes before culling. The group took 16 draw calls in both isolated captures. The children's resting eye height stayed at 1.04 metres.

| Model | Previous | New |
| --- | ---: | ---: |
| Miriam | 16,392 | 17,718 |
| Tobias | 16,802 | 16,286 |
| Red braids and dress | 23,014 | 21,928 |
| Dark curls and explorer clothes | 20,062 | 17,118 |
| **Total** | **76,270** | **73,050** |

- A single 256 × 256 mipmapped texture carries pigment, bristle marks and leaf strokes. Regenerate it offline with `godot --headless --script res://tools/bake_wash.gd`. The shipped game loads the result. Clothing carries its texture coordinates through animation. Rigid accessories use local coordinates.
- The vines are coloured triangles in the existing static scenery. They have no collision or per-frame animation. The capture at the market used 461 draw calls before and after. This is one fixed view, and other scenes can vary with the crowd and camera.
- Additional texture sampling has a cost. Triangle counts and draw calls alone cannot predict frame time. Compare sustained walking, outfit changes, conversations, rain and the piano on a physical tablet. Check Low and Medium on the same device before making performance claims.
- For the next art pass, check the flatter distant trees and the abrupt change from individual grass clumps to open meadow. Keep the paths readable at the ordinary walking distance.

### Release checks

Godot passed 4,993 checks. Content validation covered 218 activities, 253 days and 10 dialogues. The Web export opened a fictional Saturday garden in a 768 × 576 Chromium touch viewport, finished the loading sequence and retained the saved plants. The desktop capture also checked the name and crest on both sides of the sign and sampled the dusk and snow shaders. The headless exporter still prints the previous build's missing `gg_view_from` warning in the dummy renderer. The rendered Godot and Chromium sessions had no shader or script errors.
