# Curriculum: data and calls

Catalog version 1. It follows the lead's learning contract: this branch owns the catalog and the judgement, and only reads the record and the plan.

## Names

| Thing | Id | Example |
|---|---|---|
| Activity | its own id | `share_rolls` |
| Room, book, thing in the world, something for home | kind in front | `room.12`, `book.creation`, `find.nest`, `offline.rw_pour_home` |
| Skill | `subject.strand.name` | `math.groups.fair_shares` |
| Passage | plain | `calming_storm` |

**An id never changes and is never dropped.** A label may change. To retire a skill, replace its entry with `{"id": "math.old.name", "now": "math.new.name"}`: anything holding the old id still finds its skill. `tools/curriculum_ids.json` lists every id published so far, and the suite fails if one leads nowhere.

`version` in `subjects.json` rises when an id is retired or an answer changes shape. New skills and links don't raise it.

## Files in `content/curriculum/`

| File | Holds |
|---|---|
| `subjects.json` | subjects and strands, levels, kinds of evidence, states, boards that note a piece coming back |
| `skills/<subject>.json` | the skills |
| `boards.json` | what each kind of board practises, by its settings |
| `links.json` | what a board can't tell: `{skill, as, activities, levels?}` |
| `places.json` | the 44 starts that aren't job spots, with the script that makes each |
| `materials.json` | rooms, books, things in the world and at home, with the trace each leaves in a garden |
| `scripture.json` | Bible books and passages. A book may carry `child_name` and `child`, one sentence, for the child's orchard |
| `units.json` | topics and sample units |

A skill:

```json
{
	"id": "math.groups.left_over", "strand": "groups", "level": "older",
	"label": "Sharing with some left over",
	"can": "Shares as far as it goes and knows that what is left can't go round again.",
	"look_for": "…",                       optional: what a parent might notice
	"child_name": "…",                     optional: a name for a child, where the label is a grown-up's word
	"child": "…",                          optional: what a child does, said to the child
	"after": ["math.groups.fair_shares"],  usually first; advice, never a lock
	"proposed": "…",                       only when nothing in the garden touches it: what is missing
	"own_reading": true,                   optional: the child must read the words alone
	"kind": "experience",                  optional: can only be met (a carol, a rose window)
	"art": "…"                             optional name for Astra's picture; not used yet
}
```

`label`, `can`, `look_for` and the other words are English keys for `tr()`, as everywhere in the game.

A board rule: `{"when": {"left": {"at_least": 1}}, "skills": {"math.groups.left_over": "checked"}}`. All conditions must fit. `scripts/learning/board_facts.gd` lists what each board can say.

## Asking the map

```gdscript
var map := Curriculum.open()     # shared; keep it while the page is open, then let go
```

| Question | Call |
|---|---|
| A skill, passage or lesson in words | `map.label(id)`, `map.skill(id)`, `map.cite(passage)` |
| What comes before, after, all the way | `map.before(id)`, `map.leads_to(id)`, `map.path_to(id)` |
| How far a subject reaches | `map.extent("math")` |
| Where subjects lean on each other | `map.crossings()`, `map.joined_work(3)` |
| Which work grows a skill | `map.materials_for(skill, level)` → `[{material, as, levels, turns, days}]` |
| What a lesson touches | `map.links_of(lesson, level, day)`, `map.subjects_of(lesson, level)` |
| When and where | `map.openings(lesson)` → `[{by, region, place, prompt, from_day, until_day, seasons}]` |
| How big a job is | `map.moves(activity, level)`. Things to place or answer, not minutes |
| Stories by book and chapter, or theme | `map.passages_in("mark", 4)`, `map.passages_about(theme)` |
| Really there, or only planned | `map.status(skill)` → `existing` or `proposed` |

- `until_day` 0 means the work stays.
- `days` in `materials_for` is for repeated jobs that ask for a skill on some mornings only. Collecting eggs becomes sharing on day 176.
- `turns` is for rooms whose later turns ask more.
- No durations are given anywhere. The game has never measured one.

## Asking about a child

```gdscript
const Learner := preload("res://scripts/learning/learner.gd")
var learner := Learner.new(map)
learner.read(SaveService.garden_data(slot), LearningRecord.read(facts))   # the record is optional
learner.add_home(LearningPlan.papers(child).get("items", []))             # a parent's words
Observations.recorded.connect(learner.feed)                               # only while a page is open
```

