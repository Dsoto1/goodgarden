# Parent Academy

The one place for grown-ups: what each child has done, what is scheduled, the lessons there are, and every setting. It serves a family that only wants to look in as well as one that teaches at home. The child goes on living in the village and never sees a checklist.

**Live since 29 December.** The [parent journal](../review/PARENT_STORYBOOK.md) brings the village's art back into the six sections. Keep the actions direct, the records clear and the artwork tied to the child or subject. The Academy follows version 4 of the [learning contract](LEARNING_CONTRACT.md) and opens behind the grown-ups' gate or PIN.

![Overview](../review/parent-storybook/overview.jpg)

## Where things are

The menu at the side is on every page, with the child's name above it. Six sections, each for one question:

| Section | The question | Tabs |
|---|---|---|
| **Overview** | How are the children doing, and what is on today? | |
| **Schedule** | What is planned, and when? | |
| **Lessons** | What can I give my child? | Library, Units |
| **Progress** | What have they learned, and what is left? | Summary, Skills, Completed work, Reading and notes |
| **Family** | What do I tell my child, and who is who? | Letters, Siblings and family tree |
| **Settings** | How should the game behave? | Learning, Play and time, Sound, This device, About |

Rules for whoever adds to it:

- **One home for each thing.** A new page is a tab of a section, or opens from one. A seventh section needs a very good reason.
- **Plain words, short ones.** “Schedule”, “Assign”, “Completed”. Use pictures alongside the words so the same objects are easy to find across pages. The child's pages (a lesson, the letter, the page after a lesson) keep the storybook look: `AcademyPanel.storybook()`.
- **The page's main button stands beside its name** (`foot()`), one green one at most. Secondary actions sit on cream paper. Show selection with a border and a change of fill.
- **A list has one tap area per row**, with at most a few buttons at its end. A tick box marks something as done.
- **A change says what it did**, in a dark line at the foot with **Undo**. There is no such line when there is nothing to say.

What went together: the old Parent Garden page with its six tabs and the Academy behind a button on one of them are one place now. **Talk** became “Ask about it” on the Overview. **Interests** became **Focus subjects** (Settings, Learning); what a family chose before still counts until they change it.

## What a parent can see at a glance

**Overview** starts with the selected garden's season and chapter. Touch **Garden day** to see the chapters, **Activities finished** to read the record, or **Regions visited** to see places visited and places still to go. These same three meters sit at the top of Progress. The purple bar under Today fills as planned work is completed. It leaves skipped items out. The sample garden is separate from all of these counts.

**Progress → Summary** answers six questions on one page, for any child, also one whose garden is closed:

| Question | Where it stands |
|---|---|
| What has my child explored? | **Subjects**: skills met, out of those the game has work for |
| What do they do on their own? | the solid teal part of each subject's bar, and **Does on their own**: each skill leads to the days it was seen |
| What is left? | new lessons in each subject; tap it for every strand and skill |
| When and where does it come? | **Coming up in the garden**: the garden day, how many days from now, the place. Every lesson also says **Where** and **When** |
| How do I start it now? | a tap on the lesson: **Start with Anna**, **Add to today**, **Assign…** |
| Which milestones are reached? | **Units**: finished ones with their date, for good, and those in progress |

Each subject and strand counts skills with existing work in the game. A solid teal section shows skills demonstrated independently, a striped gold section shows the rest of those explored, and the unfilled section shows what is new. The numbers beside each bar are readable without color. A lesson can touch several skills and a skill can have many lessons. The number of new lessons is a separate count.

It reads the same `Learner`, `Lessons` and `learning.units_done` as everything else and keeps nothing. Explored, helped, alone and used elsewhere stay four different things. Bible stories are counted as heard and nothing more. There is no percentage, no comparison and no word for "late".

![Progress, Summary](../review/parent-storybook/progress.jpg)

## The way through it

The walk uses real taps in the real game (simulated at 1024×768, two throwaway gardens). “First” is the version of 25 December, “Then” the one of 26 December before this redesign. The Academy itself is now two taps nearer: there is no page in between.

