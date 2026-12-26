# Parent Academy

A place for grown-ups inside the Parent Garden: a library of the lessons the game really has, a plan for the week, units, and a child's records. It serves a family that only wants to peek as well as one that teaches at home. The child goes on living in the village and never sees a checklist.

**Status:** on `main` since 25 December, following version 2 of the [learning contract](LEARNING_CONTRACT.md). It opens from **This week** in the Parent Garden, behind the same gate or PIN. A preview scene shows it with made-up children.

**Fixture and real parts.** The plan, the record, practice and the letter are the game's own, and the tests use them in two throwaway gardens. The preview and most page tests use a stand-in kept in memory (`tests/academy_stand_in.gd`), so they can't reach a family's gardens. What a lesson teaches comes from the [Learning Orchard's](LEARNING_ORCHARD.md) map; what the map leaves out is derived from the game.

![The week](../screenshots/academy_week.jpg)

## Try it

```bash
godot --path . res://tools/academy_preview.tscn
```

The preview opens a real Parent Garden page with the Academy mounted on it. It has three made-up children (Anna, Ben and Clara), a fixed date (Monday 14 September 2026) and the stand-in for their gardens. No real garden is read, and nothing is kept when it closes. With `-- --out=/some/folder` it takes a picture of every page, and `--text=1.6` does so in large letters.

The slice from the assignment, step by step:

1. **Parent Academy** → tap the name at the top right → **Ben**.
2. **Lessons** → **Math** → **Older**. Type a word and tap **Look**.
3. Tap a lesson: what it is, what it practises, what Ben has done with it.
4. **Add for today**, or **Plan it…** for another day, the open list or several children.
5. **Plan**: arrows reorder, tapping a line opens it, **Choose a day…** moves it.
6. **Units** → **Start from “Bread From Seed to Table”** → **Give it to…**
7. On a planned thing, **See the letter** → **See the letter as Ben would**.
8. Switch the child: it is another plan.

## Pictures

| | |
|---|---|
| ![Overview](../screenshots/academy_overview.jpg) | ![Library](../screenshots/academy_library.jpg) |
| ![A lesson](../screenshots/academy_lesson.jpg) | ![A planned thing](../screenshots/academy_item.jpg) |
| ![A unit](../screenshots/academy_unit.jpg) | ![For several children](../screenshots/academy_assign.jpg) |
| ![What the child sees](../screenshots/academy_child.jpg) | ![Choices](../screenshots/academy_choices.jpg) |

Simulated at 1024×768 and 1280×800 in a headless renderer. Nobody has tried it on an iPad yet.

## How it is built

```
scripts/academy/          no screens in here; each can be used and tested alone
  garden_link.gd          the one door to the garden's plan, record and practice
  curriculum_registry.gd  the one door to the lessons (adapter, no second curriculum)
  academy_family.gd       reads the children and their evidence; never writes
  academy_store.gd        reads values that may be damaged; writes nothing
  child_plan.gd           one child's plan, records, way of learning, subject levels
  family_papers.gd        what all share: units, kept weeks, favourites, learning days
  rest_days.gd            which real days a family learns on
  academy_dates.gd        real dates, apart from garden days
  morning_invitation.gd   what the letter will make of a plan, for a parent to see
  practice_session.gd     a lesson opened without touching a garden
  learning_report.gd      records as data and as a page to print
scripts/ui/academy/       the pages; academy_page.gd holds everything they share
```

One page is built at a time and thrown away when the next opens. The library makes six rows, never 225. The catalog is made when a parent first opens the Academy and is let go of when it closes. On the test machine the Orchard's map takes about 170 ms to open, the catalog 40 ms, and each child 30 to 60 ms; a search takes under 1 ms. An iPad will be slower, and nobody has measured it. Nothing runs during play.

## The rules it keeps

- Of a garden, only the plan is written, through `LearningPlan`. A lesson done together is remembered through `ActivityRunner.practised`. Everything else is read. The file of a closed garden is never touched.
- A real date is never turned into a garden day. A child can play three garden days on one Tuesday, or one over a week. Where both show, the page says “garden day 12”.
- Nothing is late, missed or behind. Unfinished work can move on, wait without a day, be swapped or skipped, and nobody tells the child that it was meant for another day.
- Finishing isn't mastering. Records say “finished twice”, “asked to be shown once”, “finished once without asking”. What an older garden didn't keep is said to be unknown.
- A Bible story has no level, no help count and no “needs practice”. Records say that it was chosen, and the passage. Nothing measures faith.
- Children are never put side by side. A page is about one child.
- Every operation is a tap on something at least 55 units high. Nothing needs dragging, hovering or a keyboard, apart from writing words.

