# Opening The Good Garden

These are Godot 4.3 game captures from a fictional garden. The desktop menu includes a Close button. In the browser the child can use the extra room to see more of the illustration.

## Before the menu

The first picture appears while the engine downloads. The leaves grow with the download and a flower opens near the end. This Chromium capture pauses one file briefly so the middle of the download is visible.

![Opening the game in a 4:3 browser frame](porch/download.jpg)

The title screen switches to the full painting when the game is ready. After the child chooses a garden, the illustration stays in place as the village opens.

![Waking the hens in a saved garden](porch/waking.jpg)

The first download uses the same picture for everyone. Christmas Mode becomes available when Godot reads the device settings.

![Opening a Christmas garden in Godot](porch/winter-opening.jpg)

## At the gate

![A ginger kitten and a bluebird welcome the child to the garden](porch/menu.jpg)

![The same garden under snow when a parent turns on Christmas Mode](porch/christmas.jpg)

## Choose by picture

The chapel has four stories per page. The painting and the words are one button. Back and More turn pages in a loop.

![The first four chapel stories](porch/shelf.jpg)

![Storm, bread, children and Zacchaeus on the next page](porch/second.jpg)

![The chapel library with three different cloth covers](porch/library.jpg)

## The figures on the felt

The illustrations follow the same pieces children can lift, lay down, move and put away. Special poses follow the telling. Picking up a figure returns it to the child's hand as a movable piece.

![Jesus asleep in the boat](porch/calming_storm1.jpg)

![Jesus welcomes the children](porch/jesus_and_children4.jpg)

![The shepherd and the sheep in the pasture](porch/good_shepherd6.jpg)

![The manger in Bethlehem](porch/nativity4.jpg)

## Seeds, songs and pets

![Eight plant choices with pictures of what will grow](porch/seeds.jpg)

![Piano keys, instruments and animal sounds](porch/piano.jpg)

The cat on this page is the same 3D model that walks through the village. A child can change its coat, markings and collar. The village cat has stripes of its own.

![The kitten on the naming card](porch/cat.jpg)

![Choosing stripes and a blue collar](porch/tabby.jpg)

## Parent Garden

After the parent gate, the tabs and Done stay in reach while the page below them scrolls. Try This week and then Letters. The calendar, privacy settings, recovery flow and save format are unchanged.

The three-second hold now uses elapsed time so a slow frame cannot stretch the countdown. Lifting a finger early or switching apps clears the ring. This also applies to the one-second hold for returning a pet to its first home. A parent who has set a PIN still enters it as usual.

![The weekly page with two sample journal entries](porch/week.jpg)

![Adding a note to a morning letter](porch/letters.jpg)

## Tablet checks

- The 11 new compressed game textures total 1,781,450 bytes after import. Only the active title painting loads. Three shared icon sheets each contain 25 pictures. The 3D world skips rendering behind opaque pages. The pet preview uses its own small viewport.
- The dressed cat, rabbit and bird each use one mesh surface. The engine tests also check the cover mapping, figure choices, icon regions and seed pictures.
- In a 1152 × 648 Godot OpenGL capture with Less motion on, the closing scene of The Lost Sheep went from 1,254 draw calls during the first art pass to 817 after replacing stacked glows and drawing the sheep from a shared sheet. This compares two development builds. It does not measure tablet frame rate.
- Check on an actual tablet with default and maximum text. Open a garden, turn all four chapel pages, move and put away the figures, play quick notes and reopen a saved garden. Check long letters, the hold or PIN gate and the pet preview. The pictures here cover landscape 16:9 and 4:3 layouts.
