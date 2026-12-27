# The Easter prototype: Good Friday to Resurrection morning

Playable from beginning to end in the [Garden of the Resurrection](RESURRECTION_GARDEN.md),
on branch `claude/resurrection-garden`. The [storyboard](EASTER_STORYBOARD.md) says what
each scene holds, what is Bible and what is ours, and what the reviewers have to decide.

**It is off, and nothing in the game can start it.** Only the preview tool makes it, and
`tools/` is left out of every build. `world.gd`, ordinary play and saves are not touched.
There are no quotations, no narration and no new music in it. Astra's four
[painted moments](EASTER_PAINTINGS.md) can be switched on in the preview, and are off otherwise.

## Try it

```bash
godot --path . res://tools/easter_preview.tscn
```

The preview has a save of its own. The panel on the left has:

- **The whole story**: from Good Friday on. The child walks by touch in the free scenes.
- **Walkthrough, hands off**: the same, and the child is led through the free scenes too.
- **Pause / resume, Skip, Stop.** Skip goes to the next scene. Stop gives the garden back as it was.
- **Every scene by itself**, in any order.
- **Stay with the women**: another way to leave the news and the meeting (below).
- **Less motion**, **staging marks** (written labels over places kept free) and the picture quality.

Keys: P hides the panel, Space pauses, N goes on, M shows the marks. To start at once, add
for example `-- --play=sunday_stone`, `--guided`, `--painted`, `--stay`,
`--still` or `--quality=low`.

The bar at the top is what a child would see: the day, the time, the reference, Pause and
Go on. In the free scenes the next scene waits until they press Go on, or, on the way up,
until they have arrived.

The whole story takes just under ten minutes hands off.

## Pictures

All rendered by the game itself.

| | |
|---|---|
| ![](easter-prototype/01-quiet-village.jpg) 1. A quiet village | ![](easter-prototype/02-far-cross.jpg) 2. The cross, far away |
| ![](easter-prototype/03-olive-grove.jpg) 3. The olive grove, with family | ![](easter-prototype/04-burial.jpg) 4. The burial |
| ![](easter-prototype/05-night-comes.jpg) 5. The garden closes | ![](easter-prototype/06-saturday.jpg) 6. Saturday, dew and buds |
| ![](easter-prototype/07-waiting.jpg) 7. A lily to water | ![](easter-prototype/08-made-ready.jpg) 8. Things made ready |
| ![](easter-prototype/09-before-the-sun.jpg) 9. Before the sun | ![](easter-prototype/10-on-the-way.jpg) 10. Up through the olive trees |
| ![](easter-prototype/11a-light-comes.jpg) 11. The light comes to the stone | ![](easter-prototype/11b-stone-rolls.jpg) The stone rolls back |
| ![](easter-prototype/12-the-news.jpg) 12. The news | ![](easter-prototype/13-first-sunlight.jpg) 13. The first sunlight on the ledge |
| ![](easter-prototype/14-empty-tomb.jpg) 14. The empty tomb | ![](easter-prototype/15a-they-stop.jpg) 15. They stop |
| ![](easter-prototype/15b-they-know-him.jpg) They know him | ![](easter-prototype/15c-they-kneel.jpg) They kneel at his feet |
| ![](easter-prototype/16-sun-is-up.jpg) 16. The sun is up | ![](easter-prototype/17-lilies-open.jpg) 17. The lilies open |
| ![](easter-prototype/18-home.jpg) 18. Home to the village | ![](easter-prototype/19-afterwards.jpg) 19. Afterwards |

**[A short recording](easter-prototype/walkthrough.mp4)**: excerpts from every scene, at their
true speed, without sound, with the four paintings on. The meeting is nearly whole.

## The meeting with the risen Jesus

The longest scene, 70 seconds. The women hurry down the path, slow, and stop. The picture
stays with their faces: startled, then sure. They kneel, stay there a long while, and rise.
Nothing else moves, and the child stands a few steps away, seeing it.

**In 3D Jesus is not shown, by a figure, a light or an outline.** Only Astra's painting shows
him. His place on the path is kept free.
A finished figure can be handed in, and appears there in that scene only:

```gdscript
story.take_part("risen_jesus", figure)
story.take_part("angel", figure)
```

The women kneel about a metre before him, turned to him. His model, his gestures and the
camera's picture of him still have to be directed.

## Two endings to compare

The lead's review of the paintings found two moments that break after them. The preview
can show both ways; **the first is the default**, as Astra set it.

```bash
godot --path . res://tools/easter_preview.tscn -- --painted --play=sunday_meeting
```

