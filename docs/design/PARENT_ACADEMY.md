# Parent Academy

A place for grown-ups inside the Parent Garden: a library of the lessons the game really has, a plan for the week, units, and a child's records. It serves a family that only wants to peek as well as one that teaches at home. The child goes on living in the village and never sees a checklist.

**Status:** built and tested on `claude/parent-academy`, on top of `3b522e8`. **It is not reachable in the game yet.** The lead adds one line to the Parent Garden for that ([below](#for-the-lead)). Everything can be tried in the preview scene now.

![The week](../screenshots/academy_week.jpg)

## Try it

```bash
godot --path . res://tools/academy_preview.tscn
```

The preview opens a real Parent Garden page with the Academy mounted on it. It has three made-up children (Anna, Ben and Clara), a fixed date (Monday 14 September 2026) and a folder of its own. No real garden is read. With `-- --out=/some/folder` it takes a picture of every page, and `--text=1.6` does so in large letters.

The slice from the assignment, step by step:

1. **Parent Academy** → tap the name at the top right → **Ben**.
2. **Lessons** → **Math** → **Older**. Type a word and tap **Look**.
3. Tap a lesson: what it is, what it practises, what Ben has done with it.
4. **Add for today**, or **Plan it…** for another day, the open list or several children.
5. **Plan**: arrows reorder, tapping a line opens it, **Choose a day…** moves it.
6. **Units** → **Start from “Bread From Seed to Table”** → **Give it to…**
7. On a planned thing, **See the letter** → **See it as Ben would**.
8. Close and open again: the plan is still there. Switch the child: it is another plan.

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
  curriculum_registry.gd  the one door to the lessons (adapter, no second curriculum)
  academy_family.gd       reads the children and their evidence; never writes
  academy_store.gd        the Academy's own files
  child_plan.gd           one child's plan, records, way of learning, subject levels
  family_papers.gd        what all share: units, kept weeks, favourites, learning days
  rest_days.gd            which real days a family learns on
  academy_dates.gd        real dates, apart from garden days
  morning_invitation.gd   from a plan to the morning letter
  practice_session.gd     a lesson opened without touching a garden
  learning_report.gd      records as data and as a page to print
scripts/ui/academy/       the pages; academy_page.gd holds everything they share
```

One page is built at a time and thrown away when the next opens. The library makes six rows, never 225. The catalog is made when a parent first opens the Academy (about 25 ms on the test machine; a search takes under 1 ms) and is let go of when it closes. Nothing runs during play.

## The rules it keeps

- A garden's facts, journal, notebook and save are read, not changed. The one exception is **Put it in the next letter**, which a parent taps and which uses the notes from home that exist today. The tests compare the whole garden before and after.
- A real date is never turned into a garden day. A child can play three garden days on one Tuesday, or one over a week. Where both show, the page says “garden day 12”.
- Nothing is late, missed or behind. Unfinished work can move on, wait without a day, be swapped or skipped, and the child hears about none of it.
- Finishing isn't mastering. Records say “finished twice in the garden”, “asked to be shown once”, “finished once without asking”.
- A Bible story has no level, no help count and no “needs practice”. Records say that it was chosen, and the passage. Nothing measures faith.
- Children are never put side by side. A page is about one child.
- Every operation is a tap on something at least 55 units high. Nothing needs dragging, hovering or a keyboard, apart from writing words.

## Three ways to learn

Set for each child under **Choices**. Switching changes one word in that child's file; plans and records stay.

| | What the parent gets | What the child gets |
|---|---|---|
| **Village Life** (default) | Library, plan and records if wanted | The game as it is; the plan says nothing by itself |
| **Guided Garden** | Also ideas from the subjects they chose | Village life, and at most one invitation |
| **Homeschool** | Also ideas, with units and days put together freely | Village life, and at most one invitation |

A parent can set a level for one subject, and choose another for one lesson. That level is used for planned work and for practice from the Academy. The garden's own work level is not changed.

## Contract: curriculum registry

*For Claudette 6 (`claude/learning-orchard`, not on the remote on 25 December) and the lead.*

Today `curriculum_registry.gd` derives every lesson from `content/activities`, the day plan and `learning_paths.gd`. When the Orchard's registry is ready, hand it over once, before the Academy opens:

```gdscript
CurriculumRegistry.use(source)   # source.lessons() -> Array of Dictionary
```

Each dictionary has an `id`, which is an **activity id**, and any of these. What is given replaces the derived value; what is left out stays derived. A value of the wrong type is ignored.

| Key | Type | Meaning |
|---|---|---|
| `title`, `about` | String | what a parent reads |
| `subjects` | Array | `math`, `reading`, `nature`, `maps`, `making`, `bible` (others are kept, but have no button yet) |
| `strands` | Array | the kinds in `learning_paths.gd`, plus `stories` |
| `skills`, `needs` | Array of plain words | what it practises; what goes well before |
| `after` | Array of activity ids | work this one builds on |
| `ages` | [from, to] | |
| `levels` | Array | `younger`, `older`, and later `oldest` |
| `kinds`, `themes`, `seasons` | Array of plain words | |
| `minutes` | number | an estimate, shown as one |
| `together` | bool | better with somebody who reads |

An id that isn't an activity in the game is refused and listed in `CurriculumRegistry.refused`, so a parent can never plan a lesson that doesn't exist. If the Orchard uses ids of its own for skills, map them to words in `lessons()`, or tell me what the shape is and the adapter can do it.

**Derived guesses to replace first:** minutes (from the kind of board), `together` (from the readiness note), nature and handwork (from words in the text), and `needs`, which is empty.

### Evidence

```gdscript
AcademyFamily.evidence = object   # for_child(facts, observations) -> {lesson id: Dictionary}
```

What it returns is laid over what the Academy reads from the garden's own notebook: `times`, `last_day`, `started`, `set_aside`, `help`, `fixed`, `alone`, `again`, `minutes`. The notebook only keeps recent entries, so these counts can be lower than what really happened. Please keep “seen”, “with help”, “alone” and “used later somewhere else” apart; there is a sentence for each in `AcademyFamily.said`. Skill evidence that reaches across lessons has no page yet.

## Contract: morning letter

```gdscript
MorningInvitation.today(plan, date, free) -> {"next": item or {}, "also": up to three}
MorningInvitation.words(item) -> String     # the parent's words, letter for letter
MorningInvitation.offer(item, child) -> bool
```

`next` is the first planned or with-me thing of the day, or an idea when there is nothing else. `also` is for a child who asks. Neither ever holds something from another day. In Village Life both are empty.

**Works now:** a parent opens **See the letter** and taps **Put it in the next letter**. The words go through `FamilyLetters.write` and come with the next weekday letter the child opens. Limits: only for the garden that is open, five notes at most, 140 letters each. A plain “try this today” is refused when that work isn't waiting in the valley, so no child is sent looking for something that isn't there.

**Proposed for the lead:** a letter that follows the calendar by itself. When `InvitationCard` opens and no note from home is waiting, it can ask for `today(...)` and show `words(next)` in the same green note, with `scripts/ui/academy/day_plan_card.gd` behind a “What else is there?” button. Three questions belong to the lead: whether the second letter on the same real day shows the note again (I suggest not), whether “I tried it” should mark the plan (I suggest only showing it to the parent), and how planned work that isn't in the valley can be opened by the child (through practice, or by placing it in the world).

## Contract: practice

**Do it with Anna** and **Only look at it myself** open the real work surface, but without `ActivityRunner`. So there are no world effects, letter ticks, stars, journal entries, notes or saves. The board itself remembers which gestures a child has learned; those facts are put back when it closes, however it closes. The first button writes one line into that child's Academy records (finished, times help was asked for). The second writes nothing. Playing a lesson as part of the story still only happens in the valley.

## Where it is kept

The Academy has its own small files. The garden's save, its version, its backups and its schema are as they were.

```
user://academy/family.json              units, kept weeks, favourites, learning days
user://academy/child_<slot>-<branch>.json   one child's plan and records
```

- `<slot>-<branch>` is `Family.identity`. A garden that is begun anew gets another branch, so a new child never inherits a plan.
- A write goes to a second file, is read back and only then takes the old one's place. The one before is kept and used when the newest can't be read; the parent is told.
- Every value is checked when it is read. A file from a newer version is never written over.
- Deleting the folder costs no child anything in their garden.

**Known limits, to decide together:**

1. **Garden backups don't hold these files.** Choices says so to the parent. `AcademyStore.pack(identity)` gives a child's papers as plain data and `unpack(identity, data)` puts them in place for the garden they are restored into. I suggest an optional `academy` key beside the garden in the backup file, which older versions can ignore. The family file needs a decision too: it belongs to no single child.
2. In a browser the files are only in the site's database. Gardens and settings also have a copy in local storage; these don't.
3. Two tabs open at once: the last one to save wins.
4. When a garden is replaced, its old file stays behind, unused.

If the lead would rather keep plans in the garden's save, only `academy_store.gd` changes.

## Beside the learning contract

The lead's `docs/design/LEARNING_CONTRACT.md` (version 1, on `claude/nifty-brown-a73kyb`, `269d4ea`) reached this branch after it was built and tested. `LearningPlan`, `LearningRecord`, `curriculum.gd` and `ActivityRunner.practise` don't exist yet, so nothing here uses them. What already agrees: activity ids, the three level words, real dates apart from garden days, one gate, one invitation, nothing late or mastered, no catalog before a page asks. What doesn't, and what I propose:

| Contract | This branch | Proposal |
|---|---|---|
| The plan is the fact `learning.plan` in the garden | Files of its own | Take the contract's way: it solves backups. The change is in `child_plan.gd` (`open`, `save`) |
| An item is a lesson, dates, state and one note | Also a parent's own activities, words for the child, materials, minutes, idea / planned / with me, theme, level | The assignment asks for these. Let an item carry them as optional keys, with `offline.` ids and a `title` for own activities |
| Only the open garden is written | A unit can be given to several children at once | Keep the rule. Put a gift for a sibling into a device setting, and let their garden take it in when it next opens |
| – | Way of learning, priorities, subject levels, reading and other notes | One more fact, `learning.family_notes`, or part of the plan |
| `learning_units` holds units | Also kept weeks, favourites, learning days | The same setting, or one beside it |
| Practice writes the record | Practice leaves the garden alone and notes it in the Academy | Use `ActivityRunner.practise` when it is there and drop `practice_session.gd`. Looking at a lesson oneself must still record nothing |
| `academy_look.gd` holds the look | `academy_page.gd` and the frame in `academy_panel.gd` | Rename when Astra begins, or sooner if wanted |

## What works and what doesn't yet

| Phase | Works | Not yet |
|---|---|---|
| 1 Academy | Overview, child switch, library, plan, units, records, choices, behind the Parent Garden's gate | The line that opens it in the game |
| 2 Library | Words and 15 filters: subject, skill, strand, age, level, kind, book, chapter, theme, place, minutes, season, alone or together, seen or worth another visit or coming soon, favourites. Preview, evidence, related work, practice, planning, units, several children | Searching by skill order; needs come only from the Orchard |
| 3 Ways to learn | All three, priorities, a level for each subject or lesson | Priorities don't change what the valley offers |
| 4 Planner | Day, week, month, open list; add, remove, reorder, move, copy, repeat, whole days and weeks, kept weeks, free days, weekend learning, minutes, notes, materials; carry on, leave open, skip, swap; a week to print | Drag and drop |
| 5 Units | Make, copy, reorder, own activities, materials, notes, pace, something to look forward to, give to one or several, finished units | Sharing a unit with another family |
| 6 Letter | One note in the parent's words, child's view, idea / planned / with me | Letters that follow the calendar by themselves |
| 7 Family | One theme for several children, a level each, swapping one child's lesson, shared reading and Scripture notes | A page for the theme across children |
| 8 Records | Explored lessons, help and independent work, passages, letters, reading, notes, projects, plan, units, whole collections; a page to print | Pictures of what a child made, certificates, skill evidence |
| 9 Comfort | Letters to 1.6, big buttons, one scroll area, pages instead of long lists, no motion of its own | A real iPad; screen reader |

The library's texts are in English and go through `tr`, like the rest of the Parent Garden. Whatever a parent writes is never translated.

## For the lead

1. **Open it.** In `parent_panel.gd`, first line of `_week_tab()`:
   ```gdscript
   preload("res://scripts/ui/academy/academy_entry.gd").mount(_body, self)
   ```
   The Academy opens over that page as its child, so it is behind the same gate and closes with it.
2. **Third level.** Levels are data here. Add `["oldest", "Oldest (…)"]` to `LEVELS` in `curriculum_registry.gd` once `Paths.fits_level` knows it. Until then the Academy shows such a child's level by its name.
3. **New boards** appear by themselves with a plain name and four minutes; add them to `BOARDS` for better words. The eight pattern activities are only read.
4. **Backup** and **the letter**: see the two contracts above.
5. **Test count.** This branch adds 377 checks and sets `MIN_CHECKS` to 6839. When branches come together, take the number the combined run prints, less one.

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

`tests/parent_academy.gd` runs inside the full suite (`test_parent_academy`): dates, the catalog against the real content, a supplied curriculum, evidence, every planner operation, damaged and newer files, units, three children kept apart, letters, the printed page, practice, and 21 views opened in a real Parent Garden at two letter sizes.
