# Learning Orchard: handoff

For the lead, the Parent Academy (7) and Astra. Branch `claude/learning-orchard`, from `main` at `3b522e8`. Start with [the design](LEARNING_ORCHARD.md) or the [answers on a made-up garden](CURRICULUM_ANSWERS.md).

> **On `main` since 25 December.** Of the list for the lead, 2, 3 and 4 are done: Reaching is on the map, a finished note says its level and whether it was practice, and all nine boards that hand a piece back note a correction. Still open: 5 (special mornings for practice) and an optional `skills` list on a planned thing (6).

**What is there.** The catalog, the judgement, a planner, a checker and an inventory, with tests. No screen uses it yet. It changes no job, day, gate, save or existing script. The only existing files touched are `tests/test_runner.gd` (one test) and `HANDOFF.md` (a pointer).

**What isn't.** No page uses it, and nothing was tried on a tablet. Nothing is merged.

- **With the Academy** (`claude/parent-academy` at `aa88e9a`), in a scratch copy: its registry took all 225 lessons, search by skill and by Bible chapter worked, its `evidence` took the judgement, and both sets of tests passed together (788 checks).
- **With the lead's branch** (`claude/nifty-brown-a73kyb` at `86ef542`, contract version 2), in a scratch copy with `oldest` turned on: practice written by `ActivityRunner.practised` was read back from a saved garden, a made-up lesson with an `"oldest"` block and a step for the oldest only was mapped at all three levels. The whole suite passed there: 7,302 checks, 0 failures (6,880 on this branch alone).

**Try it**

```bash
godot --headless --path . res://tools/ask_curriculum.tscn
```

```bash
godot --headless --path . res://tools/check_curriculum.tscn
```

## For the lead

1. **`MIN_CHECKS`** is left as it was on `main`, as you asked. The new test is `test_curriculum`. The only files we both touch are `HANDOFF.md` and `tests/test_runner.gd`.
2. **When Reaching arrives:** set `"in_game": true` for `oldest` in `content/curriculum/subjects.json`, run the check, and add rules for new boards to `boards.json`. Until then new boards show as notes and break nothing.
3. **The record** fits: pass `LearningRecord.read(facts)` to `Learner.read`. It gives times, alone, level and days. From `Observations` the reader also takes `self_correction`, because the record rightly doesn't keep it and without it no board that hands pieces back could ever show anything. One request: write the finished note with `{"practice": practising, "level": _level}`. Practice opens the usual board even on a morning when the village has another (eggs are shared on day 176), and today the notes can't tell the two apart. Until then such mornings count only for what both boards ask.
4. **Four boards that forget a returned piece** ([gap 1](CURRICULUM_GAPS.md#1-four-boards-forget-that-a-piece-came-back)): the smallest change that frees the most. Add the boards to `notes_put_backs` when it is done.
5. **`practise()`** opens the board of an ordinary day. A repeated job's special mornings aren't offered for practice.
6. **Plans** aren't stored or edited here. `Lessons.gather` suggests, and `for_papers` gives the Academy's shape. If a thing in the plan could keep an optional `skills` list, a family's own lesson could sit on the map.
7. **Removing or renaming** an activity that the map links fails its check. Adding never does.

**Two places where I read the contract more strictly.** For a lesson its rules are used as written. For a skill, alone counts only when the board could show it, and "applied" needs another board or place as well as another lesson. If you'd rather have the plain rules for both, it is one function each: `_doubt` and the contexts in `_mark`.

## For the Parent Academy

1. `CurriculumRegistry.use(Curriculum.open())` works as it is. It also fills `needs`, which you left empty. Call `use(null)` when the Academy closes, so the map is freed.
2. `Learner.new(map)` has `for_child(facts, observations, record)` for your `evidence`.
3. You have six subjects and the orchard has eleven. I left your `subjects` alone and sent mine as `subject_ids`. Somebody should choose one list. I suggest the eleven, grouped on the page if that is easier to read.
4. Your `skills` are words. Keep `skill_ids` for anything that is saved or compared.
5. Please show minutes as estimates. No lesson has ever been timed.
6. Show `known: false` as "finished, and how isn't known", never as help or as alone.

## Decisions for Astra and the owner

1. **The child's orchard.** Does a child see it at all? I suggest it grows from things done, and that a child never sees bare branches, locks, levels or states.
2. **Names of the states:** Met it, Tried it, Did it with help, Did it alone, Came back to it, Used it somewhere else.
3. **Where a milestone goes.** Contract and roadmap speak of ribbons for a finished unit. I suggest none for a skill: "did it alone" is one good day.
4. **Noting that words were heard** ([gap 3](CURRICULUM_GAPS.md#3-the-garden-cant-tell-reading-from-listening)). It would let the garden recognise reading. It is also one more thing kept about a child.
5. **Theological review** of the themes, the grouping of passages and the eight suggestions in `scripture.json`. New presentations stay paused.
6. **What comes first** after the lead's third level. I suggest adding within 20, letter pairs everywhere, and a sentence of the child's own.