## Three ways to learn

Set for each child under **Choices**. Switching changes one word in that child's plan; everything else stays.

| | What the parent gets | What the child gets |
|---|---|---|
| **Village Life** (default) | Library, plan and records if wanted | The game as it is, and what a parent planned; no mere ideas |
| **Guided Garden** | Also ideas from the subjects they chose | Village life, and at most one invitation |
| **Homeschool** | Also ideas, with units and days put together freely | Village life, and at most one invitation |

A parent can set a level for one subject, and choose another for one lesson. The subject's level counts everywhere from then on: for what is planned, for practice and for the village's own jobs. Everything else follows the garden's own level, which the Academy never changes. Settings in the Parent Garden name the subjects that stand apart.

## Contract: curriculum

*With the [Learning Orchard](LEARNING_ORCHARD.md).*

When `scripts/learning/curriculum.gd` is in the game, `curriculum_registry.gd` opens it by itself, asks `lessons()` and frees it when the Academy closes. No shape had to change. What the map leaves out (about, minutes, place, seasons, alone or together) is still read from the activity, the day plan and `learning_paths.gd`.

- **Subjects.** One list: the Orchard's eleven. The shelf's six buttons only group them. `SHELF` puts them together: spelling and writing stand with reading, science with nature, practical life, music and art under “Home and arts”. The eleven are a filter of their own, **School subject**.
- **Skills** are shown in words and never saved. `needs` appears as “Goes well after”.
- **Judgement.** `Learner.for_child(facts, observations, record)` is laid over what the garden shows. `reviewed` and `applied` have a sentence each, and `shows` appears as “Shown without help”.
- Three festival lessons (`harvest_home`, `harvest_thanks`, `spring_festival`) have no subject on the map and keep the derived one.
- Minutes are estimates by kind of board, and shown as “about”.

Another curriculum can be handed over with `CurriculumRegistry.use(source)`. `source.lessons()` returns dictionaries with an `id` (an activity id), and any of `title`, `about`, `subjects`, `subject_ids`, `strands`, `skills`, `needs`, `after`, `ages`, `levels`, `kinds`, `themes`, `seasons`, `minutes`, `together`. A value of the wrong type is left out. An id that isn't an activity in the game is refused and listed in `refused`, so a parent can never plan a lesson that doesn't exist.

## Contract: morning letter

The game chooses and delivers (`LearningPlan.next_for_letter`, `InvitationCard`). The Academy only shows what will come:

```gdscript
MorningInvitation.next(plan, date) -> item or {}   # the same rules, also for a closed garden
MorningInvitation.words(item) -> String            # the parent's words, or the letter's plain line
```

At most one line stands below the day's own letter: the first thing for today, else the oldest that still stands, without saying so. The open list is never offered, and ideas only come in Guided Garden and Homeschool. **See the letter as Anna would** opens the real letter with `show_preview`. The button that put words into the notes from home is gone, so nothing comes twice. The tests compare both choices for three ways of learning and six dates.

## Contract: practice

**Do it with Anna** opens the real work surface over the page. Nothing changes in the village: no job done, gift, star or journal page. When it is finished, `ActivityRunner.practised` remembers it, and the page reads the plan again, because the lesson may have been ticked. The button is only there for the child whose garden is open. **Only look at it myself** remembers nothing.

## Where it is kept

| What | Where | In a garden's backup |
|---|---|---|
| Plan, records, way of learning, priorities, subject levels | the child's garden, `LearningPlan.papers` / `keep` | yes |
| Units, kept weeks, favourites, learning days | the device, `LearningPlan.family` / `keep_family` | no |

A garden begun anew has another identity and never shows an old plan. Every value is checked when it is read, and papers from a newer version are never written over. The Academy writes no files, apart from a page a parent saves to print. A plan holds up to 1,000 things.

## What the contract still lacks

Nothing here stops the slice from running.

1. **Asking for more.** The letter offers one thing, and a child can't ask what else the day holds. `day_plan_card.gd` shows how that could look: a question, then up to three more. It is tested, and no child can reach it.
2. **Previewing for a closed garden.** `show_preview` takes the letter's own job from the garden that is open, so Ben's preview can show Anna's next job. Only the planned line is sure to be right.
3. **`next_for_letter` for a closed garden.** It reads the open one only, so `MorningInvitation.next` repeats its rules. A `child` argument would let me drop the copy.
4. **Units aren't in any backup.** They are the family's, not one child's.
5. **A thousand things** is about four a day for a school year. Clearing out old, finished ones is a decision for the family and isn't built.
6. **`academy_look.gd`.** The look is still in `academy_page.gd` and the frame in `academy_panel.gd`. I'd move it when Astra begins.

