# From the page to the village

An art study on top of `224aaa6`. These are Godot renders. The upper row uses the live models from that revision. The lower row uses this branch. Both rows have the same poses and light. Portraits are enlarged for comparison. The game keeps the original height and eye level for each child.

![Four character studies beside the existing illustrated dialogue portraits](portraits/comparison.png)

## In conversation

The same child meets Miriam among the cabbages. Her teal headband, loose silver curls and cream sleeves echo the illustration in the dialogue card. The character keeps her basket and work apron. The sample uses the warmer skin swatch and brown eyes for Miriam. Check these choices with the art lead. At Christmas her usual wool hat takes over.

![Fern and Miriam in the teaching garden, in the running game](portraits/greeting.png)

## What changed

- The face shader softens the lower eyelid and lip, lets the top lid shelter the iris, and brings warm colour to the cheeks. The existing facial expressions still drive the painted features.
- Tobias has a more rounded beard, softened smile and tilted baker’s cap. A warm ridge is painted into the existing hair meshes. The cloth colour varies around the sleeves and body.
- The test pair of children use the existing profile choices. Their proportions, animation, collisions and save keys stay the same.

## Cost and next checks

Godot 4.3, Compatibility renderer, four figures in an isolated view, no environment geometry. The test used a 1,536 × 570 orthographic camera and the same light for both rows. Counted mesh faces and sampled the renderer after the view settled.

| Mesh triangles | Live at 224aaa6 | Study |
| --- | ---: | ---: |
| Miriam | 16,392 | 17,718 |
| Tobias | 16,802 | 16,286 |
| Child with braids | 23,014 | 21,060 |
| Child with curls | 20,062 | 17,940 |
| Total | 76,270 | 73,004 |

Both shots reported 16 draw calls. The isolated scene cannot predict tablet frame time. Miriam costs 1,326 more triangles and the face shader does more arithmetic. Check low detail, glasses, all skin tones, a winter wardrobe change and frame pacing on a physical tablet before release.

Next, compare the children from behind on the cottage path. Prioritize the shape of each braid, grouped curls and backpack stitching. Check the baker at the oven and monitor whether white clothing loses detail at noon. For other villagers, use the face atlas to pick one distinguishing shape and a few colours that survive at walking distance.

The isolated prototype passed 4,966 Godot checks at a fixed 30 FPS and content validation of 218 activities, 253 days and 10 dialogues. Physical device tests remain open.
