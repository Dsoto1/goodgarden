# Learning contract

What the Learning Orchard (6), the Parent Academy (7) and the game (lead) agree on. Version 1, 25 December 2026. The lead keeps this page. Ask for a change here before building around it.

## One of each

| What | Owner | Where it lives | Others |
|---|---|---|---|
| **Catalog**: subjects, skills, lessons, prerequisites, where and when | 6 | `content/curriculum/*.json`, read by `scripts/learning/curriculum.gd` when a page asks. Never at startup | read |
| **Record**: what this child has done | lead | fact `learning.record` in the child's garden, written only by `ActivityRunner` | read, through `LearningRecord` |
| **Plan**: units and planned lessons for this child | lead | fact `learning.plan` in the child's garden, changed only through `LearningPlan` | 7 calls it |
| **Family units**: named sets to use again for another child | lead | device setting `learning_units` | 7 calls it |
| **Judgement**: encountered, assisted, independent … | 6 | worked out from the record each time, never stored | 7 shows it |
| **Screens** behind the grown-ups' door | 7 | `scripts/ui/academy/` | – |

There is no second store of progress. A screen that needs something missing asks the lead for it.

**No new save format.** Both facts travel with the garden like every other fact. So autosave, backup, restore and separate siblings already work. An older garden has neither fact, and that is a valid empty state.

## Names that never change

- **Child** = the open garden. `Family.me()` changes when a garden is restored, so never store it in a plan or a record. A page may read a sibling with `SaveService.garden_data(slot)`. It may only write to the garden that is open.
- **Lesson** = the activity's id as it is today (`share_apples`). Anything that is not an activity has a kind in front: `book.`, `room.`, `find.`, `offline.`.
- **Skill** = `subject.branch.step`, lower case, for example `math.count.to_20`. A label may change, an id may not. A retired id stays in the catalog with `"now": "<new id>"`.
- **Level** = `younger` (First steps, about 5–6), `older` (Growing, 7–8), `oldest` (Reaching, 9–10). These are the stored words. The lead is adding `oldest`. A lesson without its own version for a level gives the nearest one below. The level stays one choice of the parents for each child. A level for each subject may come later as `learning.levels`: read it with `LearningRecord.level_for(subject)`, which gives the one level today.
- **Game day** = whole number, `Days.current_day`. **Real date** = text, `2026-12-28`, on the family's own clock. The record uses game days only. The plan uses real dates only. Never turn one into the other.

## The record (lead)

`LearningRecord.of(lesson)` gives:

```
{ "times": 3,          finished, in the village or as practice
  "alone": 2,          finished without asking to be shown
  "level": "older",    highest level finished alone, "" if none
  "first": 12, "last": 40, "days": 3,    game days
  "known": true }      false: an older garden, only times and last are real
```

`LearningRecord.all()` gives every lesson, and `LearningRecord.read(world_facts)` does the same for a sibling's saved garden. Still not kept, on purpose: mistakes, clock times, how long it took, how often a prayer or story was "good".

Judgement (6) from that, with plain rules:

- **encountered** `first` exists · **attempted** started, not finished (from `Observations`) · **assisted** finished, never alone · **independent** `alone` ≥ 1
- **reviewed** finished on two or more days · **applied** independent in two or more different lessons with the same skill
- **unknown** when `known` is false. Say so. Never round it up.
- Bible stories, prayers and reflections stop at *encountered* and how they met it (listened, read together, read alone), and only where the game knows.
- Say "3 of the 7 counting lessons", for a set a parent can open and see. No percentages, no word "mastered".

## The plan (lead stores, 7 shows)

```
LearningPlan.items() -> Array        in the parent's order
  { "id": "p12", "lesson": "share_apples", "unit": "u3", "date": "2026-12-28" or "",
    "state": "planned" | "done" | "skipped", "by": "child" | "parent" or "", "done_on": "", "note": "" }
LearningPlan.add(lesson, date := "", unit := "") -> id
LearningPlan.move(id, date)   reorder(id, index)   skip(id)   again(id)   remove(id)
LearningPlan.mark_offline(id, date, note)          recorded as the parent's words, never as evidence
LearningPlan.units() -> [{ "id": "u3", "name": "Bread week", "lessons": [...] }]
LearningPlan.save_unit(name, lessons) -> id        copy_unit(id)  remove_unit(id)
LearningPlan.next_for_letter(date) -> item or {}   the first planned lesson due by that date
```

- A planned lesson is an offer. Nothing is late, nothing counts missed days, nothing in the village waits for it.
- Until these arrive on `main`, 7 builds against a stand-in with the same names in `tests/`, labelled as a fixture.

## Practice and the letter (lead)

- `ActivityRunner.practise(lesson, level := "")` opens the same board from any page. It writes the record, and nothing else: no job done, no gift, no journal page, no quest step, no village effect.
- The morning letter carries at most one planned lesson, as a line with a picture below the day's own letter. The child can open it, leave it or come back. Skipping needs no word. On a day without a letter there is none for the lesson either; it waits.
- Doing the lesson in the village on the same day also fulfils the plan. Doing it twice changes `times`, never the plan or a keepsake.
- 7 shows a preview of that letter with `InvitationCard` given the item. It does not deliver.

## Room for Astra

6 keeps an optional `"art"` name for each skill and branch, 7 keeps its colours, frames and headings in one file (`academy_look.gd`) with today's stationery. No final art, ribbons or ceremonies yet. The lead sends one signal, `ActivityRunner.unit_finished(unit_id)`, once for each unit, for the ribbon scene that Astra will design.

## Checks before it goes in

An old garden, a new garden, two siblings: plan, close at once, open, back up, restore, change the day. A lesson done twice on one real day. A plan with a lesson that no longer exists. No catalog read before a page asks for it, and nothing running during play in the village.
