# The painted Easter moments, reviewed by the lead (27 December, UTC)

Astra's four paintings (`codex/easter-paintings`, `5e0868a`) on the Easter prototype
(`claude/resurrection-garden`, `55d3acb`). Everything stays in the preview tool on those
branches. **Nothing of Easter is in `main` or in the live game.**

## Since then: mended, and the ending is chosen

`claude/resurrection-garden` now holds the paintings and the answers to this page (`07df6ee`; its
session reports 9,460 checks, 0 failures). The lead ran its 143 Easter checks and Astra's painting
check again, all clean, and looked at the changed scenes.

![The second ending: after the painting only the women's faces; after the angel only the women and the open door](easter-review/the-other-ending.jpg)

- **Done:** the clothes and ages follow the paintings, veils, boots and sleeves are mended, Mary
  Magdalene stands right in the news, the dawn is blue, Friday's lamp is by the door.
- **Decided by the owner on 27 December: the second ending**, for the meeting and for the news.
  Jesus is never gone from an open path, and the angel does not turn back into a light. It is
  the default now; the first timing stays in the preview to compare. **Done** in
  `4e4e4a1` (9,466 checks there, 0 failures; the lead ran its 149 Easter checks with the storybook
  cast as well). Play it with `godot --path . res://tools/easter_preview.tscn -- --painted --play=sunday_meeting`;
  `--first-ending` plays the first timing.
- Mended with it: both women stand side by side in the news, and at 4:3 the child is seen as the meeting begins.

What follows is the review as it was written, before these changes.

## What works

- **The four paintings belong together.** The same two faces, plum and ivory wraps, one tomb,
  the door left of the stone and Joseph on the right, as in the 3D garden.
- **They change nothing underneath.** One drawing layer on the story's own clock. Pause, Carry
  on and Go on answer, the free walks and the empty tomb stay the child's, and the picture is
  let go afterwards. Astra's own check passes here too (1024 × 768, simulated taps, software renderer).
- **The burial and the dawn** go in and out without a break.

## What to settle around Jesus and the angel

![The meeting: before, during and after the painting](easter-review/the-meeting.jpg)

**1. Jesus is there, and then the path is empty.** Up to second 29 the picture stays with the
women's faces, and it reads well: we see them see him. The painting shows him. At 46 seconds
the wide view comes back, and they kneel before nobody. For a child he has vanished.
*Suggested:* he appears in the painting only. It stays until they rise (about second 60), and
the last view is close on the two faces, never on the open path.

![The angel: light, painting, light again. Joseph on the right](easter-review/the-angel-and-joseph.jpg)

**2. The angel is a light, then a person, then a light again.** The light coming down and the
stone rolling away work before the painting. After it the light looks like a different being.
*Suggested:* after the painting the camera goes low, to the women and the open door, with the
top of the stone out of the picture.

Both need no 3D figure. If you want one later, the places are ready
(`story.take_part("risen_jesus", figure)`, `"angel"`), but it would have to live up to the
paintings: the game's round heads and button eyes would not.

## What the 3D people need to match

![A slit in the veils, boots through the robes, and Joseph](easter-review/robes.jpg)

- **Colours.** Mary Magdalene is lilac in 3D and deep plum in the paintings. The other Mary is
  sky blue and young in 3D, indigo and grey-haired in the paintings. Joseph wears tan in 3D
  and a rust robe with a brown cloak in the painting.
- **Faults to mend:** a slit down the back of both veils, boots coming through the robes while
  walking, and arms coming through the mantles at the shoulder.
- **The news:** Mary Magdalene stands left in 3D and right in the painting.
- **Before dawn** is lilac in 3D and deep blue with a star in the painting. The 3D should go bluer and darker.
- **Friday's lamp** is inside the tomb in 3D and outside by the door in the painting.

## For the Scripture reviewer, besides the ten questions

11. The risen Jesus's hands and feet are painted without the marks of the nails (Luke 24:39-40,
    John 20:27). Matthew does not mention them here. Leave them out for small children, or show them gently?
12. The angel is a young man in white, without wings (Matthew 28:3, Mark 16:5). Right for this telling?

## Before it could ever ship

The four pictures load when their scene opens, and the garden goes on being drawn behind them.
Both are easy to improve, and both need a real tablet to judge. Nobody has seen this on one yet.