| What a parent does | First | Then |
|---|---|---|
| Plan a lesson about sharing for today | 5 taps, 1 page turn | 3 taps |
| Find lessons for one skill (telling the time) | 10 taps, 1 turn | 7 taps |
| One lesson for both children, next Monday | 6 taps, 2 turns | 6 taps |
| A sick day: three things go to Wednesday | 14 taps | 5 taps, 1 turn |
| Math one level up, the rest as it is | 3 taps, only in the plan | 3 taps, and the village's own math follows |
| Write down a chapter read, and the next one | 7 taps, 2 turns | 7 taps |
| What is left to learn in math? | 6 taps for "143 lessons" | 3 taps for every strand and skill |
| Do a lesson with the child | 5 taps, then the tablet showed the grown-ups' pages | 5 taps, then a page for the child |
| Plan something after today's letter was read | it waited for the next letter | a small heart in the child's corner, at once |

**What the child meets.** The morning letter brings one planned thing. If the letter has been read, or the day has none, a small note from home brings it: a heart below the day's own note, a card with the parent's words, and [**Start** and **Later**](../review/ACTIVITY_STARTS.md) for a playable lesson. A family message on its own still has **Go and play**. Starting a lesson brings up the first task or an illustrated story cover. A letter preview in the Academy cannot launch it. When the day's own work is over, the next planned thing follows, one at a time. Nothing in the village waits for any of it.

**Handing the tablet back.** After **Start with Anna** the child has the tablet. A page of their own covers the Academy: **Go and play** leads straight back to the garden, **For grown-ups** asks for the gate or PIN and returns to the page the parent left. **Preview** goes straight back.

| | |
|---|---|
| ![A note from home](../screenshots/academy_note.jpg) | ![After a lesson together](../screenshots/academy_hand_back.jpg) |

## Try it

```bash
godot --path . res://tools/academy_preview.tscn
```

The preview opens the real pages with three made-up children (Anna, Ben and Clara), a fixed date (Monday 14 September 2026) and a stand-in for their gardens. No real garden is read, and nothing is kept when it closes. With `-- --out=/some/folder` it takes a picture of every page, `--text=1.6` does so in large letters, and `--only=week,unit` limits it.

1. Hold the button for three seconds. **Overview** → tap **Ben**, or choose him at the top of the menu.
2. **Lessons** → type a word: the list follows. **Filters** has the rest. **Add** puts a lesson into today.
3. Tap a lesson: what it is, what it practises, what Ben has done with it. **Assign…** plans it for several children and another day.
4. **Schedule** → a day → a line opens it. **Move or copy** moves a day, moves everything a day later, keeps a day off, or saves the week as a template.
5. **Lessons → Units → Start from a template** → **Bread From Seed to Table** → **Assign…**
6. **Progress** opens on a **Summary**. **Math** → a strand → a skill: what it is, what Ben's garden shows about it, and the lessons for it.
7. On a scheduled thing, **Preview letter** shows it as Ben would see it.

## Pictures

| | |
|---|---|
| ![Schedule](../screenshots/academy_week.jpg) | ![Library](../screenshots/academy_library.jpg) |
| ![A lesson](../screenshots/academy_lesson.jpg) | ![Assigning it](../screenshots/academy_assign.jpg) |
| ![A scheduled thing](../screenshots/academy_item.jpg) | ![Move or copy](../screenshots/academy_week_tools.jpg) |
| ![A unit](../screenshots/academy_unit.jpg) | ![Unit templates](../screenshots/academy_ideas.jpg) |
| ![Math, strand by strand](../screenshots/academy_math.jpg) | ![One skill and its evidence](../screenshots/academy_skill.jpg) |
| ![Completed work](../screenshots/academy_work.jpg) | ![Reading and notes](../screenshots/academy_records.jpg) |
| ![Settings, Learning](../screenshots/academy_choices.jpg) | ![Settings, This device](../screenshots/academy_device.jpg) |
| ![The gate](../screenshots/academy_gate.jpg) | ![Large letters](../screenshots/academy_large.jpg) |
| ![The letter as the child sees it](../screenshots/academy_child.jpg) | |

Simulated at 1280×960 and 1280×720, at two letter sizes. Nobody has tried it on an iPad yet.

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
  week_view.gd            a child's week in counts, for a closed garden too
scripts/ui/academy/       the pages; academy_page.gd holds everything they share
  look.gd                 every colour, letter, box and sign of these pages
  academy_panel.gd        the frame: SECTIONS (the menu and its tabs), Back, Undo, practice
  hand_back.gd            the child's page after a lesson together
