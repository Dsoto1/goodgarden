# The parent journal

For lead review, 29 December. Game code `029fa2b` on `codex/parent-storybook` from `2a67bb8`. These are Godot captures of fictional families in temporary gardens. The two pictures below show the same child on the same garden day.

| Before | Overview with the child's own season |
|---|---|
| ![Earlier Overview with plain rows](parent-storybook/before.jpg) | ![Anna's winter garden, three meters and her schedule](parent-storybook/overview.jpg) |

## What has my child done?

In **Pause → For grown-ups**, choose a child at the top left. The picture follows that child's season and chapter. Under it, the three large areas are buttons. You can open them on **Overview** and **Progress**.

| Tap | What fills the bar | What opens |
|---|---|---|
| Sun · gold | Current story day out of the last garden day | This chapter and the next, with day ranges |
| Seedling · teal | Distinct activities finished at least once, excluding quiet moments | Completed work, with a way back to this child |
| Map · blue | Reachable regions visited on the world map | [Visited and still to visit](parent-storybook/regions.jpg) |

Tap the sun or map again to close it. The separate purple bar under **Today** fills as planned work is marked done. It leaves out skipped work and disappears on an empty day. The date here is the family's calendar date. **Try a day** and **Preview Learning Orchard** use a sample garden with its own progress.

## From one subject to a specific skill

![Progress for the same child with a picture and a count beside each subject](parent-storybook/progress.jpg)

In this example Anna explored 25 of the 42 available math skills. She demonstrated 14 independently (solid teal) and encountered or practiced 11 others (striped gold). The remaining 17 are the unfilled part. The 91 new lessons are separate. A skill may turn up in several lessons and a lesson may draw on several skills.

Tap **Math → Number** to see the steps. Each skill has a written description of the evidence. Future topics stay available for family assignments and are left out of the totals until they have work in the game. Bible stories have their own record of stories heard. There is no grade for faith or comparison between children.

| Math | Number |
|---|---|
| ![Skill groups in Math with matching bars](parent-storybook/math.jpg) | ![Number skills with individual marks and labels](parent-storybook/number.jpg) |

[Large print in portrait](parent-storybook/portrait.jpg) · [Large print in landscape](parent-storybook/large.jpg) · [A new garden in spring](parent-storybook/spring.jpg)

## Integration

- The same six sections, planner, parent gate and save format remain. The overview and progress summary share `journey_meters()` in `scripts/ui/academy/academy_page.gd`. Counts read the selected child, including a sibling whose garden is closed.
- The seasonal scene, orchard trees, bluebird and stamps use existing art. The fills and binding are static Godot controls. No new animation loop, shader, material, save migration or gameplay asset. The review images are in a folder with `.gdignore`.
- On a physical tablet, still check the large print controls with a long name, switch gardens, tick and undo an assignment, and open a subject. Verify that a finger can scroll without opening a card. Check VoiceOver in Safari separately.

## Testing

Run after the normal Godot 4.3 import. Use a fresh user directory for each run. The walk creates sample records, goes directly into the parent pages, sends screen touches, checks horizontal fit and saves pictures.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 1024x768 --audio-driver Dummy res://tools/parent_walk.tscn -- --out=/tmp/parent
XDG_DATA_HOME="$(mktemp -d)" godot --path . --fixed-fps 30 --resolution 768x1024 --audio-driver Dummy res://tools/parent_walk.tscn -- --out=/tmp/parent-large --large
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . res://tools/validate_content.tscn
XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

**Observed on Linux with Godot 4.3, using simulated screen touches and Mesa software rendering**

- Parent walk passed at 1024×768 and 1280×720 with normal text, and at 1280×720 and 768×1024 with 1.6× text. It checks the tap targets, opens and closes both detail lists, returns from completed work, drills into Math and Number and checks horizontal fit.
- The separate `tools/picture_walk.tscn` run passed at 1024×768 with a disposable save. It opens the pages from play and checks that a later sample day leaves the child's Saturday and work intact.
- The parent group passed 874 checks. That includes 20 new checks for the skill fills, today's assignments, sibling changes and the new paths through the three meters. Content validation found zero problems across 225 activities, 253 day entries and 10 dialogues.
- Full suite on `029fa2b` passed 10,040 checks plus the count guard (10,041 total, zero failures, exit 0). The log contains dummy renderer, scene tree and shutdown diagnostics along with the deliberate save error cases. No GDScript errors appeared. Keep the count floor at 10,040 when testing this branch alone and reconcile it against the combined run at integration.
- These are desktop checks. Physical touch latency, browser rendering and screen readers still need a device pass. The preview ran without the Linux speech service.