| Question | Call |
|---|---|
| One lesson, by the contract's rules | `learner.lesson(id)` → `{states, times, first, last, known, home}` |
| One skill | `learner.about(skill)` → `{states, first, occasions, home, unknown, unsure}` |
| The same in a sentence | `learner.words(skill)` |
| Skills with a state | `learner.skills_with("independent", "math")` |
| Bible passages met | `learner.scripture()` |
| "2 of the 15 sharing lessons" | `learner.so_far("math.groups.fair_shares", level)` → `{all, finished}` |

`read` never writes to the garden. Without the record it uses the garden's notes, and calls anything older "not known". `unknown` lists lessons finished before the garden kept how. `unsure` lists lessons that ask for a skill at one level, turn or morning only, when that wasn't kept.

Two rules for a **skill** are stricter than for a **lesson**, because one lesson touches many skills:

- Finishing alone counts as independent only when the board could show it (see [Finishing is not showing](LEARNING_ORCHARD.md#finishing-is-not-showing)).
- "Applied" needs a second lesson with another board or in another place. The next pen sign isn't another context.

When only totals are left, "reviewed" is given only if it must be true: three finishes on three days, one of them with help, leaves at least two days alone.

A repeated job has other boards on some mornings, and practice always opens the usual one. A finished note says its level, and `"practice": true` when it was practice. Older notes say neither, so for those only what both boards ask for is counted on such a morning. `"heard"` is there only when the child was asked to read words: true when the voice read any of them out, false when it didn't.

`learner.add_home` reads plan rows with `by: "parent"` and `state: "done"`. It also reads an optional `skills` list, for a family's own lesson that isn't on the map.

## Choosing and gathering

```gdscript
const Lessons := preload("res://scripts/learning/lessons.gd")
var where := Lessons.garden(garden_data, {"math": "older", "": "younger"})   # placement is optional
```

| Question | Call |
|---|---|
| What to try next, and why | `Lessons.try_next(map, learner, where, subject, limit)`, `Lessons.why(map, reason)` |
| Work for a skill, today's first | `Lessons.practice(map, skill, where)` |
| Is it there today? | `Lessons.now(map, lesson, where)` → `{is, now, at, practise}` |
| Begin a unit | `Lessons.gather(map, {"topic": "bread"}, where)` → `{name, lessons}`. Also `theme`, `skills`, `book` and `chapter`, `passage`, `subjects`, `now`, `limit` |
| Look through one | `Lessons.look_at_unit(map, unit, where)` |
| Check one before saving | `Lessons.check_unit(map, unit)` → what is wrong, or empty |
| Put it in the shape of the family's papers | `Lessons.for_papers(map, unit)` → `{title, about, lessons: [{lesson} or {title}]}` |

A unit may list ids or the Academy's `{lesson, title, …}`; every call takes both. Nothing here stores a unit or a plan.

`is` is one of `now`, `later`, `passed`, `done`, `today`, `needs`, `season`, `home` or `nowhere`. `practise` says whether the lead's `ActivityRunner.practise()` could open its board whatever the day.

## For the Parent Academy

`map.lessons()` gives one entry for each activity, in the shape its adapter asks for: `id`, `skills` and `needs` in words, `skill_ids`, `need_ids`, `subject_ids`, `themes`, and `passage` and `reference` for a story. `Learner.new(map).for_child(facts, observations, record)` gives `{lesson: {states, known, shows}}`.

## Checking and writing

```bash
godot --headless --path . res://tools/check_curriculum.tscn
```

An **error** is something false or broken: a link to work that isn't there, a circle, a verse that doesn't match the story's page, a skill claimed without work. It fails the suite.

A **note** is something the map doesn't know yet: a new job, board or invitation. Notes never fail anything, so nobody has to touch the curriculum before adding to the garden. Removing or renaming an activity that the map links does need a change here.

Add `-- --write` to write the inventory again and add new ids to the published list. `tools/ask_curriculum.tscn` answers the nine sample questions, and also takes `-- --write`.

## When you add work

1. A new activity needs nothing if its board is known. Run the check and read the notes.
2. If it teaches something the board can't tell, add its id to a row in `links.json`.
3. If it starts anywhere but a job spot, add a line to `places.json`.
4. A new kind of board needs its facts in `board_facts.gd` and rules in `boards.json`. If it hands wrong pieces back and notes a `self_correction`, add it to `notes_put_backs`.
5. If a proposed skill is now covered, the check says so. Remove its `proposed` line.
