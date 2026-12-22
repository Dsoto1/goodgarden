# Art updates: the list

For whoever does the art pass (the owner calls them Astra). The owner has
talked some of it over with them already, and not all of that is written down
here, so ask the owner first. The feeling to aim for:
[Art direction](design/ART_DIRECTION.md).

## 1. The music page (the owner's request, 2026-12-22)

> "the clap icon looks very odd. will have astra take an art pass on this
> section."

![The music page](screenshots/music_page.jpg)

- **Clap** first. It should read as two hands meeting, even at 30 pixels.
- **The eight sounds as one family:** drum, clap, whistle, dog, cat, sheep,
  cow, hen. Drum and whistle have a dark outline, the animals have none. The
  sheep and the cow are white on cream and nearly vanish, the cat's tail isn't
  joined to it, and the cow's horns can't be seen.
- **The buttons on top** (piano, bells, songs, listen, free play), the keyboard
  itself, and the songbook's pictures (`ToyPiano.SONG_ART`).
- The notes were cut off along the top. That was the layout and is mended: they
  sit whole on a stave of five lines. Their places on it are true, so keep
  those.

Code: `scripts/ui/toy_keyboard_panel.gd`. The page opens from the
backpack, **Music**.

## 2. Others that look weak (from the icon sheet; not asked for yet)

- **`hand`** is a circle on a stalk. It matters most of these: it stands for
  "do this" wherever no better picture fits.
- **`moon`** is a yellow disc with a pale one over it, and the pale one shows.
  `sleep` in `calendar_icons.gd` is a true crescent.
- **`home`, `village`, `come_home`** have cream walls that melt into the paper.
- **`cow`, `lid`, `stone`, `paint`** are hard to tell at button size.
- Market goods without a picture of their own (ribbon, cloth, spice, honey, a
  scarf, rope) borrow another one in the Bellhaven stalls: a ribbon shows a
  flag. For honey there is already a jar, `name_honey`.
- New this round and drawn in a hurry: `keep` and `bring` (a crate, for saving
  a garden and bringing one in).

The newest pictures (backpack, drum, bells, Bible, clothes) have a dark outline
and rounded shapes. That is the look to bring the others to. The wooden animals
on the pens' signs have it too: hen, pig, horse, sheep, cow, a paw in a heart,
eggs and a milk can (`scripts/world/sign_shapes.gd`; `Icon` draws them as
`sign_hen` and so on). The plain `cow`, `sheep` and `hen` icons could borrow
their shapes.

## How a picture is made here

Icons are drawn in code, so they stay crisp at every text size and add nothing
to the download. `Icon.draw(ci, kind, rect, color)` in `scripts/ui/icon.gd` has
one entry for each name (`pet_icons.gd` and `calendar_icons.gd` have their
own). `c` is the middle of the square and `s` its side, and everything is a
fraction of `s`. The ink is `#5a3d28`, the paper `#fff5dc`.

They show at 30 pixels in a button, 48 beside a prompt, and about 60 on a tile.

Keep the names. The content files, the letter's jobs, the journal's stamps and
the guide bird all look pictures up by name.

A painted picture (SVG or PNG) is fine too where drawing in code can't do it.
Keep it small: loading time in the browser is what the owner's family minds
most. Anything not made for this game must be CC0 and be listed in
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
