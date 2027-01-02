# Playtest fun: pets, piano, fireflies, glass and small joys

Status: **design for the owner to approve, section by section.** Nothing here
is built yet. Branch `claude/playtest-fun-design`, written from main `27a60d8`.

## Why

A 5-year-old played on a MacBook. She liked the music and the piano, loved
petting the animals, loved the fireflies and loved designing her own stained
glass. The owner asked for:

- animals she pets to come home to a pen by the cottage, where she can name
  them, change how the cat, bunny and birds look, and let one walk with her
  (decided: **the child chooses** whether a pet walks along, and a grown-up can
  turn walking off in Parent Garden);
- a fuller piano with longer songs;
- more to do with fireflies and stained glass;
- more passive, cheerful moments, and fewer button presses and text boxes.

The friction fixes (easier tapping, clearer markers, no repeated
conversations, nothing covering text) are group A and are designed elsewhere.
Everything below assumes group A's way of tapping things in the world; where it
says "tap the animal", it means whatever group A settles on.

Rules carried over from `DESIGN_CONSTITUTION.md` and the content guide: no
scores, counts to beat or streaks; nothing is "wrong"; faith is never a reward;
nothing leaves the device; CC0 or procedural art only; every moment has a
Less motion version; read-aloud never speaks a name the child typed.

---

## A child’s own garden

[Playable from 2 January 2027](../review/LITTLE_GARDEN.md). The first tap on a thirsty bed does the useful work. The earth darkens, the plant nods under the drops and the picture changes. Leave it there, or tap again to see what is happening underground. With Less Motion the can holds a pouring pose.

Use the three little mounds for three touches. The child can count them in any order. Every touch does something and finished spots stay finished. Once all three answer, one short line explains what changed. A new day brings the next discovery after watering. No streak or score. If the child spends a week feeding the hens, the plants wait. At harvest a bouquet goes into the child’s hands, and beans, strawberries or a pumpkin appear on the supper table that day.

Let the gardens have their own space. Leave the corner open, let wheel tracks suggest a walk south and save the barn sign for the other side of both gardens.

## 1. My pets

### A stick on the path

The puppy trots up with a stick. Tap the puppy and look for the chalk paws.
Either one is a good choice. The puppy brings the stick back and waits as
long as the child likes. The next throw takes one tap. Stop or walk away
whenever there is something else to see.

[Each pet has a game](../review/PLAY_WITH_ME.md). The book lets the child
invite a friend outdoors even before it learns a favorite. Walking with
another pet afterwards stays a separate choice. Save the memory of a
completed round once a day. Leave the toys and targets in the current
visit. Reopening the garden always leaves the child free to move.

### How they get to know each other

A kitten remembers the child's hand. A puppy finds a stick. A lamb dozes by a bench.
[Try it in the world](../review/KINDRED_ANIMALS.md). Keep the response in the
animal's body and the single caption a pat already gives. The child owes a pet
nothing. A day, a week or a season away never sets the friendship back.

Each garden records the last day of a pat, outdoor walk, shared seat or game in a small
`bond.<kind>` dictionary. The guide remembers routes finished together. Two
different experiences, or one repeated on another day, build trust. The first
shared activity repeated on a later day becomes a favorite. It shapes the
greeting when the child taps the model in the book. No typed name goes into
this memory. The existing grown-up action to send one friend home clears
that pet's entry. A change of coat, a different walking companion or a rest
day leaves it alone.

After five metres together outdoors, pause with the pet nearby. Small finds
and visiting butterflies can happen here. The puppy can offer fetch when
it carries a stick. Other finds have no extra tap target. They give way to games, guiding, travel and
activities. A pat can name the find. Less Motion keeps the still gift
and resting poses, leaves out flutter and tracks, and holds the woodland still.

[The second Monday in pictures](../review/MONDAY_FARM.md). From day 8 use Farm on the map or follow the road south from the valley and around to the west. The animals from the original [village pens](../review/RIVER_FARM.md) live on Hannah’s farm. Tap a basket to offer an apple to a pig, hay to a cow or a carrot to the horse. A pat can bring home a little companion. **Looks** lets the child turn the model by dragging, even with less motion. The lambs stay with Ruth. The hens by the cottage and the pets the child has brought home stay there.

### Built so far (branch `claude/pets`)

**Step 1, the cat is hers.** The yard cat is the child's from the start
(`scripts/world/pets.gd` keeps the facts below; an old save has the cat,
unnamed). The first pat opens its card (`scripts/ui/pet_card.gd`) at the
names; after that a pat is only a pat and the card lives in the backpack
(**Pets**; see **The pets page** below). Coat, markings and collar show at
once on the picture in the card and on the cat in the world (`pet_model.gd`,
one merged mesh per material). A name shows on a tag on the cat's basket by
the stove. The walking pet (`pet_follower.gd`) follows the navigation map to a
spot 1.4 m behind her, reappears behind her after travel or when lost, waits
outside rooms and the chapel, sits still during talks and jobs, lies down
beside her seat (moment 4) and, after a night's rest, stretches by the bed and
waits on the doorstep until she steps out (moment 5). Parent Garden → Settings
→ Play has **Pets may walk with my child** (per child, on by default; off
sends the pet home, hides the button and keeps the choice). Answers used: 1.1
now eight kinds including the calf and foal; 1.2 a neighbour's young one comes with a blessing
in one caption; 1.4 yes, with the hold; 1.5 the eight names.