```

One page is built at a time and thrown away when the next opens. A list shows a few rows and turns pages, never 225. The Academy's scripts, the learning map and the catalog are read a piece at a time while the gate is in sight (`academy_ahead.gd`): the three seconds of holding are time enough. The catalog goes when the Academy is closed (`Registry.hold()` and `let_go()`). What a skill's page says, and what a child has done, are worked out when somebody looks (`scripts/learning/learner.gd`, `Family.known`), never stored. Nothing runs during play. Timings are in [TABLETS.md](../TABLETS.md).

## The rules it keeps

- Of a garden, only the plan is written, through `LearningPlan`. A lesson done together is remembered through `ActivityRunner.practised`. Everything else is read. The file of a closed garden is never touched.
- What is changed is kept at once, also typed words when a page is left. Every change with a line at the foot can be undone until the next one.
- A real date is never turned into a garden day. A child can play three garden days on one Tuesday, or one over a week. Where both show, the page says “garden day 12”.
- Nothing is late, missed or behind. Unfinished work can move on, wait without a day, be swapped or skipped, and nobody tells the child that it was meant for another day.
- Finishing isn't mastering. Records say “finished twice”, “asked to be shown once”, “finished once without asking”. What an older garden didn't keep is said to be unknown.
- A Bible story has no level, no help count and no “needs practice”. Records say that it was chosen, and the passage. Nothing measures faith.
- Children are never compared. The Overview lists them with their own day, today's plan and this week's activities, in the order of their gardens, never by a score. Every other page is about one child.
- Every operation is a tap on something at least 55 units high. Nothing needs dragging, hovering or a keyboard, apart from writing words.

## Three ways to learn

Set for each child under **Settings → Learning → Planning**. Switching changes one word in that child's plan; everything else stays.

| | What the parent gets | What the child gets |
|---|---|---|
| **Free play** (default) | Library, plan and records if wanted | The game as it is, and what a parent planned; no mere ideas |
| **Guided** | Also ideas from the subjects they chose | Village life, and one planned thing at a time |
| **Homeschool** | Also ideas, with units and days put together freely | Village life, and one planned thing at a time |

## Choosing a learning level

[Practice together](../review/PRACTICE_IDEAS.md) shares the same parent review. Requests for a demonstration on the same skill on two garden days at the current level can offer a short activity at home and up to two compatible lessons. Show the actual examples and the part when known. Another independent finish clears that pattern. Practice takes priority over a move up for the same subject. Scheduling a lesson and choosing **Not now** both wait for new evidence. Undo includes that decision. A parent can always pick another lesson from the library. No change of level, automatic assignment or prompt during play.

[Reviewing a level suggestion](../review/SUBJECT_LEVELS.md) — Overview and Learning share one optional invitation per child, with a choice of subjects when several are ready to review. Preview opens a real board at the proposed level without recording it. Only the parent can apply the change. Keep waits for fresh work and Back decides nothing. Either choice can be undone.

When creating a garden, choose **Learning level** in My gardener. A parent adding another child sees the choices just after unlocking the parent gate. [See the controls and examples](../review/GARDEN_LEVELS.md).

For the open garden, tap **Level** on Overview or go to **Settings → Learning → Overall level**. Age ranges are approximate. First steps (5–6), Growing (7–8) and Reaching (9–10) affect the work offered in the village as well as practice and scheduled lessons.

Under **Level by subject**, Overall follows the garden whenever it changes. A specific choice stays in place until the parent changes it. A parent can choose another level for a single lesson. Bible stories have no level.

## Contract: curriculum

*With the [Learning Orchard](LEARNING_ORCHARD.md).*

`curriculum_registry.gd` opens `scripts/learning/curriculum.gd`, asks `lessons()` and frees it when the Academy closes. What the map leaves out (about, minutes, place, seasons, alone or together) is read from the activity, the day plan and `learning_paths.gd`.

- **Subjects.** One list: the Orchard's eleven. The six buttons only group them (`Curriculum.SHELVES`): spelling and writing stand with reading, science with nature, practical life, music and art under “Home”.
- **The curriculum pages** open a shelf, a strand and a skill of that same map. A skill's page says what the garden shows about it, line by line, and lists the lessons and things at home for it. A skill the game has no lesson for says so and offers to plan it away from the game.
- **Skills** are shown in words. A thing of the family's own may keep the ids it was planned for (`skills`). `needs` appears as “Goes well after”.
- **Judgement.** `Learner` is laid over what the garden shows, together with what a parent ticked at home. `reviewed` and `applied` have a sentence each.
- Three festival lessons (`harvest_home`, `harvest_thanks`, `spring_festival`) have no subject on the map and keep the derived one.
- Minutes are estimates by kind of board, and shown as “about”.

Another curriculum can be handed over with `CurriculumRegistry.use(source)`. `source.lessons()` returns dictionaries with an `id` (an activity id), and any of `title`, `about`, `subjects`, `subject_ids`, `strands`, `skills`, `needs`, `after`, `ages`, `levels`, `kinds`, `themes`, `seasons`, `minutes`, `together`. A value of the wrong type is left out. An id that isn't an activity in the game is refused and listed in `refused`, so a parent can never plan a lesson that doesn't exist.

## Contract: letter, note and practice

The game chooses and delivers (`LearningPlan.offer`, `news`, `InvitationCard`; the rules are in the [contract](LEARNING_CONTRACT.md#the-plan-7-fills-it-lead-keeps-it)). The Academy only shows what will come:

```gdscript
MorningInvitation.next(plan, date, passed) -> item or {}   # the same rules, also for a closed garden
MorningInvitation.words(item) -> String                    # the parent's words, or the letter's plain line
```

**Preview letter** opens the real letter with `show_preview`. The tests compare both choices for three ways of learning and six dates.

**Start with Anna** opens the real work surface over the page. Nothing changes in the village: no job done, gift, star or journal page. When it is finished, `ActivityRunner.practised` remembers it, and the page reads the plan again, because the lesson may have been ticked. The button is only there for the child whose garden is open. **Preview** remembers nothing.

## Where it is kept

| What | Where | In a copy of the gardens |
|---|---|---|
| Plan, records, way of learning, priorities, subject levels | the child's garden, `LearningPlan.papers` / `keep` | yes, in the garden |
| Units, kept weeks, favourites, learning days | the device, `LearningPlan.family` / `keep_family` | yes, beside the gardens |

When a garden is brought in from a copy, units and kept weeks that aren't here yet come with it, and its plan finds them again. What is here stays as it is. A copy from before 26 December has no units; its plans keep their themes.

A garden begun anew has another identity and never shows an old plan. Every value is checked when it is read, and papers from a newer version are never written over. The Academy writes no files, apart from a page a parent saves to print. A plan holds up to 1,000 things.

## What is still open

1. **A real tablet.** The on-screen keyboard over the search field is the first thing to look at.
2. **Previewing for a closed garden.** `show_preview` takes the letter's own job from the garden that is open, so Ben's preview can show Anna's next job. Only the planned line is sure to be right.
3. **A thousand things** is about four a day for a school year. Clearing out old, finished ones is a decision for the family and isn't built.
4. **Not built:** dragging in the planner, a page for one theme across children, sharing a unit with another family, pictures of what a child made, certificates, a screen reader.
5. **Priorities** don't change what the valley itself offers.

The library's texts are in English and go through `tr`, like the rest of the game. Whatever a parent writes is never translated.

## Visual direction

**The owner's word, 29 December:** keep the illustrated dashboard and the color-coded skill progress. It takes the place of the plain look asked for on 26 December. Simple navigation and menus with a true purpose stay as asked then.

- **`look.gd`** sets the paper, binding, lettering, illustrated menu, seasonal scene, progress bars and individual skill marks. Reuse existing pictures at their natural proportions. Keep the forms easy to scan.
- **`academy_page.gd`** shares `journey_meters()` and `skill_key()` across pages. Pair every fill with text. No new grades or data saved.
- **What a child sees** would still gain from being drawn: the note from home (`InvitationCard.show_note`, today the letter's paper) and the page after a lesson together (`hand_back.gd`, today the meadow with the lesson's stamp). Both have room for a small scene.
- Words must stay live text in the largest letters. Rows grow taller when a title wraps.
- A printed page is plain HTML in `learning_report.gd`, ready for a letterhead. Certificates would start from `LearningReport.build`.

## Tests

The [parent touch walk](../review/PARENT_STORYBOOK.md#testing) follows a fictional family from Overview into one skill group, including the chapter and map details and a return from completed work.

`tests/parent_academy.gd` and `tests/parent_academy_steps.gd` run inside the full suite (`test_parent_academy`): dates, the catalog against the real content, a supplied curriculum, evidence, every planner operation and its Undo, damaged and newer plans, units, three children kept apart, letters, the printed page, practice and the way back from it, the side menu on every section and tab, the Overview for open, closed and missing gardens, and 34 views at two letter sizes, each measured against the room beside the menu. Two throwaway garden files follow: a unit given to an open and a closed garden, the closed file untouched, the plan moving in later, the real letter, and a lesson remembered and ticked. `tests/learning.gd` holds the letter and the note, `tests/garden_safety.gd` units in copies.
