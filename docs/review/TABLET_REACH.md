# A child’s view of The Good Garden

The first comparisons show the game at 1280 × 720. The isolated screens have a plain background where the village usually appears. The shelves and morning letter use the largest text setting. The conversation and sorting examples use the younger reading level at its usual size.

## Can I see what I can do?

| Before | After |
| --- | --- |
| ![The last reply to Brother Elias is off the edge](touch/reply-before.jpg) | ![Three replies, with room to decline](touch/reply.jpg) |
| ![The task is below the opening letter](touch/letter-before.jpg) | ![The bean and its destination stay beside Show the way](touch/letter.jpg) |
| ![A second More arrow appears beside the chapel shelf and two titles are clipped](touch/chapel-before.jpg) | ![Four complete stories and one set of page controls](touch/chapel.jpg) |
| ![Book titles disappear behind the footer](touch/books-before.jpg) | ![Three readable titles under their covers](touch/books.jpg) |

Short replies can still sit together. Longer ones stack, so a child can always see the option to wait. On a long morning letter, the picture and next job stay above the buttons while the words turn a page. The illustrated **More** and **Up** arrows remain on long pages, including the journal collection and grown-up settings.

## Can I see the whole name?

The six pockets below are open for this check at 688 × 387. In play the map and family pockets still follow progression and family permissions. Each name fits between the brass studs. The entire pocket stays tappable, including its picture.

| Before | After |
| --- | --- |
| ![The Calendar caption touches the studs](touch/backpack-before.jpg) | ![All six names clear of the studs](touch/backpack.jpg) |

## Can I pick the right piece?

| Before | After |
| --- | --- |
| ![The catch is piled up with pieces covering each other](touch/catch-before.jpg) | ![Fish, crabs and shells spread over the cloth](touch/catch.jpg) |
| ![Some scoops extend below the table](touch/scale-before.jpg) | ![A two-row tray holds every scoop](touch/scale.jpg) |

Tap a piece, then its destination. A soft ring shows the places to try. Tapping a scoop already on the scale takes it back. That works with coins and shopping baskets too. Try a different word by tapping it and the word it replaces. Dragging still works.

| Things to try | |
| --- | --- |
| ![The ladybird notebook and answer buttons](touch/notebook.jpg) | ![Ten seed packets together](touch/seeds.jpg) |
| Point at the ladybird to move the glass. | Find all ten seed pictures at once. |
| ![Calendar with both weeks visible](touch/calendar.jpg) | ![Stained glass and six paint colours](touch/glass.jpg) |
| Tap next week to peek at a day. | Pick a colour and touch a petal. |

## How to check a change

Run this with Godot 4.3 on a display or under Xvfb. Repeat at 960x720 and 1280x684. The tool uses a test garden. Windowed layout matters because headless rendering can report different font metrics and viewport sizes.

```sh
godot --path . --resolution 1280x720 --fixed-fps 30 --disable-render-loop res://tools/tablet_layout.tscn
```

- At each size the scan opened 218 activities and 15 variations at both learning levels and two text settings. It checked 2,736 introductions and starting step layouts, plus 496 conversation panels from 124 entries. It flags small or clipped buttons, pieces with centers outside the board, neighboring pieces covering those centers and conversations beyond the screen. Illustrated story figures have separate hit masks.
- A separate menu pass checked 55 views at both text settings across all three sizes, including each book page, four chapel shelves, character creation, the map, settings and Parent Garden. Another eight views included family gifts, notes, sign painting and the songbooks. All 216 invitations were opened and reopened at both text settings at 16∶9. Of the 216 first openings at maximum text, 160 fit on one page. Longer letters retain paging.
- The main test suite includes 20 pointer checks in `tests/child_touch.gd`. Try a wrong move before a correct one. Check the money and measuring pieces, the spacing stick, rotating shapes and the directions map. Tap the jug, hold a glass and release at the line. Switching apps during a hold should stop the pour.
- In touch-enabled Chromium, a vertical swipe starting on **Less motion** moved the page without flipping the setting. A tap on its words toggled it. The eight effects and thirteen keys each produced audio by touch and by mouse.

The scan checks layout and selected input paths. It does not play through every possible response, family configuration or saved garden. The next useful check is on a physical tablet with a child, especially the densest coin trays and a letter containing a long note from home.
