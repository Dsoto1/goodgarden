# Art updates: the list

For whoever does the next art pass (the owner calls them Astra). The feeling to
aim for: [Art direction](design/ART_DIRECTION.md). Ask the owner first: some of
it they have talked over with the artist, and not all of that is written here.

**24 December** — [The scrapbook and the village](review/SCRAPBOOK.md). The new watercolours in `assets/storybook/moments.webp` are original AI-generated illustrations. The positions in the 3 × 3 sheet are bluebirds, ladybirds, bread, bouquet, parade, chapel, fish, fireflies and pets. The journal also uses the four existing paintings and the activity cards.

**Start from the newest version.** Five updates went straight to `main` on
2026-12-22 while a round of playtest work was under way in the same files. All
five are in this version, but fitting them together cost time. Take the branch
named at the top of the [handoff](../HANDOFF.md), and let one person at a time
change `scripts/ui/`.

## Painted already

`5b4b0de` ([pictures](review/STORYBOOK.md)), `5b596c1` and `d3963d6`
([pictures](review/OPENING_THE_GARDEN.md)): the loading pictures, the backpack,
letters, the journal, ten portraits, the calendar, the family tree, the orchard
behind a pet's name, the title in summer and at Christmas, the pause menu,
settings, Parent Garden, seeds, the library, the chapel's stories and figures,
75 icons, and new models for the kitten, the bunny and the bird. Then `eedd5c1`
([pictures](review/SATURDAY_AND_CHRISTMAS.md)): the Nativity in eight paintings
and the table icon. And `224aaa6` ([pictures](review/FRONT_GARDENS.md)): the
sign and the eight beds at the cottage door, and Miriam's potting shed.

**The music page** the owner asked for is among them: a clap that reads as two
hands, and the eight sounds as one family. The notes above the keys had been cut
off by the layout. They sit whole on a stave of five lines now, each in its true
place, so keep those places.

## Still in the old look

None of this has been asked for yet. In the order a child meets it:

1. **`hand`**, a circle on a stalk. It stands for "do this" wherever no better
   picture fits, so it is the most important one left.
2. **Pages on a plain card:** the map, dressing up, the questions with a yes and
   a no (`confirm_card.gd`), bedtime, and My gardener (the mirror).
3. **My pets in winter.** The six pictures show snow, and the orchard behind the
   page is still in summer. A winter `meadow` would do it.
4. **The lamb, the puppy and the piglet** are farm models with flat faces, next
   to a round-eyed kitten.
5. **My pets, the drawn parts:** the child with a pet on **Walk with me**, the
   name board, the palette and the small animals on **Looks**
   (`pet_figures.gd`, `pet_tiles.gd`). They are drawn in code because they take
   on each pet's coat and collar.
6. **The rest of the icons:**

![The icons that are still drawn in code](screenshots/icons_to_paint.jpg)

The wooden animals on the pens' signs (`scripts/world/sign_shapes.gd`) can stay:
the same outlines are cut from wood in the valley, and the page where the child
paints a sign shows the very sign that stands outside.

## How a picture gets in

**An icon** goes on a sheet: 400 × 400 pixels, five by five, with a clear
background (`assets/storybook/keepsakes.webp`, `village.webp`, `play.webp`).
Write its name in the same place in `Icon.STAMPS` (`scripts/ui/icon.gd`). Leave
four pixels of air round each one: the windmill's sails had reached into the
square above and showed as two dashes under the letter blocks.

**A page** is one picture, 1280 × 720 or smaller, opened with
`painted_page(width, "piece")` (`scripts/ui/modal_panel.gd`). Leave room for the
largest text size and for a tablet's shape (4:3 shows more of the top and
bottom). The first time a page opens, a browser stops for 20 to 50 ms to read
its picture, so no bigger than it has to be. After that the picture stays read
(`storybook.gd`, up to 3 MB each). One that a child sees every day belongs in
`EVERYDAY` there: it is read while the loading picture is still up.

**Drawn in code** is still right for anything that changes its colour or has to
stay crisp at every size: `Icon.draw(ci, kind, rect, color)`, `c` the middle of
the square, `s` its side, the ink `#5a3d28`.

Keep the names. The content files, the letter's jobs, the journal's stamps and
the guide bird all look pictures up by name.

Anything not made for this game must be CC0 and be listed in
`assets/third_party/manifest.json`. Ask the owner before spending any credits.

## See it, then check it

```
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/icon_sheet.tscn -- --out=/abs/dir [--only=clap,drum]
```

This draws every icon by name, large and at button size, in a few seconds.
Without `xvfb-run` on a computer with a screen. `tools/board_gallery.tscn`
shows the activity boards the same way.

After a change run the tests (README), and look at the music page and one day's
letter at the largest text size and on a tablet's shape (`--resolution
1180x820`).
