# The little gardening glove

![A seed and its hole, turning a window pane, and sliding across the piano keys](gestures/glove.webp)

This short loop uses frames from the game and skips most of the initial wait. In play, the glove makes one silent demonstration and disappears. The hand and trails are drawn over the board without touching the real pieces. The preview stays out of the game download.

## What a child sees

The glove waits for spoken directions to finish, then gives the child 2.6 seconds to start. A press dismisses it and continues to the board. The 2.8-second example ends on its own if the child watches.

- In the bean row, tap the stick to measure. If the child pauses again, the hand can show how to move a peg to the mark.
- A dotted trail connects a piece to a place to try. The same skill carries between seeds, sorting trays, the scales and other activities. Dragging still works.
- A curved arrow shows how to turn a pane. The hand can also point to a detail under the magnifying glass.
- A ring on a glass shows where to hold after picking the jug. A glass already at its line is skipped.
- A continuous trail shows a slide across the piano. The songbook and guided songs keep their own cues.

| After measuring with the stick | Pouring with Less motion |
| --- | --- |
| ![A peg and the mark from the real stick](gestures/peg.jpg) | ![A stationary glove and a trail from the jug to a glass](gestures/still.jpg) |

**Less motion** gives one stationary picture. **Show me** remains available where the board provides it. Word choices, payments, patterns and directions wait for a request. The chapel readings keep their own pacing.

## How to check it

Use a fresh test garden. The game remembers a fully seen example or a completed action in that garden's own world facts. A stray tap before the end dismisses the example for this visit. Previously completed activities skip the automatic lesson.

1. Let the hand appear. Tap the indicated piece while the hand is over it. One tap should be enough to select the real piece. Check **Pause** and **Finish later** during the example.
2. Finish the board and open a different board using the same movement. Confirm it stays quiet. Try **Show me** on a counting board with the first hole already full.
3. Open the piano. Let the guide run, then reopen it. Check that the example played no notes and made no progress toward Saturday music. Slide for real and listen. Try a second test garden.
4. Repeat with **Less motion** and the largest text size. Check hand positions on a physical tablet, particularly the low row of pegs and the smaller piano keys.

The automated suite includes 21 checks in `tests/gesture_guide.gd`. A separate pass resolved 868 examples across both learning levels and text settings, including requested hints. The input pass exercised 720 two-point routes. The layout checks covered 1280 × 720 and 960 × 720. Browser testing used simulated touch. These checks cover starting layouts and representative interactions. Half-finished activities can have other arrangements.
