# A friendly face at the garden gate

The first character pass for children aged five to eight. Keep the round, playful proportions of a picture book. A child should be able to tell at a glance that Miriam is happy to see them, or that a friend has just spotted something surprising.

![Fern and Miss Miriam talking by the garden gate](storybook-cast/miriam.jpg)

This is the game's conversation camera in a disposable garden, on the Light setting. The dialogue portrait in the corner is the existing illustration. The two people on the path are the new 3D models.

[Watch three children wave in the mirror](storybook-cast/wave.webp) · [See the mirror choices](../../assets/gardener_choices.png)

## The same children, before and after

| Before | After |
| --- | --- |
| ![Original children](storybook-cast/children-before.jpg) | ![The same children with rounder cheeks and lifted fringes](storybook-cast/children-after.jpg) |
| ![Original moods](storybook-cast/expressions-before.jpg) | ![Worry, wonder and delight](storybook-cast/expressions-after.jpg) |
| ![Original side views](storybook-cast/profiles-before.jpg) | ![The new forelock, curls and bob](storybook-cast/profiles-after.jpg) |
| ![Original neighbours](storybook-cast/neighbours-before.jpg) | ![Miss Miriam, Mr. Tobias and Mrs. Ruth](storybook-cast/neighbours-after.jpg) |
| ![A stride before](storybook-cast/walk-before.jpg) | ![The same stride with the shoes close to the path](storybook-cast/walk-after.jpg) |

The comparison uses the same looks, camera, lighting and poses on both builds. The children keep their original standing height. Their cheeks are fuller, their eyes sit a little lower and their sleeves gather into soft rounded shoulders. The adults keep their own smiles, expressions and ways of waving.

## How to try it

1. At the bedroom mirror, try braids and freckles, a curly head, then a bob with glasses. Tap the child and watch for a grin and a wave. Turn on Less Motion and repeat. The child should stay still.
2. Walk or run to Miriam. Check the child looking up at her and both pairs of feet as they move. Check the hair from the side, particularly with a hat.
3. Visit the bakery. Tobias still has flour on his nose. Check the edge of his white hat and the smile under his moustache.

## Easter compatibility

![The two women smiling in the garden](storybook-cast/easter.jpg)

The Easter team’s chosen ending, at 66 seconds in the meeting. This was a separate local check using the preview files from `claude/resurrection-garden` at `2cfc5cc` with the new cast. Checked six frames from the burial and the meeting. The child and village changes can be reviewed independently. The Easter code, artwork and timing stay on the specialist’s branch.

## Cost and checks

Godot 4.3, Linux, software OpenGL, 1366 × 768. The camera reports visible primitives and draw calls for each group. These are render counts from a controlled comparison. Timing, heat and memory on a physical tablet still need checking.

| View | Primitives before | Primitives after | Draw calls before and after |
| --- | ---: | ---: | ---: |
| Three children | 56,846 | 56,558 | 12 |
| Three neighbours | 47,996 | 47,628 | 12 |
| Three expressions | 63,048 | 63,048 | 12 |
| Side views | 51,250 | 50,962 | 12 |
| Five walking | 90,850 | 90,194 | 21 |

The mirror still displays one live child. Its regenerated button sheet adds about 65 KiB to the source PNG. The wave clip uses three mirrors only for this comparison. The new shapes reuse the mesh cache, skeleton, pigment sheet and existing draw passes. Rebuilt the material rehearsal with Godot. Walking speed, pathfinding, saves and family profiles are unchanged.

The eight additional checks cover freckles with glasses, the single hair and accessory surface, foot contact and lift at two speeds, and the mirror greeting with Less Motion both off and on.

### Reproduce the gallery

Run each command with a display and a separate output folder. Use the same tool on the base revision for comparison.

```sh
godot --resolution 1366x768 res://tools/character_storybook.tscn -- --out=/tmp/cast
godot --resolution 900x400 --fixed-fps 20 res://tools/character_storybook.tscn -- --waves --out=/tmp/waves
```

### Handoff to the lead

- Based on `798e96e`. Tested the game code from `7352a3a` plus this pass. The intervening upstream change only records the chosen Easter ending in three documents.
- Godot 4.3 headless suite exited successfully with 9,817 checks including the count check, zero failures and no script errors. The prior [GitHub test run](https://github.com/Dsoto1/goodgarden/actions/runs/52035405089/job/160891517198) and this run both logged 29 missing cat skeleton paths during the end-to-end test, plus dummy renderer diagnostics. Leave the cat for a separate investigation. No such errors appeared in the graphical cast run.
- The shared files are `character_model.gd`, `body_mesh.gd`, the hair builders, `character_face.gdshader`, the mirror portrait, button sheet and material rehearsal. The cache, culling and accessory batching stay in place. Merge the eight added checks into the current minimum if other tests have landed. Only the lead publishes.
