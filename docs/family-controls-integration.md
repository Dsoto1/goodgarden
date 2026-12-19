# Parent Garden learning and time controls: integration

Branch `claude/parent-garden-controls`. New files only; nothing shared was
edited. Codex wires them in. Main is not changed here; the four hooks below
are everything it needs.

| File | What it is |
| --- | --- |
| `scripts/ui/family_controls.gd` | `static func build(parent: VBoxContainer) -> void`: the two cards for the grown-ups' page |
| `scripts/family_controls/learning_paths.gd` | Interests and the 2–3 ideas: real work at the child's level, when it comes and where to find it |
| `scripts/family_controls/playtime_limit.gd` | The daily limit's storage and arithmetic (per child, per calendar day) |
| `scripts/family_controls/playtime_guard.gd` | `class_name PlaytimeGuard`: counts time, warns once, stops at a calm moment |
| `scripts/family_controls/stop_card.gd` | "That's all the playtime for today", which Back can't dismiss |
| `tests/family_controls.gd` | `static func run(suite)`: a coroutine, so await it |

## What a family sees

- **What your child enjoys.** Eight interests: counting and numbers, reading and
  writing, maps and directions, plants and animals, measuring and weighing,
  shapes and patterns, money and the market, cooking and making. Choosing any
  shows two or three real pieces of work from this garden. Each says when it
  comes (today's letter, a job spot waiting this week, any day, or the
  letter on a named later day in the next two weeks) and where (the place,
  the words on the spot, who asks for help, and "Travel there from the map"
  for places beyond the valley). What each one practises is read at the
  child's work level, so "comparing amounts (older: fractions)" shows
  "fractions" only to older children. Finished work drops out. Bible stories
  and prayers are never suggested as practice. Nothing changes the letters,
  the days or what unlocks: it only reads the day plan and the job spots.
- **Playtime.** A daily limit, off by default: Off, 20, 30, 45, 60 or 90
  minutes. Five minutes before the end (two minutes for a 20-minute limit) a
  caption says how much is left. Once time is up, the game waits until
  the child is walking about with nothing open: no work, Bible story, prayer,
  sitting quietly, conversation, card or fade in progress. Then it saves the
  garden and shows the stop card. **Rest now** goes to the title through
  Main's own save. **A grown-up can add time** opens the usual
  press-and-hold gate, then offers 10 or 20 more minutes for today. The
  grown-ups' page can also add time directly. Reopening the same garden on
  the same day brings the card back at the first calm moment.
- Each choice belongs to the open garden (`WorldState`):
  `family.controls.interests`, `family.controls.limit_minutes`,
  `family.controls.played_today` (`{date, seconds}`) and
  `family.controls.extra_today` (`{date, minutes}`). Siblings each keep their
  own, and they travel with saves and reloads. The date is the device's
  local calendar day. Nothing leaves the device.

## Integration steps

1. **Grown-ups' page.** In `scripts/ui/parent_panel.gd`, show the controls,
   for example in the Settings tab (or a new "Learning" tab):

   ```gdscript
   const FamilyControls := preload("res://scripts/ui/family_controls.gd")
   # in _settings_tab(), after the "Time" group:
   FamilyControls.build(_body)
   ```

   `build` refits the page itself when ideas change. Its Playtime card
   explains how it relates to the "Gentle rest reminder" in the existing
   Time group, so keep both on the same tab.

2. **Main hook: the guard.** In `Main._ready()`, after the layers exist:

   ```gdscript
   var guard := PlaytimeGuard.new()
   guard.name = "PlaytimeGuard"
   add_child(guard) # finds Main as its parent
   ```

   The guard uses `Main.world`, `show_caption`, `add_overlay` and
   `quit_to_title`, plus `SaveService.player_provider` to know a garden is
   open. It runs `PROCESS_MODE_ALWAYS` but counts nothing while paused, in a
   menu, during a fade or at the title.

3. **Main hook: one reminder at a time.** In `Main._process`, skip the gentle
   rest reminder when the limit's own warning would come at about the same
   moment:

   ```gdscript
   const Limit := preload("res://scripts/family_controls/playtime_limit.gd")
   # before showing the rest reminder card:
   if Limit.covers_rest_reminder(minutes):
       _rest_reminded = true
       return
   ```

   Without this hook nothing breaks: the guard waits behind the reminder
   card (a menu), and the child sees the reminder and then the limit's own
   warning.

4. **Main hook (optional): count to the second on the way out.** The guard
   writes counted time to the garden once a minute, and whenever a menu
   opens (leaving a garden always goes through one). To lose no seconds when
   the system closes the app, call `get_node("PlaytimeGuard").flush()` at the
   start of `_notification` for `NOTIFICATION_APPLICATION_PAUSED` and the
   web focus-out branch, before `SaveService.autosave()`.

5. **Tests.** In `tests/test_runner.gd`, add `test_family_controls` to the list
   and:

   ```gdscript
   func test_family_controls() -> void:
       await preload("res://tests/family_controls.gd").run(self)
   ```

   It uses its own throwaway garden files (`<suite save>.controls_fern` and
   `.controls_robin`) and a stand-in for Main, and puts back the save path,
   the player provider, the text scale and the date it borrows.

6. **Class cache.** `PlaytimeGuard` is a new `class_name`. Run
   `godot --headless --editor --quit --path .` once so the class cache knows
   it before the first headless test run.

## Checks done on this branch

Tested on 2d0c4e3 (origin/main) in Godot 4.3 headless, with software
rendering for the pictures.

- `tests/family_controls.gd` through a local runner: 86 checks, 0 failures.
  It covers both work levels for every interest, large text (1.6) and touch
  sizes, switching children, saving and reloading, damaged saved values,
  the guard holding off during work, stories, prayer and conversation,
  menus not counting, Back not dismissing the stop card, extensions and a
  new day.
- The full suite with step 5 wired in locally (then put back): 3785
  checks, 0 failures. The content validator reports 0 problems.
- Pictures in `docs/screenshots/family_controls_*.png`: the learning card
  and the playtime card at normal text (1024 × 768), the page at the
  largest text (1.6), and the stop card. Retake them with
  `tools/family_controls_shots.tscn`.