```bash
godot --path . res://tools/easter_preview.tscn -- --painted --stay --play=sunday_meeting
```

| | As first staged | `--stay`, stay with the women |
|---|---|---|
| **The meeting** | The painting goes at 46 seconds. The wide picture shows them kneeling before an empty path, as if he had vanished. | The painting stays until they rise, at 60 seconds. The scene ends close on their two faces, never on the empty path, and the eyes close before the sunrise. |
| | ![](easter-prototype/20a-meeting-as-staged.jpg) | ![](easter-prototype/20b-meeting-stay.jpg) |
| **The news** | After the painting the angel is a light again. | The picture is low, beside the women and the open door. The light is not seen again; only its glow lies on the rock. |
| | ![](easter-prototype/21a-news-as-staged.jpg) | ![](easter-prototype/21b-news-stay.jpg) |

[The second way as a recording](easter-prototype/other-endings.mp4). It works without the paintings too.

## For the story's director

| File in `scripts/world/resurrection/` | |
|---|---|
| `easter_scenes.gd` | The order, the lengths, and every word shown. |
| `easter_story.gd` | One function for each scene: light, people, camera and cues. `begin(id)`, `play_from(id)`, `pause()`, `resume()`, `skip()`, `stop()`, `take_part(role, figure)`. Signals `scene_changed`, `scene_over`, `paused_changed`, `stopped`. |
| `easter_people.gd` | Mary Magdalene, the other Mary and Joseph, from the game's own people. Walk, kneel, sit, bow, look, hands, feelings. |
| `easter_props.gd` | The far cross, the chapel yard's cross and table, lamps, jars, blanket, dew, the angel's light. |
| `easter_lilies.gd`, `easter_birds.gd` | Buds that open in three waves; birds that wake one by one. |
| `easter_bar.gd` | The bar at the top. |

Every scene sets up everything it needs, so each can be entered from anywhere, and the
story could be one sitting or three days. Nothing is remembered.

**The child causes nothing.** The stone, the morning and the lilies follow the story's
clock. A test goes through everything that answers to a finger in the garden.

Changed in the garden itself: nine more lights, `stone.roll_shut(seconds)` for the burial,
lilies as buds, and the closed end of the tomb's vault. The garden's own preview works as before.

## What it costs

Counted by the game itself at 960 × 600, two thirds into each scene (`-- --measure`).
These are counts, **not tablet times**.

| | High: draws | faces | Light: draws | faces |
|---|---|---|---|---|
| Scenes in the garden | 60–133 | 278k–513k | 45–99 | 147k–257k |
| 1. A quiet village | 803 | 915k | 444 | 398k |
| 18. Home to the village | 1168 | 1379k | 502 | 522k |

The garden is far lighter than the valley. **The view home over the village (18) is the
heaviest**, because it looks across the whole square: please watch that one on an older iPad.
If it is slow, a lower and nearer picture is one line.

The story adds about 300 nodes and 3 to 4 MB to the game, once, garden included. The garden is
shaped a few milliseconds at a time while the first village scene plays. Only starting straight
in a garden scene makes it all at once, behind closed eyes (0.4 to 0.8 seconds here).

## Checks

`tests/easter_story.gd`, 60 checks: each scene by itself, the last one first; one leading to
the next; pause and skip in the middle of the stone's way, both shut and open; the pause page;
what a finger can reach; the empty tomb and the seat; where the women kneel, and the picture on
a 4:3 tablet; both endings; shoes and sleeves under the robes; Less motion; the Light picture; and that stopping, the map, or going to the title
leaves the valley, the save and the garden as they were. The garden's own 83 checks still pass.

The whole suite passes on this code: 9,460 checks, no failures, and the content validator is
clean. `MIN_CHECKS` went from 9,316 (main `0a986f8`) to 9,459: add 143 to the others' (83 for
the garden, 60 for the story). Astra's own check of the paintings passes with both endings, and
in portrait with Less motion on Light.

## Placeholders, and still open

- **No real tablet has seen it.** Touch was simulated and pictures came from a software renderer.
- **Jesus and the angel are not made in 3D.** The angel is a soft white light without a face.
- The three Bible people wear robes over the game's ordinary bodies, in the colours of the
  paintings. Their faces and clothes are not final art.
- **There is no sound for the stone**, the trembling or the angel. The birds and bells are the game's.
- The twelve questions at the end of the storyboard: above all when the stone moves, the guards
  and the seal, and what words are shown.
- The names of days and times are in English only.
- When the lead puts it in the game: where the story starts from, and what is remembered of it.