**[The pets page](../review/PET_PORTRAITS.md)** (updated 1 January 2027).
The backpack opens **My pets**, eight painted faces in two rows. Teal
frames show friends at home in the child's chosen coat. Paw prints mark the
walking pet. A tap on a friend with a question mark highlights its picture
and gives a spoken and illustrated clue. The garden stays unchanged.
A tap on a pet at home opens a live picture with its name underneath.
The boots control walking. The tag opens eight picture names and **My own
name** for letters. The paint box opens coats, markings and accessories.
Drag to turn the model. A tap brings the face back with a short hop and
a smiling blink. A drag takes over straight away. Less Motion brings the
face back in one still picture. See [the models and their cost](../review/LIVING_PETS.md).
The model shows the
whole look, and a pin shows the picture name when there is one.

**My pets** stays at the top left and **All done** at the bottom right.
Esc or gamepad B goes back, then closes. Every target is at least 64
canvas units and the largest text fits without scrolling. `pet_pictures.gd`
shares four sheets while the book is open. Only the pet being dressed
needs a live scene. Existing gardens keep their facts.
See `tests/pets_page.gd`, `tests/pets.gd` and `tests/pets_pen.gd`.

**Step 3, the pen and the invite.** The pen (`scripts/world/pet_pen.gd`) is in
the west yard at home-local (−9.8, 0, −1.3), west of the big tree and north of
the sapling crate and the woodpile, checked in screenshots from the path
(answer 1.3; the coop fallback was not needed). The first try, (−8.3, 0, 1.0),
put the pen's gate on the fig tree story spot (Zacchaeus, (−9.2, 0, 2.7),
which only appears after that story), so the pen moved north. It is there from the first day, empty,
so the navigation map never changes: low post-and-rail fences with a gap for
a gate, a trough, straw and wildflowers. After a pat, a lamb, a dog, a cow, a horse or a pig
in the world (and the meadow rabbit once it knows her, and the bluebirds once
the chicks have hatched) shows a small bubble with the cottage and a heart for
eight seconds, and the same tap says **Come home with me** with that picture
(`pet_invite.gd`; no box). One tap: it hops, the bubble floats off home, one
caption says where it waits (a neighbour's young one comes with a blessing:
"The shepherd says a lamb may live with you"). Ignored, the bubble fades; it offers at most
once a visit. In the pen each kind gets its house (hutch, kennel, straw
shelter, bird house on a post) and a little board with its name; a new pet
waits by the gate until its first pat opens its card. The animal she met
stays where it was, still there to pet. A walking bird rides on top of her
hair or hat (on her shoulder the hair hid it from every side).
After the child has been more than 22 m away, the pets come to their own
staggered places near the gate. The bird has a clear space at the front.
The hens come over and the cat comes to the door. With Less Motion they
stay put and wriggle.

**The pen signs.** Every animal pen has a sign beside its gate
(`scripts/world/pen_sign.gd`, the list `PENS`): two posts, a board of two
planks and a flat wooden cut-out of the animal on top
(`scripts/world/sign_shapes.gd`, hand-drawn outlines given a thickness in
code; `Icon` draws the same picture as "sign_hen" and so on). In every garden
they start fallen apart: the board hangs askew from one nail, worn and pale,
with loose tilted letters, the last one in the grass, and the animal has
slipped.

| Sign | Word | Stands by |
| --- | --- | --- |
| hen | h-e-n | the coop at home |
| pets | p-e-t-s | my pets' pen |
| pig | p-i-g | the sty's gate |
| horse | h-or-se | the paddock's gate |
| sheep | sh-ee-p | the sheepfold's gate |
| cow | c-ow | the cows' pasture |
| farm_hens | e-gg-s | the farm's hen house |
| farm_cows | m-i-l-k | the opening of the farm's cow meadow |

**Mend the sign** (hammer) starts `pen_sign_<id>`, the `build_word`
letters-in-order work (older children: no letter hints, two extra letters).
Letters that make one sound together share a tile ("sh", "ee"): the word is
written with hyphens in the activity, and is plain everywhere else. When the
board of letters closes the sign springs upright in a sparkle, and the pen's
animals come to the fence, say so and get a few hearts (with Less motion they
stay where they are and turn to look; the pets give their welcome home).
Then **Paint the sign** offers six colours (`scripts/ui/sign_paint_card.gd`;
one tap paints the sign and the little one on the card, and the sign gives a
small pop when the card closes). Facts: `pens.<id>.sign` (the day it was
mended) and `pens.<id>.sign_color`.