## What works and what doesn't yet

| Phase | Works | Not yet |
|---|---|---|
| 1 Academy | Overview, child switch, library, plan, units, records, choices, behind the Parent Garden's gate | |
| 2 Library | Words and 16 filters: subject, school subject, skill, strand, age, level, kind, book, chapter, theme, place, minutes, season, alone or together, seen or worth another visit or coming soon, favourites. Preview, evidence, related work, practice, planning, units, several children | Searching by skill order |
| 3 Ways to learn | All three, priorities, a level for each subject or lesson | Priorities don't change what the valley offers |
| 4 Planner | Day, week, month, open list; add, remove, reorder, move, copy, repeat, whole days and weeks, kept weeks, free days, weekend learning, minutes, notes, materials; carry on, leave open, skip, swap; a week to print | Drag and drop |
| 5 Units | Make, copy, reorder, own activities, materials, notes, pace, something to look forward to, give to one or several, finished units | Sharing a unit with another family |
| 6 Letter | The parent's words in the real letter, a look at it beforehand, idea / planned / with me | A child asking what else there is |
| 7 Family | One theme for several children, a level each, swapping one child's lesson, shared reading and Scripture notes | A page for the theme across children |
| 8 Records | Explored lessons, help and independent work, passages, letters, reading, notes, projects, plan, units, whole collections; a page to print | Pictures of what a child made, certificates, a page for one skill across lessons |
| 9 Comfort | Letters to 1.6, big buttons, one scroll area, pages instead of long lists, no motion of its own | A real iPad; screen reader |

The library's texts are in English and go through `tr`, like the rest of the Parent Garden. Whatever a parent writes is never translated.

## For the lead

> **Done at the merge:** 1 (it is mounted), 2 (the three levels come from `LearningRecord.LEVEL_NAMES`), 3 (the seven new boards have words and minutes), 5. A lesson page also says what its board asks for at the chosen level. "Do it with Anna" opens the board of an ordinary day, like the letter's practice, and is noted as practice.

1. **Open it.** In `parent_panel.gd`, first line of `_week_tab()`:
   ```gdscript
   preload("res://scripts/ui/academy/academy_entry.gd").mount(_body, self)
   ```
   The Academy opens over that page as its child, so it is behind the same gate and closes with it.
2. **Third level.** Levels are data here. Add `["oldest", "Oldest (…)"]` to `LEVELS` in `curriculum_registry.gd` once `Paths.fits_level` knows it. Until then the Academy shows such a child's level by its name.
3. **New boards** appear by themselves with a plain name and four minutes; add them to `BOARDS` for better words. The eight pattern activities are only read.
4. **`garden_link.gd`** holds every call to `LearningPlan`, `LearningRecord` and `ActivityRunner`.
5. **Test count.** The Academy adds 426 checks, and 3 more where the Orchard's map is present. This branch sets `MIN_CHECKS` to 7394 as the handoff asks. Take the number of the combined run.

Files of yours that this branch changes: `tests/test_runner.gd`, `HANDOFF.md` and `docs/ROADMAP.md`. Nothing in `autoload/`, `main.gd`, `world.gd` or `parent_panel.gd`.

## For Astra

No picture was made for this. It wears the Parent Garden's desk, buttons and stamps.

- **`academy_page.gd`** is where a look goes in: `card`, `row`, `chip`, `tap`, `day_tile` and the four colours at the top. Pages only say what they hold, so changing these changes all of them.
- **`academy_panel.gd`** has the frame: `_top`, `_bottom`, and `VINE`, the space kept free beside the painted corners.
- **`day_plan_card.gd`** is the only part a child would see. One invitation, a question, a big way back to play. It would gain most from being drawn: perhaps the note itself, pinned to the cottage door.
- Stamps that are missing and are borrowed now: maths (an egg), a down arrow (the up arrow, turned), units (a box), records (the journal).
- Words must stay live text in the largest letters. Rows grow taller when a title wraps.
- A printed page is plain HTML in `learning_report.gd`, ready for a letterhead. Certificates would start from `LearningReport.build`.

## Tests

`tests/parent_academy.gd` runs inside the full suite (`test_parent_academy`): dates, the catalog against the real content, a supplied curriculum, evidence, every planner operation, damaged and newer plans, units, three children kept apart, letters, the printed page, practice, and 21 views opened in a real Parent Garden at two letter sizes. Two throwaway garden files follow: a unit given to an open and a closed garden, the closed file untouched, the plan moving in later, the real letter, and a lesson remembered and ticked.
