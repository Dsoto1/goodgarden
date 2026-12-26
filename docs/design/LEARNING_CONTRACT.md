# Learning contract

What the Learning Orchard (6), the Parent Academy (7) and the game (lead) agree on. Version 4, 26 December 2026 (a level for each subject; things of the family's own that name a skill; a note from home once the letter is read; units in copies of the gardens). The record, the plan's place, practice and the letter's line are built (`scripts/learning/`, checks in `tests/learning.gd`). The lead keeps this page. Ask for a change here before building around it.

## One of each

| What | Owner | Where it lives | Others |
|---|---|---|---|
| **Catalog**: subjects, skills, lessons, prerequisites, where and when | 6 | `content/curriculum/*.json`, read by `scripts/learning/curriculum.gd` when a page asks. Never at startup | read |
| **Record**: what this child has done | lead | fact `learning.record` in the child's garden, written only by `ActivityRunner` | read, through `LearningRecord` |
| **Plan**: what a parent planned for this child | 7 says what is in it (`scripts/academy/child_plan.gd`), lead keeps it | fact `learning.plan` in the child's garden, only through `LearningPlan` | the letter reads it |
| **Family papers**: units, kept weeks, favourites, learning days | 7 | device setting `learning_family`, only through `LearningPlan` | – |
| **Judgement**: encountered, assisted, independent … | 6 | worked out from the record each time, never stored | 7 shows it |
| **Screens** behind the grown-ups' door | 7 | `scripts/ui/academy/` | – |

There is no second store of progress. A screen that needs something missing asks the lead for it.

**No new save format, and no files beside the gardens.** Both facts travel with the garden like every other fact. So autosave, backup, restore and separate siblings already work. A copy of the gardens carries the family papers beside them, with a checksum of their own. An older game passes over them, and an older copy has none. An older garden has neither fact, and that is a valid empty state.

## Names that never change

- **Child** = the open garden. `Family.me()` changes when a garden is restored, so never store it in a plan or a record. A page may read a sibling with `SaveService.garden_data(slot)`. It may only write to the garden that is open.
- **Lesson** = the activity's id as it is today (`share_apples`). Anything that is not an activity has a kind in front: `book.`, `room.`, `find.`, `offline.`.
- **Skill** = `subject.branch.step`, lower case, for example `math.count.to_20`. A label may change, an id may not. A retired id stays in the catalog with `"now": "<new id>"`.
- **Level** = `younger` (First steps, about 5–6), `older` (Growing, 7–8), `oldest` (Reaching, 9–10). These are the stored words. A step or a lesson adds an `"oldest"` block beside its `"older"` one, laid on top of it; `"levels": ["oldest"]` on a step keeps it to those levels. A lesson without its own version for a level gives the nearest one below. The parents choose one level for each child's garden, and may choose another for one subject. That choice is `placement` in the child's plan, by the parents' six shelves (`Curriculum.SHELVES`: `{"math": "older"}`), so there is still one store of everything. Ask `LearningRecord.level_of(lesson)` for the level a lesson is laid out at, on every page and for the village's own jobs. `level_for(subject)` answers for a subject, `level_for()` for the garden.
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
- **Words heard** (the owner's yes, 25 December): the finished note in `Observations` may carry `"heard"`, true or false: did the voice read out any words the child was asked to read. Only where a board names such words in `words_to_read()`. Never which words, never for stories or prayers. `LearningRecord` doesn't keep it, so it goes when old notes are trimmed.
- Bible stories, prayers and reflections stop at *encountered* and how they met it (listened, read together, read alone), and only where the game knows.
- Say "3 of the 7 counting lessons", for a set a parent can open and see. No percentages, no word "mastered".

## The plan (7 fills it, lead keeps it)

Version 1 of this page had a small plan of its own. The Parent Academy's plan is better: own activities, materials, repeats, learning days. So there is one plan, that one, and it lives in the garden.

```
LearningPlan.papers(child) -> Dictionary         a copy of the plan, {} when there is none
LearningPlan.keep(child, papers) -> bool         written at once; false when it could not be
LearningPlan.family() / keep_family(papers)      what the children share
LearningPlan.today()                             the family's date, "2026-12-28"
```

- `child` is `Family.identity`. A garden begun anew has another one, so it never shows an old plan.
- **A garden that is closed is never written to.** Its plan waits on the device (`learning_waiting`) and moves in when that garden opens. What the child finished in the meantime stays finished. A backup made before then has it too. A page notices none of this.
- In the garden the plan is one piece of text, without empty words, because it is written with every autosave. A year of lessons at home (900) is about 130 KB and adds 3 to 4 ms to a save on the test machine. Keep it below 1,000 things, and don't put anything in it that the catalog knows.
- The game reads these fields of a thing in the plan, so their names and meaning are fixed: `id`, `lesson`, `title`, `words`, `date`, `order`, `state` (planned, done, skipped), `how` (planned, suggested, guided), `unit`, `level`; and `mode` and `placement` of the plan. It writes `state`, `done_on` and `by` (`child`). A parent's own tick has `by` `parent`.
- A thing of the family's own may carry `skills`, up to eight ids of the catalog it was planned for. Once a parent says it is done, `Learner.add_home(items)` puts it beside what the garden saw, as something from home. It never counts as finished in the game.
- **What the child is told** (`LearningPlan.offer(day, free)` for the letter, `news(day, free)` for the note in the corner): one thing at a time. First what stands on today, in the parent's order. Without one, what still stands on an earlier date, oldest first, and nothing says so. Never the open list. Ideas (`suggested`) only in Guided Garden and Homeschool. What a parent planned comes in Village Life too: they asked for it.
  - The morning letter brings one, and says the same when it is read again, as long as that thing is still ahead.
  - After the letter, or on a day without one, a small note from home brings what was planned or moved to today since. If more was planned for today all along, the next one follows when the last is done and the day's own work is over (`free`). Something without a lesson ("Come and bake with me") has been said once it was opened, and holds nothing up.
  - What still stands from an earlier day comes only with a letter, one a morning.
  - The game notes what was told in `learning.offer`. `LearningPlan.told_today(facts)` reads it for a grown-up's page. An older garden's `[day, id]` is understood.
- **What the child finishes**, in the village or as practice, ticks one thing: today's, else an older one, else one on the open list. Next week's stays. So read the plan again after a lesson.
- A planned lesson is an offer. Nothing is late, nothing counts missed days, nothing in the village waits for it.

## Practice and the letter (lead)

- `ActivityRunner.practise(lesson, level := "")` opens the same board from any page. It writes the record, and nothing else: no job done, no gift, no journal page, no quest step, no village effect.
- The morning letter carries at most one planned thing, as a line with a picture below the day's own letter, in the parent's words if they wrote some. The note from home (`InvitationCard.show_note`) is the same line on a card of its own, behind a small heart in the corner. Something of the family's own has no button. The child can open it, leave it or come back. Skipping needs no word. Nothing shows while a letter waits, in a neighbour's room, or once the stars are out.
- Doing it twice changes `times`, never a keepsake.
- 7 shows a preview with `InvitationCard.show_preview(invitation_id, item)`. Looking changes nothing. 7 does not deliver.
- A board on another page, with parent and child together, says so when it is finished: `ActivityRunner.practised(lesson, helped, level) -> bool`. It writes the same record. Only for the child whose garden is open; looking at a lesson alone writes nothing. The tablet is in the child's hands then, so a page for the child comes next, and only the family's gate leads back to the grown-ups' pages (`hand_back.gd`).
- Practice needs an open garden. `practise()` answers `false` on the title page, and while another board is open. Close the page first, then open the lesson. `ActivityRunner.practice_finished(def, completed)` tells when it is over.

## Room for Astra

6 keeps an optional `"art"` name for each skill and branch, 7 keeps its colours, letters and boxes in one file (`scripts/ui/academy/look.gd`): plain since 26 December, by the owner's decision, so no art goes there. No final art, ribbons or ceremonies yet. The lead sends one signal, `ActivityRunner.unit_finished(unit_id)`, once for each unit, for the ribbon scene that Astra will design.

## Checks before it goes in

An old garden, a new garden, two siblings: plan, close at once, open, back up, restore, change the day. A lesson done twice on one real day. A plan with a lesson that no longer exists. No catalog read before a grown-up is on the page with the Academy's button, and nothing running during play in the village.
