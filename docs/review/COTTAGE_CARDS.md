# A place for the cat, a place for the bread

![The bed and quilt at the left wall, a letter to the left of the door and a loaf on its own stool to the right](cottage-cards/home.jpg)

In the morning, the cat lies in its basket until the child goes out, then heads around the letter desk to the door. Tap the blanket to change its color. The cat's name goes on the tag and the word the child spelled goes on the pillow. The day's letter, the baker's thank-you and the blanket each have their own touch target. The rug and the middle of the doorway stay open.

| Tap the loaf | Share it with the family |
| --- | --- |
| ![Mr. Tobias's loaf in a checked cloth](cottage-cards/delivery.jpg) | ![Three slices between the two place settings](cottage-cards/share.jpg) |

The loaf used to arrive inside the cat basket. After sharing it, the saucer used an old table location. The cottage layout in `scripts/world/regions/cottage_room.gd` now owns both delivery points, the basket and the supper table. The saucer sits on the front of the runner and follows the table when the garden reopens. The kitchen still uses the original journal entries and daily facts.

## Picture clues

![A tabby kitten beside the three letter spaces on the real spelling board](cottage-cards/spelling.jpg)

The older card renderer drew a second muzzle and paws over an already illustrated cat. Spelling, animal signs and picture matching now use the same complete illustrations. A child can still ask for a clue by tapping the little book. In quiet play the game shows the word.

![Contact sheet rendered with the in-game card and its clue button](cottage-cards/cards.jpg)

The sheets load when a card first calls for them. Each sheet is capped at 768 pixels across on import, giving each card 192 pixels per side. The atlas regions are square and shared, including the sign variants. Keep the thread accents on the web legible against dark teal when changing the background.

## Playtest

1. Give Mr. Tobias flowers. The next morning, read his note before the letter. Choose **Later**, tap the cushion, then share the bread. Try this with both place settings, water, groceries and a Christmas present in the room.
2. Reopen the same day. Expect one plate and no new basket. A day later, the plate should be gone. Check the kitten's path with normal and reduced motion.
3. Try the home sign activity and match the pictures in the library. Look closely at the ears, nose and paws and tap the book. Try a small picture of the spiderweb, too.
4. Check both pianos using the [tablet test](../TABLETS.md#playing-the-two-pianos).

The cottage and spelling screens are 1280 × 720 Godot captures on Low scenery. The cottage overview hides the HUD for inspection. The 32-card grid is a review view drawn by the same code as the game.
