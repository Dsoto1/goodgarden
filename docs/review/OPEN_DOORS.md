# A carol book and open doors

These are captures from the running game. The songbook and village pictures use Christmas Mode. The web piano examples use a touch-enabled Chromium test profile.

## Start at the blue house

Tap the wreathed door across from the workshop, then the little bells on the table. They answer in a different chord each time. Tap the green mat or **Go back outside** to return to the same doorstep.

![Blue house near the workshop, with separate space for the artwork and labels on Backpack and Pause](doors/out2.jpg)

![A visit to the Blue Music Room](doors/discovery2.jpg)

The 52 additional destinations share a set of cutaway room designs and 17 kinds of working models. Six are homes around the village square. The others include mills, the potting shed, barns, the hen houses, tents, the crystal mine, the abbey church, the lighthouse and Bellhaven. The little door signs along the roads let children visit buildings beyond walking ground. The lighthouse has a shore entrance and the cathedral and castle use the inner gate. A new door opens with its region or stretch of road. Distant skyline miniatures and map artwork remain scenery.

| Grow flowers in the potting shed | Turn the windmill sails |
| --- | --- |
| ![Windowsill flowers](doors/discovery7.jpg) | ![A working model windmill](doors/discovery8.jpg) |

![Candles in the abbey church](doors/discovery20.jpg)

Six previously furnished rooms now have a short sound story each. Tap the oven in the bakery, the cutting board in the workshop, the farmhouse soup pot, the hut window, the book stand in the scriptorium or the left porthole in the captain's cabin. Each has three turns. Children can explore them without starting a job.

## Play across the keys

Open **Backpack → Music**. Hold one finger down and slide another across the lower part of the keyboard. Higher up, the black keys play too. A quick sweep can cross several notes between touch events. The keyboard fills in those notes and releases each finger independently.

![First a low C and F sharp together, then a high C and F sharp, then both fingers up](doors/contacts.png)

![The first three notes are green after a single E to C slide in Hot Cross Buns](doors/answered.png)

## Play a Christmas carol

Turn on Christmas Mode in Settings, then open **Backpack → Music → Songs**. Try **Listen**, then follow the gold arrow. All eight short arrangements are available together. **My songbook** switches back to the regular tunes. Listening leaves the song for the child to learn. Learned carols belong to that child's garden and do not advance the regular book.

![Christmas songs at normal text size](doors/book.jpg)
![Silent Night on the keyboard](doors/xmas.jpg)
![The same song choices at maximum text size](doors/bigbook.jpg)

## Notes for the next build

- Keep the house numbers in `scripts/world/visits.gd` stable. Saved indoor positions use that number. Check that a reload remembers the model and that leaving returns to the correct path.
- Only the last visited extra room stays built. Its navigation is baked from that room alone. Keep the sightline check before tree batching and the camera framing local to these rooms.
- The keyboard owns a gesture only when it starts over a key. Touch-to-mouse emulation remains on for the rest of the game. Keep the songbook progress keys separate.
- Run `tests/test_runner.tscn`. The tablet checks start at each threshold, project the tap through the camera, walk to the discovery and come back out. They also check captions, accelerated slides, simultaneous fingers and all eight carols.
- On a physical tablet, check rapid sweeps with audio, interrupted gestures, sustained play, large text, doorway approaches from a distance and returning with a pet. Simulated touch does not measure device latency.