*The day 2 letter* asks for new boards for signs that are falling apart. Its
job at the bench (`home_animal_signs`) also sets `home.signs_day`; from then
on the hens' and pigs' signs (and an older child's cow) count as mended. A
tap on the home hen sign from day 2 starts the same job. The pig sign is delivered to Hannah’s farm. A garden from before
has `home.signs` without the day: there every sign is mended at its pen.

*Things I've Found* lists the signs mended and where the others are. The last
one earns a star. Pig, horse, cow, eggs and milk join the list when Farm Road opens.

*Another pen* needs a line in `PENS`, a cut-out in `SignShapes`, a copy of
`content/activities/pen_sign_sheep.json` with its id, word and picture, and
`PenSign.make(region, "<id>", at, turn, meet)` in its region: where nothing
worth seeing is just north of it, for from the play camera a sign hides what
is close behind (`tests/pen_signs.gd` checks this).

Pictures in `docs/screenshots/`: `signs_all.jpg` (all eight, broken above and
mended or painted below), `signs_letters.jpg`, `signs_mended.jpg`,
`signs_found.jpg`.

### What the child sees and does

**Which animals can come home.** One of each kind, eight kinds in all:

| Kind | Where she meets it today | When it can come home | Lives at home in |
|---|---|---|---|
| Cat | Already lives at the cottage (`home_region.gd`, the yard cat) | From the start. It is already hers; she only names it. | Its basket by the hearth, and the yard |
| Bunny | The cottontail in the clover (`meadow_friends.gd`) | After it has sniffed her shoes once (`Journal` "found" `meadow_rabbit`) | The hutch in the pen |
| Bird | The little bird by the fields (`discoveries/fields.gd`) or the bluebird chicks (`nesting_birds.gd`) | After she has fed it or the chicks have hatched | The bird house on the pen's tall post |
| Lamb | Valley and mountain lambs (`valley_region.gd`) | After petting a lamb | The straw shelter in the pen |
| Puppy | The village pug and the sheepdog | After petting either dog. A puppy comes home, not the neighbour's own dog | The kennel in the pen |
| Piglet | The pigs on the farm lane | After petting a pig. A piglet comes home | The straw shelter in the pen |
| Calf | The cows on the farm lane | After petting a cow | The little stall in the home pen |
| Foal | The horse on the farm lane | After petting the horse | The little stall in the home pen |

Adult cows, the horse, adult sheep and hens stay where they are. They are big
working animals with their own people (the hens already live at home and keep
their names Hetty, Dot and Pearl).

**Inviting one: one tap, no box.** She pets an animal as she does now (hearts,
sound, the one-line caption). If that kind is not home yet, a small picture
bubble rises beside the hearts: the cottage with a heart on it, no words.
While the bubble shows (about 8 seconds) the action button shows the same
picture and says "Come home with me" when read-aloud is on. One tap on the
animal or the button invites it:

- the animal hops, the bubble floats off toward home, and one caption says
  "The lamb will wait for you in your pen." (For a neighbour's young animal:
  "Mr. Silas says the lamb may live with you." No conversation opens.)
- If she does nothing, the bubble fades and nothing changes. The next time she
  pets that kind, it offers again. It never nags and never offers twice in one
  visit.

**The pen.** A low wooden paddock in the west yard, between the woodpile and
the orchard sapling crate, about 3 m by 3 m, centred near (−8.3, 0, 1.0) in
valley coordinates (home's origin is the valley's). The gate gap faces south
onto the path from the door to the pond (`valley_region.gd` path through
(−6.3, 0, 6.2) and (−9.0, 0, 6.2)). It is seen from the doorstep, and it stays
clear of the clover, the heart of fireflies, the sign bench, the coop and the
cottage's camera zone. The exact rectangle must be checked against `tree_a`
(−6.5, 0, −1.5), the lumber at (−5.6, 0, 1.2) and the saplings at
(−10.8, 0, 3.8). Fallback spot if it does not fit: south-west of the coop.

The pen is there from the first day, empty, with one blank sign on the gate
post, a water trough and a bunch of wildflowers: a quiet "who will live
here?". Building it from the start keeps the navigation mesh the same before
and after the first pet (navigation is baked once at load). Houses appear as
animals arrive: hutch, kennel, straw shelter, bird house on a post. Each house
has its name sign, made with the existing `CraftedProps.name_sign` art. The
gate is an open gap: nothing to tap to go in.

**Naming (for readers and pre-readers).** The first time she comes home after
inviting a pet, the pet waits at the gate and the blank sign glows softly.
Tapping the pet opens the pet card at its name page:

- Eight picture names, each a big tile with a drawn picture: Clover, Button,
  Honey, Pebble, Sunny, Biscuit, Snowdrop, Bramble (picked to avoid the
  villagers' and hens' names; one set for every kind). Tapping a tile says the
  name aloud (when read-aloud is on) and writes it on the sign behind the card
  at once.
- **My own name**: a letter tray of big A–Z tiles in order (tap a tile, it
  says the letter's sound when read-aloud is on), with backspace and the
  device keyboard as an alternative, like the nickname field in
  `character_creator.gd`. Cleaned by `ChildProfile.clean`, 12 letters at most.
- Leaving it unnamed is fine. The sign then shows the kind ("lamb"), as the
  existing animal signs do.

**Names stay on the device.** A typed name is display only, like the
nickname: on the sign and the pet card, never in narration, the bedtime
prayer, journal text, Parent Garden reports or the family picture post. It
lives in the garden's save and in family backups a grown-up makes, nowhere
else. Picture names are ordinary game words and may be spoken (for example
"Thank you for Clover" at bedtime).

**How they look (cat, bunny, bird).** The pet's Looks page. Every choice applies
at once on the big picture and on the animal itself, like the dress-up peg:

| Kind | Coat (4) | Markings (3–4) | Extra |
|---|---|---|---|
| Cat (`AnimalModel` "cat") | ginger (today's), grey, black, cream | none, white socks, white bib, tabby stripes | collar in 5 colours with a gold bell |
| Bunny (`meadow_rabbit.gd`) | brown (today's), grey, white, black | white blaze (today's), band, spots | ribbon bow in 5 colours |
| Bird (`AnimalModel` "bird") | bluebird, robin, canary, dove | none, wing bars, little crest | rides on top of the hair or the hat |
| Lamb, puppy, piglet, calf and foal | four coats each | plain, socks, blaze or patches | five collar colours or none |

Colours come from `Palette` names, with a few added if needed. Markings are a
few more primitives baked into the same joint meshes (`StaticBatch.bake_accessories`),
so the draw count does not grow. Young pets have their own mesh and rig in `young_pet.gd`. The large animals share one head detail mesh per species in `farm_faces.gd`.

**Walk with me.** Tap the boots and the patch turns teal with a tick.
It says “Walking with me” and “Tap to stay home”. A second tap has
the pet stay home. The page stays open.

- **One pet at a time.** Choosing another sends the first one home.
- **Pathing.** The pet asks the navigation map (`NavigationServer3D.map_get_path`,
  as `Player` does) for a path to a point about 1.4 m behind the child, every
  0.4 s or when she has moved a metre. It trots faster when far behind. Today's
  `Wanderer._follow` walks in a straight line and stops at the valley's
  bounds; the pet follower replaces that for pets only. If it falls more than
  18 m behind or has no path, it fades out and reappears just behind her.
- **Travel.** Map travel, road gates and the parade: the pet arrives with her
  at the arrival anchor. In the parade it walks at the very end.
- **Indoors.** In the cottage it comes in and settles on the rug or in its
  basket. At the doors of separate rooms (bakery, library, workshop and the
  other `RoomRegion`s) and at the chapel it sits by the door outside and joins
  her when she comes out. The chapel stays quiet.
- **During jobs and talks** it sits a step away, outside the activity's view,
  and never blocks a tap target or the camera.
- **Bird** rides on top of her hair or hat (`perch_position()`, beside
  `CharacterModel.hand_position()`), hopping off to a fence or branch when she
  sits.
- **Bedtime.** When she rests, the pet goes home. Her choice is kept: next
  morning the pet is waiting on the doorstep and comes along.
- **Less motion.** The pet glides at a steady pace with no hops, jumps or
  fades; it simply appears behind her after travel. Bird stays still on her
  head.

**Parent Garden switch.** In Parent Garden → Settings → Play, a check box:
"Pets may walk with my child" (on by default). It is a per-child setting
(`Settings.PERSONAL`, stored as `family.settings.pets_follow`). When off, a
walking pet goes home and the card shows no "Walk with me" button. The pets,
names and looks stay.

**Letting a pet go back.** The pet's own page has a small button, "Hold: back to
its first home", away from the big ones; it must be held for two seconds (like
the existing parent hold). Then My pets shows again and says so. The animal is
still out in the world to pet again. (Open question 1.4.)

### Save format

Flat WorldState facts, so letters and conditions can use them
(`exists`, `equals`). No schema bump: missing facts mean "no pets yet".

| Fact | Value |
|---|---|
| `pets.<kind>.since` | Day it came home (int). Its presence means "at home". The cat is at home without one. |
| `pets.<kind>.name` | Cleaned name, or a picture-name id such as `@clover` |
| `pets.<kind>.coat`, `.marks`, `.extra` | Ids from fixed lists; unknown values fall back to defaults |
| `pets.walking` | The kind walking with her, or `""` |

`<kind>` is one of `cat`, `bunny`, `bird`, `lamb`, `puppy`, `piglet`, `calf`, `foal`.

**Old saves.** Nothing is moved in for them. Animals she has already petted
(`animals.<kind>.petted_day`) offer the bubble the next time she pets them.
The home cat is hers from the first load, unnamed. On load, names are cleaned
again and unknown ids reset, so a hand-edited or damaged save cannot break the
pen. `Region._on_fact_changed` must treat `pets.` facts as scenery facts so the
pen rebuilds.

### Performance on a tablet

Today's home view is about 258 draw calls on Low and 272 on Medium
(`docs/TABLETS.md`); the garden view is the heaviest at 789–912.

- At most eight pets (cat plus seven in the pen) and one follower.
- The bunny and the bird are baked per joint (a handful of draws each). The
  five little farm companions are skinned, and their bones already sleep off screen
  (`FarmAnimal` uses `VisibleOnScreenEnabler3D`).
- The pen's fence and houses are merged with `StaticBatch.merge`; pen animals
  stop drawing beyond 30 m, like the signs (`World.LABEL_RANGE`).
- Target: no more than 30 extra draw calls in the home view with a full pen,
  and no more than 10 extra anywhere for the follower. Add a "home, full pen"
  view and a "garden with a follower" view to `tools/perf_probe.tscn` and
  record them in `TABLETS.md` before and after.

### Extends

`animal_moments.gd` (the invite after `pettable`), `meadow_friends.gd`,
`discoveries/fields.gd`, `nesting_birds.gd`, `wanderer.gd` (pen pottering),
`home_region.gd` (pen, basket), `crafted_props.gd` (signs), `animal_model.gd`
and `meadow_rabbit.gd` (coats and marks), `farm_animal.gd` (young sizes: lamb
already exists; puppy and piglet at a smaller scale), `character_model.gd`
(where the bird rides), `settings.gd` and `parent_panel.gd` (switch),
`bedtime_panel.gd` (picture names only), `dress_up_panel.gd` (pattern for the
live card). New: `scripts/world/pets.gd` (who is home, the pen),
`scripts/world/pet_follower.gd`, `scripts/ui/pet_card.gd`.

### New content

All procedural, in the existing primitive style: fence, hutch, kennel, straw
shelter, bird house, trough, basket, collar and bell, eight name pictures in
`Icon`. Captions for the invite and the welcome. No new sounds: purr, dog,
sheep, pig and hen sounds already exist (CC0).

### Tests

New `tests/my_pets.gd`: the invite appears once per visit and only for a kind
not at home; one tap invites; nothing changes if ignored; the pen and houses
match the facts after reload; names are cleaned and typed names never reach
`AudioService.narrate`, journal text or the family post; unknown coat ids fall
back; only one pet walks; the Parent Garden switch sends it home and hides the
button; the follower keeps a path through the garden gate and the stone bridge
(reuse the three approaches in `touch_routes.gd`); it waits outside rooms and
the chapel; Less motion has no hops; a save without `pets.` facts loads with
the home cat only. Add the pen rectangle to `path_clearance.gd`.

### Size

**L** overall: cat naming, looks and walking **M**; pen, invite and the other
five kinds **M**; follower pathing and room/travel cases **M**.

### Open questions for the owner

1.1 Answered on 31 December. Calves and foals may come home, their grown animals stay at the farm.
1.2 For neighbours' animals, is "a young one comes home, with the owner's
blessing in one caption" right, or should the very animal she petted come?
1.3 Is the west yard the right place for the pen, or would you prefer it
beside the coop?
1.4 Should a child be able to send a pet back at all?
1.5 Are the eight picture names good? Any you would add or drop?

---

## 2. Piano

### What exists

The music tile in the backpack opens `toy_keyboard_panel.gd`: eight rainbow
keys C to C plus five black keys, piano or bells, fun sounds (drum, clap,
whistle, animals), and a songbook of 12 songs. A chosen song already glows the
next key with a gold arrow, and Listen plays it. Free play exists. Songs are
12–27 notes long and live as constants in `toy_piano.gd`; finishing one opens
the next (`music.songs.<index>` facts). The floor piano by the orchard
(`floor_piano.gd`) plays notes when she steps on them.

### What the child sees and does

**Longer songs, in lines.** A long song is split into lines of 6–12 notes.
The staff shows one line at a time with the words under the notes, one
syllable per note, so she sees what she would sing. Finishing a line slides
the next one in. A row of small stepping stones above the keys shows how far
through the song she is (no numbers, nothing to beat). A song is 25–80 notes;
at a 5-year-old's pace that is one to three minutes.

**Songs to add.** All public domain or traditional, arranged to fit the
keyboard (C to C, a black key where needed). Words only where they are old
enough to be safe; otherwise the tune alone.

| Song | Why | Notes (about) |
|---|---|---|
| Twinkle, Twinkle (whole song, with "Up above the world") | Extends today's 14-note version | 42 |
| Mary Had a Little Lamb (both halves) | Ties to the lambs | 26 |
| Ode to Joy / Joyful, Joyful (whole tune) | Extends today's 15-note version | 62 |
| Old MacDonald (in F) | The animal buttons join in: the glowing "key" for "moo" is the cow button | 50 |
| Bingo | A dog song; claps replace letters, using the clap button | 40 |
| Jesus Loves Me (Bradbury, 1862) | A first hymn | 50 |
| Amazing Grace (in F, verse 1) | Fits C to C with white keys only | 30 |
| This Little Light of Mine (traditional) | Ties to the firefly jar | 45 |
| Away in a Manger (Kirkpatrick, 1895) | For December days | 45 |
| All Things Bright and Beautiful (Monk, 1887) | Creation, for spring | 50 |
| Michael, Row the Boat Ashore (traditional) | Simple and repetitive | 30 |
| Brahms's Lullaby (1868, tune only) | For bedtime | 40 |

Hold back anything whose words or arrangement are less than 100 years old or
of unclear origin (for example "Morning Has Broken": the Bunessan tune is
traditional, the 1931 words are not yet free everywhere).

**Play-along modes.** Three ways in, chosen by picture buttons:

- **Follow the glow** (today's mode, kept): the next key glows; she can take
  as long as she likes.
- **Magic keys** (new, for the youngest): any key plays the right next note.
  The glow still shows the right key, so she learns where it is, but she
  always hears the tune. This is the best fit for a 5-year-old on a trackpad.
- **Play together** (new): the game plays a soft bass and waits on each beat
  until she plays the glowing key, so the song sounds whole without any
  timing pressure. Bass lines use the same format as `MusicBox.TUNES`.

**Free play** stays as it is, and gains **sliding**: drag a finger or the
pointer across the keys to play each one (a glissando).

**My tunes (recording).** A round "remember my tune" button with a bird on
it. Tap it, play, tap it again. The bird sings it back. Up to six tunes are
kept, each up to 64 notes or 30 seconds, shown as little picture cards (a
bird, a flower, a star ... that she picks; no titles to type). Her latest
tune can become the cottage porch chime (passive moment 8) and can be sent
on the family picture post.

**Touch, trackpad and keyboard.**

- Touch: keys at least 64 px wide even on the largest text size; sliding as
  above; two fingers can play two notes (handle `InputEventScreenTouch`
  directly, because Godot's emulated mouse gives only one pointer).
- Trackpad and mouse: keys light on hover; a press plays at once.
- Computer keyboard: the home row plays the white keys
  (A S D F G H J K = C D E F G A B C), with W E T Y U for the black keys, and
  Space plays the next glowing note. A small picture card shows this once on a
  computer.
- Floor piano: when a song is chosen in the songbook while she stands on the
  floor piano, the next floor key glows too, so she can play the tune with
  her feet.

### Extends

`toy_piano.gd` (song data moves out to `content/music/songs.json` with notes,
rhythm, words per note, lines, source and licence note), `toy_keyboard_panel.gd`,
`floor_piano.gd`, `music_box.gd` (bass and the porch chime), `family.gd`
(a "tune" gift). New notes outside the 23 prepared keyboard notes are prepared
when the panel opens (`ToyPiano.prepare_note`), so the first press never waits.

**Keep the song indices.** `music.songs.<index>` facts use the position in
today's list. The first 12 entries keep their order; new songs go after them.
If songs move to ids later, add a one-time fact migration.

### New content

Twelve arranged songs with words and lines, each with a source note in the
data and in `docs/design/THIRD_PARTY_ASSETS.md`. Song pictures drawn in `Icon`.
No recordings: notes are made in code as today.

### Tests

New `tests/toy_keyboard_songs.gd`: every note is on the keyboard; rhythm,
words and notes have the same length; lines cover the song; each song has a
source; the first 12 names and indices are unchanged; magic keys advance on
any key; play-together waits; keyboard keys map to notes; sliding plays each
key once; a recording round-trips through the save and is capped; the
content validator checks `songs.json`.

### Size

**M**: songs as data with lines and words **S**; new songs **S** (arranging and
checking each); magic keys and keyboard keys **S**; play-together **S–M**;
recording **S–M**; sliding and two-finger touch **S**; floor piano glow **S**.

### Open questions for the owner

2.1 Are the songs right, and should hymns be mixed into the songbook or kept
on their own page?
2.2 Should magic keys be the default for the "Younger" work level?
2.3 Is a wider keyboard (adding low G, A and B) worth it for songs that dip
below middle C, or should every song be arranged to fit C to C?

---

## 3. Fireflies in the evening

### What exists

`firefly_clearings.gd`: on clear, warm evenings, standing still at one of
three spots (the clover by the cottage, the four seed beds, the prayer garden
bench) gathers 30 lights into a heart, a flower or a cross. One batch of 90
lights, no lamps or shadows. The first time each picture forms, a journal
memory is written. Crickets come up at dusk. Fireflies also drift over the
grass in `valley_air.gdshader`.

### What the child sees and does

**The jar.** On the first clear evening after day 5 (or whatever day the owner
picks), a jar with a cloth lid stands on the cottage windowsill. From then on,
on any evening when fireflies are out, she carries it outdoors automatically
(held with `hand_position()`); it goes back on the sill indoors. No button.

**Gentle gathering and counting.** At any of the three spots, once the picture
has formed, one firefly at a time drifts from the picture into the jar, about
every 1.5 seconds while she stays near. Each one rings the next note of a
rising scale on the bells (C, D, E ... up to the tenth note). A small numeral
shows beside the jar for a moment, and when read-aloud is on it softly says
the number. The jar holds ten. Moving away keeps the ones she has. There is
no total, no goal and nothing to fill.

**What the jar does.**

- **Lights the way home.** The jar glows (unshaded, no real lamp). Six small
  lantern posts along the path from the clover to the door and the pen light
  as she passes with a jar that has fireflies in it, and stay lit that
  evening.
- **Lights the pen.** Walking into the pen with the jar: the pets come to her,
  then lie down in their houses: goodnight for the animals.
- **Letting them go.** Tap the child (or stand still at the cottage door for a
  few seconds) and the fireflies rise in a slow spiral, make a small star for
  a moment, and scatter back to the clover. The first time, a journal memory:
  "I let my fireflies go. They made a star." At bedtime any still in the jar
  are let go by themselves ("They flew home to the clover."), so no firefly is
  ever kept overnight.

**A hint of where to go.** On an evening when a spot has not yet made its
picture, a few of the grass fireflies drift ahead along the path toward it.
No arrow, no caption.

### Extends

`firefly_clearings.gd` (send dots to the jar, release), `shaders/firefly_clearings.gdshader`
(a jar mode for up to ten dots), `shaders/lantern.gdshader` (path posts),
`valley_air.gdshader` (drift ahead), `player.gd` / `character_model.gd`
(held jar), `toy_piano.gd` (scale notes), `pets.gd` (goodnight), `bedtime_panel.gd`
(release line).

### New content

Jar and lid, six lantern posts, all procedural. No new sounds.

### Save

`fireflies.jar_day` (the day the jar arrived) and `fireflies.let_go` (journal
memory id). The number in the jar is not saved; it empties at bedtime anyway.
Free days keep storing only the day of sunset.

### Tests

Extend `tests/firefly_clearings.gd`: no jar by day, in rain, in snow or in
winter; the jar fills only while she is near and still, at most ten; notes
rise; Less motion puts fireflies in the jar without the flight; release and
bedtime empty it; the clearings' batch stays at 90 instances and the jar adds
one small batch; lantern posts stay lit until morning; nothing processes by day.

### Size

**M**: jar and counting **S–M**; lights on the path and in the pen **S**;
release and the star **S**; drift-ahead hint **S**.

### Open questions for the owner

3.1 Is gathering fireflies in a jar fine for your family, given that they are
always let go the same evening?
3.2 Should the count be spoken, or only rung as notes?
3.3 Which day should the jar first appear?

---

## 4. Stained glass

### What exists

At the chapel easel (`rose_window.gd`, `rose_window_panel.gd`) the child
paints the 8 petals of a rose window in 6 colours, with Undo, Back and Keep
it. The one saved design (`chapel.rose_window`) shows in both chapel windows,
and its coloured light falls on the floor (`stained_light.gdshader`). Touch,
arrow keys and read-aloud all work and are tested (`rose_window_review.gd`,
`glass_selection.gd`).

### What the child sees and does

**More shapes.** Picture buttons at the top of the workshop choose a window:

| Shape | Panes | Fits |
|---|---|---|
| Rose (today's) | 8 petals | Chapel, cottage |
| Daisy rose | 8 petals, a centre, 8 small outer leaves (17) | Chapel, cottage |
| Sun | a centre and 12 rays (13) | Chapel, cottage |
| Arched window | 12 diamond panes under an arch (13) | Cottage |
| Picture windows: dove, heart, fish, lamb | 6–10 panes each | Cottage (later batch) |

All are drawn by the existing shader family with a shape setting, so the
tap areas follow the same maths as the drawing (as `Petal._has_point` follows
`rose_pattern.gdshaderinc` today).

**More colours.** 6 → 10: add clear white, sky blue, orange and deep green.
Each checked for contrast against the lead lines.

**Patterns.** Per window, a glass texture: smooth, rippled, bubbly (seeded
glass) or streaky, using `patterns.gdshaderinc`.

**Tools that feel magic and save taps.**

- **Mirror** (on by default for the Younger work level): painting one pane
  paints its matching panes too, so a few taps make a balanced window.
- **Fill a ring**: tapping the centre with a colour fills the ring around it.
- **Start fresh**: all panes clear white.
- Undo, Back and Keep it as today.

**My windows.** A row of up to eight saved windows, drawn live by the preview
shader (no images stored). Tap one to open it, or "New window". Today's chapel
design becomes the first window in the row on first open.

**Hanging a window where light comes through.** From a saved window, two
picture buttons: "Chapel" (round shapes only) and "My cottage". The cottage
gets a new small round window in its sunny wall; its sunbeam
(`window_light.gd`, the cottage sun) takes the window's colours, so pools of
colour move across the floor during the day and fade at dusk. A third option,
"Give to Miss Miriam", hangs it in her cottage window; she smiles at it on the
next visit, without a conversation.

**A second workshop at home.** A small easel by the cottage window, so she
does not need to walk to the chapel to design.

**Sharing with the family page.** The family picture post (`family_post.gd`)
gains a "window" picture. The card carries the shape, the pane colours and the
texture as short ids, checked against the fixed lists when read. A sibling's
garden on the same device draws it with the preview shader. Parent Garden's
week page shows windows made that week among the postcards. Nothing leaves
the device.

### Save

| Fact | Value |
|---|---|
| `glass.windows` | Up to 8 entries `{shape, panes: [colour ids], texture}` |
| `glass.hung.chapel`, `glass.hung.cottage`, `glass.hung.miriam` | Index into `glass.windows`, or absent |
| `chapel.rose_window` | Kept and still written when a rose hangs in the chapel, so older code and saves keep working |

Migration: if `glass.windows` is absent and `chapel.rose_window` exists, the
first open builds `glass.windows` from it and hangs it in the chapel. Bad or
unknown entries are skipped, as `Rose.design()` does today.

### Extends

`rose_window.gd`, `rose_window_panel.gd`, `shaders/rose_pattern.gdshaderinc`,
`rose_preview.gdshader`, `rose_glass.gdshader`, `stained_light.gdshader`,
`window_light.gd` and `sunbeam.gdshader`, `regions/cottage.gd`, Miss Miriam’s
thatched cottage on the chapel path (see `discoveries/bluebird_seed.gd`), `family.gd` and `family_post.gd`,
`parent_panel.gd` (week postcards).

### Tests

Extend `tests/rose_window_review.gd` and `tests/glass_selection.gd`: for every
shape, each pane's tap area matches its drawn area and every pane is reachable
by touch and arrow keys; mirror and fill paint the right panes; the book holds
at most 8; migration from `chapel.rose_window`; damaged entries are skipped;
the cottage light takes the hung window's colours and is off at night; a
window card from the family post with unknown ids is refused; Back still
leaves saved glass untouched.

### Size

**L** overall: colours, mirror, fill, start fresh **S**; the windows book and
migration **S–M**; cottage window, light and home easel **M**; the three new
geometric shapes **M**; picture windows **M** (later); family post card **S**.

### Open questions for the owner

4.1 Which shapes first? (Suggested: daisy rose and sun, then the arched
cottage window, picture windows later.)
4.2 Is "Give to Miss Miriam" welcome, or should windows only hang at home and
in the chapel?
4.3 Should the chapel window be changeable on any day, or kept for Sundays?

---

## 5. Passive joy

Small cheerful moments that need no tap, open no card and mostly show no
caption: just movement and sound. Shared rules:

- One moment at a time, with a pause of about 45 seconds between any two, so
  they stay special and never stack.
- Each has a Less motion version (a still pose or a sound) and respects
  weather, season and time of day.
- No journal entries, except at most one gentle "found" memory the very first
  time for a few of them.
- Nothing blocks walking, the camera or a tap target. Nothing is counted.

| # | Moment | Where and when | Builds on | Size |
|---|---|---|---|---|
| 1 | **Welcome home.** The pets and the hens trot to the nearest fence and the cat comes to the door. | Arriving within about 8 m of the cottage after being away; once per return | `pets.gd`, `wanderer.gd` `visit()` | S |
| 2 | **A butterfly on the hat.** The blue butterfly lands on her hat or shoulder and opens and closes its wings; flutters off when she moves. | Standing still for 4 s among flowers she has grown, on clear warm mornings | `bloom_visits.gd` landing points, `character_model.gd` head point | S |
| 3 | **A sparrow keeps her company.** A small bird hops along the fence posts a little ahead of her. | The path between the cottage fork and the garden gate, mornings; once a day each way | `AnimalModel` "bird", `Wanderer` hop gait | S–M |
| 4 | **A pet curls up when she rests.** The walking pet lies down beside her seat; the cat kneads and purrs, the puppy sighs, the bird tucks its head. | Any seat: bench, grass, table, pew (outside the chapel, the pet is at the door) | `rest_spots.gd`, `nature_seats.gd`, `Main.take_seat`, `pet_follower.gd` | S |
| 5 | **Morning stretch.** The cat stays in its basket, stretches once the letter is read, and goes out with the child; another walking pet waits on the doorstep wagging. | Each morning on waking | `home_region.gd`, `pets.gd` | S |
| 6 | **Lambs at play.** Lambs spring into the air and the flock baas as she walks past the fold. | Spring mornings, passing the sheepfold without stopping | `FarmAnimal.hop()`, `valley_region.gd` | S |
| 7 | **Ducklings.** A duck and four ducklings paddle in a line; when she sits by the pond they paddle over and circle. | The pond, dry days; sitting at "Sit by the pond" | New procedural duck (like `AnimalModel` birds), `nature_seats.gd` | M |
| 8 | **Her tune on the porch chime.** A small wind chime by the door plays the first line of the last song she finished, or her latest recorded tune. | Leaving the cottage in the morning; not on rainy days | `toy_piano.gd`, new chime prop, `music_box.gd` (leave room) | S |
| 9 | **Dandelion clocks.** Walking through a clump of seed heads sends seeds drifting. | Clover and meadow patches, late spring and summer, dry days | `valley_air.gdshader` petals or a small batch | S–M |
| 10 | **A frog plops in.** A frog on a lily pad plops into the water with rings when she steps close, and is back next time. | Pond edge and jetty, warm days | `stone_skipping.gd` sounds and rings, `water_ripples.gd` | S |
| 11 | **Rainbow morning.** A faint rainbow over the valley; the birds sing a little louder. | The first hour of a dry morning after rain | `weather.gd`, sky shader in `evening_sky.gdshaderinc`/`daylight.gdshaderinc` | M |
| 12 | **A wave from a window.** Rosie, Pip or Tom waves from a lit window. | Dusk in the village, once per evening | `window_light.gd`, `villager_motion.gd` greet | S–M |

**Tests:** new `tests/passive_joy.gd` checks for each moment: it starts only in
its place, weather and time; it needs no input; it never changes the saved
position or opens a panel; at most one runs at a time; Less motion uses the
still version; off-screen moments do no per-frame work.

**Size:** **M** for the first batch of six (1, 2, 4, 5, 6, 10), **M** for the
rest.

### Open questions for the owner

5.1 Which of these 12 would she like most? Pick six for the first batch.
5.2 Any moment that would distract during a job and should wait until the
job is done?

---

## Suggested build order

Each step is its own commit on a branch, tested headless, measured with
`tools/perf_probe.tscn` where it adds anything to draw, and published only
when the owner says.

1. **The cat is hers** (after group A lands): pet card with names and looks,
   walk with me, the follower, the Parent Garden switch, and passive moments 4
   and 5. This proves the card, the follower and the setting on one animal.
2. **Piano, part one:** songs as data with lines and words, magic keys,
   computer keys, the floor piano glow, then the first six new songs.
3. **The pen and the invite** for the bunny, bird, lamb, puppy and piglet,
   with moment 1. Measure the full pen.
4. **Passive joy, first batch:** moments 2, 6 and 10 (plus whatever the owner
   picks).
5. **Firefly jar**, lights on the path and in the pen, letting them go.
6. **Stained glass, part one:** colours, mirror, fill, the windows book, the
   cottage window and its light, the home easel.
7. **Piano, part two:** play together, recording, the porch chime (moment 8),
   the rest of the songs.
8. **Stained glass, part two:** new shapes, Miss Miriam's window, the family
   post card.
9. **Passive joy, second batch** and the picture windows.

Rough total: two to three weeks of focused work, with the pets and the piano
giving the most joy soonest.
