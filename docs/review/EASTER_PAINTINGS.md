# Four moments in the Resurrection Garden

Illustration review for the [19-scene storyboard](EASTER_STORYBOARD.md) at 55d3acb. These are optional stills in the development preview. Scripture and family review remain open.

```sh
godot --path . res://tools/easter_preview.tscn -- --painted --play
godot --path . res://tools/easter_preview.tscn -- --painted --play=sunday_meeting --still
godot --path . res://tools/easter_preview.tscn -- --painted --check-paintings
```

Pause to linger. Go on skips to the following scene. P toggles the developer panel. Omit `--painted` to compare the original staging. Add `--first-ending` for the first timing, with the meeting at 29–46 seconds; the owner chose [the longer one](EASTER_PROTOTYPE.md#the-chosen-ending) on 27 December 2026.

## Good Friday · Matthew 27:57–61

![Joseph closing the tomb while the women sit nearby](easter-paintings/friday_burial.jpg)

At 23.5–30 seconds in the burial scene, Joseph's hands are still on the stone. The lamp and the two seated women carry the eye into the quiet of Saturday. Leave the waiting and the unopened lily in the garden.

## Before dawn · Matthew 28:1

![The women walking together at dawn](easter-paintings/sunday_predawn.jpg)

At 14–23 seconds, the lamplight falls on the same plum wrap and ivory veil. The jar is an artistic reference to the spices in Mark 16:1. Return to the path before the child takes control.

## The news · Matthew 28:5–7

![The angel seated on the stone beside the open tomb](easter-paintings/sunday_news.jpg)

At 10.5–19 seconds the angel gestures towards the opening. Let the child see the stone move in 3D before this and explore the chamber afterwards.

## On the path · Matthew 28:8–10

![The women kneeling before the risen Jesus](easter-paintings/sunday_meeting.jpg)

At 29–60 seconds, until they rise, the women kneel and look up. Jesus meets their eyes in daylight. His feet are on the path. The garden beyond is still visible. This painting does not fill the 3D casting slots before or after the close-up.

## Editorial choices for discussion

- Show the stone moving while the women approach as a staging choice. Keep the leaves trembling gently. If narration is approved, name the earthquake in Matthew 28:2. Avoid camera shake.
- Keep the Friday stone distinct from the next day's official seal. The guards are omitted in this short telling. The one distant cross and Joseph are the focus of their scenes, without implying nobody else was present.
- Cite John 20:5–7 if showing the separate face cloth. Keep the chapel cloth change in the village as a local custom.
- The women's colours, ages and faces are visual continuity choices. No spoken lines or new Scripture quotations. Review any future CSB text separately.
- Offer one sitting or a return on another day, with no calendar deadline or reward tied to belief.

## Tablet review

[Portrait capture](easter-paintings/portrait.jpg) · All four landscape captures above are from the 1024 × 768 viewport. The whole painting stays visible in portrait with extra space above and below.

Godot 4.3 on Linux, software OpenGL. The separate graphical check uses simulated screen taps on Pause, Carry on and Go on. It advances the story clock to the four cues, verifies fit and release, skips into the free walk and checks the empty tomb. It disables 3D rendering during the check only. Landscape at 1024 × 768 and 1280 × 720 passed, as did 768 × 1024 portrait with reduced motion and low scenery. This is a layout and input check, not a device frame-rate measurement.

The four 1536 × 864 WebPs total about 1.17 MiB. One texture is held by the picture control at a time (about 5.1 MiB decoded RGBA). It loads on scene entry and releases at the end of the cue or on leaving. No new shaders or 3D materials. Keep these under the excluded tools folder until review. Before shipping, check scene-entry decode time and face size on an actual tablet, especially in portrait.
