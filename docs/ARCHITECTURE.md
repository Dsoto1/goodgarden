# Architecture

How the vertical slice maps onto `docs/design/TECH_SPEC.md`, and the decisions behind it.

## Layout

```
autoload/            Services (one small file each, registered in project.godot)
content/             Authored data: activities, days, dialogue, invitations, real_world, world
scenes/              Thin .tscn shells: main, activity workspace, one scene per world region
scripts/
  main.gd            Title → game flow, UI layers, requests from the world ("main" group)
  activity/          ActivityDefinition, workspace, drag pieces, slots, piece art, primitives/
  world/             World, regions/, player, camera, interactables, zones, NPCs, mesh kit
  ui/                HUD, dialogue box, letters, journal, map, menus, theme
tools/               Content validator, screenshot tour
tests/               Headless test runner (unit + end-to-end)
```

## Services (autoloads)

| TECH_SPEC system | Autoload | Notes |
|---|---|---|
| GameState | `GameState` | Mode stack (TITLE, EXPLORE, DIALOGUE, ACTIVITY, REFLECTION, MENU, TRANSITION) decides who owns input. |
| SaveService | `SaveService` | JSON in `user://saves/`, `schema_version` from day one, step-by-step migrations, refuses saves from newer versions. |
| WorldStateService | `WorldState` | Dotted-key facts plus a small condition language (`exists`, `equals`, `at_least`, `is_today`, `day`, `day_at_least`, `any`, `not`) and effects with `$token` substitution. |
| Day/SeasonService | `Days` | Current day and its definition; day 0 is the "free day" template for days past authored content. |
| InvitationService | `Invitations` | Today's unread letter; opening it journals it. |
| InteractionService | `Interaction` | Picks the nearest, most-faced interactable; mouse, touch, keyboard and gamepad all end in the same `interact()`. |
| DialogueService | `Dialogue` | Data-driven conversations; entry points guarded by conditions, so characters remember. Activities requested in dialogue start after it closes. |
| ActivityRunner | `ActivityRunner` | Owns the activity lifecycle: prerequisites, workspace, observations, world effects, journal, real-world invitation, autosave. |
| ActivityDefinition | `scripts/activity/activity_definition.gd` | Typed view over the JSON. |
| Manipulative components | `DragPiece`, `DropSlot`, `PieceArt`, `ActivityStep` | Shared by every primitive. |
| Asset normalization | `Props` + `assets/props.json` | Imported models placed by id with scale, pivot offset, collision and an optional palette `tint` from data. Changing an id's model (e.g. KayKit trees to Quaternius) is a data-only change. |
| LearningObservationService | `Observations` | Local log; `summarize()` gives plain sentences. Reflection activities only report that a material was chosen and time spent retelling. |
| JournalService | `Journal` | Letters, work, optional real-world invitations (a "We tried it" tick that costs nothing when left blank). |
| Map/DiscoveryService | `Discovery` | Places walked to; the map unlocks after three and offers travel only there. |
| AudioService | `AudioService` | Ambient sounds, soft cues, captions and optional on-device narration. Reading starts off. Settings format 2 records the family’s choice. The mixer grows via `bus_count` to preserve the Master output on Godot 4.3 Web. |
| AccessibilitySettings | `Settings` | Per-device JSON in `user://settings.json`, kept separate from the save. |
| — | `Content` | Loads every JSON under `content/` once at boot. |
| — | `InputSetup` | Input actions registered in code (keys, gamepad buttons and axes). |

## Checkpoints and recovery

`Main` groups world facts, map discoveries and journal changes from one action into a single deferred checkpoint before the next frame. An explicit save supersedes it. `ActivityRunner.activity_committed` applies persistent effects when the final step succeeds, including guests and discoveries. `activity_finished` still drives camera and dismissal feedback. An unfinished board has no completion credit.

`parent_pin.gd` stores device-only salted verifiers for an optional six-digit PIN and a random recovery code. A 30-second in-process cooldown follows five misses. This is a casual household control. Someone with storage access can remove it. The PIN does not encrypt saves. The gate protects the Parent Garden, add and restart flows. Reuse `ParentPanel.show_gate` for future gated actions.

`garden_backup.gd` wraps up to six validated snapshots in a versioned JSON envelope with a checksum for accidental damage. Impose a 16 MiB file limit. Treat input as trusted family data. Title-only restore checks for vacancy again before committing and verifies the installed snapshot. It never switches the open save path. Web imports require writable localStorage for synchronous recovery. A restored garden starts its own revision history.

Six gardens use `user://saves/garden_N.json` (1 through 6). Slot 1 keeps the original path and settings fallback. The chooser previews both stores without loading game services or changing the browser write baseline. Settings reads five per-child preferences from `family.settings.*` while a world is active. Audio and accessibility stay on the device.

`family.letters.queue` holds up to five plain strings of at most 140 characters. Opening a pending weekday invitation moves one note to a journal entry keyed by day and invitation. Rereading and Sunday chapel mail leave the queue alone. The optional tried flag lives on the entry, outside scores, observations and quest conditions.

On Web, `user://` is backed by IndexedDB asynchronously. `SaveService` also writes the verified JSON synchronously to the same origin's `the-good-garden:garden_N` localStorage key for that slot. It compares monotonically increasing revisions, accepts the most recent valid copy and refuses a future schema. Old files have revision zero. The extra copy stays on the device. A stale tab checks for changes before opening even the temporary file. The browser build moves the last file aside during replacement to avoid retaining overwritten buffers in the in-memory filesystem. Native builds keep a single atomic rename.

If localStorage fails and the browser still supplies a persistent filesystem, the game warns that saving may take longer. If neither is usable, it reports a failed save. Changing browser profiles, clearing website data or storage eviction can still remove access to a garden.

## Rendering on tablets

Automatic starts at Balanced on mobile and Web. `frame_budget.gd` samples active exploration and reduces 3D cost after sustained slow frames. Stable faster periods restore detail more gradually. Fixed tiers do not adapt. Interface text and activity controls remain separate from 3D resolution. Balanced and Light render a one-time view behind stationary workspaces, the journal and the chapel window. The camera stays live elsewhere. Terrain shares normals across patch boundaries so the renderer can skip out-of-view hills without seams.

## Listening and sitting

- `valley_sounds.gd` combines Discovery, indoor mood, weather and three small zones at the prayer bench, seed beds and floor piano. A deferred refresh coalesces simultaneous zone changes. The first warm, dry dusk fireflies bring up a single continuous cricket loop. `AudioService` blends two background players in linear amplitude and stops the outgoing stream. The six original Ogg loops live in `assets/soundscapes`.
- `MusicBox.theme_for` chooses a tune for a place and time. A short delay filters boundary crossings. Existing notes decay before another tune starts. The chapel, prayer garden and keyboard leave room for other sounds. The seven new tunes reuse the same 23 bell and piano notes as the original four. These small Ogg samples in `assets/instruments` are renders of the game's own `ToyPiano._fill` at 22,050 Hz, mono, signed 16-bit, encoded with FFmpeg libvorbis quality 6. File names use the voice followed by the MIDI key. The rest of the keyboard is prepared incrementally.
- `RestSpots` adds optional interactions to furniture. `nature_seats.gd` puts seats by the water and in clear patches of grass. `Main.take_seat` moves the visible model, leaving the walking body and saved position on free ground. `Player.settle_at` and `rise` drive `CharacterModel.seat_pose`. Less motion skips both tweens. The camera tracks the model for the contact shadow and limits the cutaway before the child and the near edge of the subject.
- `HomeSurprises` suspends the guest’s usual actor, including collisions and interactions, while supper is visible. Leaving the cottage sets `home.guest_left_day` and releases that actor. The original invitation fact remains for the next morning.

## Garden visitors and the following morning

- `friendships.gd` indexes yesterday’s work in its existing pass over the journal. `kindness_words.gd` maps work references and dated events to the neighbour who was there. Each friend gets one quiet approach response per day. The save reuses `friendship.heard.*` and reads legacy booleans. A reply never starts a dialogue or replaces the next job.
- `bloom_visits.gd` takes local landing points from the actual flowers. A single visitor travels between points in each garden, or follows a picked bunch. The visitor rests when far away and checks distance on a timer only while it has work. Flower beds reuse their meshes until growth changes.
- `firefly_clearings.gd` uses one unshadowed batch at dusk. Shader motion uses per-instance points for the three pictures. A quiet visit to the bench can reveal the cross without logging a prayer or making a sound. Free days store only the day of sunset. Other days restore evening from the completed work.
- `Region._on_fact_changed` skips scenery rebuilds for bookkeeping. Job availability still refreshes for facts used in prerequisites. If future scenery depends on a new kind of fact, check the filter there. Distant walkers accumulate elapsed time and off-camera farm animals suspend only bone animation.

## Activities: definition → primitive → world

An activity JSON lists **steps**. Each step names a **primitive**, a reusable manipulation registered in `PrimitiveRegistry`:

| Primitive | Montessori idea | Control of error | Used by |
|---|---|---|---|
| `space_along_line` | measure with a non-standard unit | a ghost stick in each gap shows overlap (too close) or bare ground (too far), hatched rather than coloured | bean row spacing |
| `count_into_slots` | one-to-one correspondence, equal groups | each hole shows N dimples; a seed dropped into a full hole rolls back | sowing seeds |
| `match_to_outline` | matching, sorting, care of materials | the wrong piece shakes and slides back from an outline it doesn't fit | table setting, putting Atrium figures away |
| `sequence_cards` | order, cause and effect, growth over time | when every place is filled, cards out of order slide back | how an apple tree grows |
| `story_figures` | story manipulation and retelling | none by design: no checks, timers or score | Good Samaritan |

Steps never write world state. They emit `completed(result)`, and the runner turns results into facts through the definition's `world_effects`, e.g. `"positions": "$space_holes.positions"`. Regions read facts back and rebuild themselves in `sync_with_world()`, which is how the planted row survives reloads and grows over days.

Every step runs on a 1000×560 design-unit board that the workspace scales to fit the screen, so primitives never deal with resolution. Snap tolerance comes from settings ("Easier dragging") in screen pixels and is converted to board units.

## World

- Road crossings link independently baked navigation meshes. A route from inside a crossing can double back through a locked gate. Player checks the crossing span and sweeps the walking capsule before shortening such a detour. An obstructed route still uses normal navigation. CameraRig lowers its aim when the spring arm shortens so return taps have ground to hit.
- `wayfinding.gd` builds fixed wooden signs with measured lettering, painted faces and carved tops. The arrow follows the world bearing independently of the board angle. Keep new signs on the verge and check the view on approach.
- **The wider world:** `FarRegion` places (Bellhaven, the monastery, the coast, the lake, the farmlands, the wilderness, the mountains) each stand on a level site in `Terrain.SITES`, cut into the hills where the concept map puts them (`regions.json` `"site"`). Each brings its own ground collider, invisible edges, arrival anchor and a camera zone turned toward its view; `World` bakes a navigation mesh and grows grass for each. They open by day (`"open_when"`), and the map's "wider world" view travels there. `Terrain` also lowers the land into a sea east of `SEA_X` and a lake hollow at `LAKE`, which `World` covers with water. Each site's level ground covers its place's whole walkable area and slopes back over `SITE_SLOPE` metres; where two slopes overlap the stronger pull decides smoothly, and the valley floor is never lifted. A site may set its own level (the mountain meadow, the waterside sites), and one by the water never fills the water in, so the shore stays natural; a test checks every place's ground lies level under its walkable area. the coast and the lake find their shoreline from `Terrain.height` and lay the dock and jetty from it. A range of snowy peaks rises at `PEAKS`, behind the mountain meadow. `Terrain.ROADS` are dirt roads from the valley to each place, painted by the ground shader (with sandy shores by the sea and the lake); the forest keeps off them. `Waysides` builds the life along them from `Terrain.WAYSIDES`: farmsteads, windmills, a watermill, hamlets, a shepherd's hut and a stone bridge where the monastery road crosses the river. It also sets out big painted landmarks (each place's signature building, the wayside buildings enlarged) on `Waysides.MAP_LAYER`, which only the map's camera draws, so the map reads like the concept's painted one. The river's banks ease down over a wide, shallow slope beyond the valley. Out in the hills the camera rig keeps above the slope behind the child. **Sky:** a painted sky with drifting clouds (`World._painted_sky`, an adapted Binbun Skies shader), always day, with the land's colour below the horizon. **Snow:** `World._apply_snow` sets the `gg_snow` shader global from the day; the storybook, foliage and ground shaders lay snow on upward-facing surfaces out of doors (swept paths and soil stay clear), the grass hides under it, and the interiors' floor plans (`gg_snow_hole_0..3`, from each region's `interiors`) keep it off indoors. People and animals opt out (`Style.no_snow`, `snow_cover` 0). **Walking the roads:** the roads are walkable (`Roads`, built by `World._build_roads`). `Terrain` cuts each road's bed into the hills (`_with_roads`): the land's height along it, smoothed and held to a gentle climb (`ROAD_GRADE`, steeper only where a short road must reach a high place), pinned to the valley floor, each place's level ground, the road it branches from and level over the stone bridge, easing back into the hillside over `ROAD_BLEND` metres. The land is meshed finely along the roads (`_is_fine`), and the road's ground collider is built from those very triangles (`Terrain.cell_faces`), so the child walks on what they see. Invisible verges run either side (`Roads.VERGE`), open at junctions, on the bridge and where a road enters the valley or a place; the valley's and each place's edges leave a gap where a road comes through (`Roads.edge`). Tap-to-walk has its own walking ground baked from the same triangles (plus the bridge deck), joined to the valley's and each place's by `NavigationLink3D`s at the edges. A gate shuts each road until the place it leads to opens (`Roads.GATES`; the coast road opens with the monastery). Name zones show "The Coast Road" and the like on the HUD. **Along the roads** (`Roadside`, placed from `Roads.walk_line` with `Roadside.spot`): a traveller on each road who stops to say a friendly line (two with an animal to pet), ten wayside wonders to notice (each noted once in the journal as a "found" entry and the fact `roads.found.<id>`; the warm-weather ones show only in spring and summer), benches with a view (sitting uses `Main.take_seat`), and a signpost where each road leaves the valley that reads aloud. On six days of season three a letter's third job is a road errand (`Roadside.ERRANDS`): that day the traveller's prompt becomes "Give the loaf" and the like, and handing it over sets `roads.errand.<place>_day`, which the job's `done_when` ticks. **Play around the valley:** `Wildflowers` (meadow clumps to pick), `Gifts` (the bunch in the child's hand, given to any interactable with a `gift_name`; `Interaction.interact` gives instead of talking while the child carries flowers), `Weather` (rain particles on the player, puddles, the rainbow, `sun_factor`; `Days.raining`), `FloorPiano` (an `Area3D` per key) and `ToyPiano` (synthesised notes and fun sounds on the Effects bus, shared with `ToyKeyboardPanel`), and `SeedGarden` (pouches in each place; four beds at home whose state is the facts `garden.plot<k>.kind`, `.waters` and `.watered_day`). `Player.current_look()` adds the dress-up facts to the child's look. `Fishing` runs while the child sits at the fishing spot (it turns the camera's see-through off so the child and the leaping fish show; facts `fish.<kind>`), and `HideAndSeek` (in the village) hides three children in `SPOTS` after `Main.count_to_ten` (fact `play.hide_seek_day`). `StoneSkipping` (village riverbank; facts `play.best_skips`, `play.pip_skipped_day`) and Tom's seat beside the fishing spot (`Fishing.buddy_today`) bring the friends along. At home, `HomeSurprises` listens to `ActivityRunner.activity_finished` and on `surprise_day` sets `home.hidden_egg_day`, `home.cat_in_day` or `home.guest_day` (and `home.chick_day` once in spring); found eggs are `eggs.found.<kind>`. `HomeKeepsakes` shows grown flowers, found eggs and caught fish on a side table and the west wall. `PictureCard` is the shared pop-up card for a catch or a find. The journal's "Things I've Found" page (`JournalPanel.found_sections()`, static) reads `Discovery`, `animals.<kind>.petted_day`, `roads.found.<id>`, `seeds.<kind>`, `eggs.found.<kind>` and `fish.<kind>`; `CollectionStars` (a child of `Main`) gives `stars.<section>` when a section is complete. **Saturdays:** `SaturdayFun` (valley region) builds the day's happening on `day_started` from `event_for(day)` with its own three friend models (sitting ones animated each frame), and calls `HideAndSeek.set_away` so the village friends are hidden meanwhile; Tom's fishing visits skip those days. **Sundays:** `SundayLunch` (village region) sets `sunday.chapel_day` when the child enters the chapel on a Sunday and `sunday.lunch_day` when they come out (not when raining); while it is on, `Days.npc_anchor` returns the long table's `supper_*` anchors, the village shows the tables and place settings, and `HideAndSeek.sit_at` seats the friends on the benches until `stop()`. **Evening:** `World.set_evening(0..1)` warms the sun (`SUN_EVENING`), lowers it for long shadows and tints the sky through `Weather.evening`; the HUD calls `begin_evening` when today's jobs are all done, and `day_started` resets it. Letter play jobs tick from `play.*_day` facts set by `Fishing.pull`, `StoneSkipping.throw_stone`, `Gifts.give` and `HideAndSeek`. **Music and bedtime:** `MusicBox` loads the shared score at startup. `ToyPiano.prepare_note` synthesises missing notes a few thousand samples per frame. `MusicBox` (a child of `Main`, on the "Music" bus) plays the local tune on `ToyPiano` voices with long gaps. Ordinary seats keep the music going. Bedtime has its own lullaby. `Main.rest_until_morning` first shows `BedtimePanel` (night sky, a prayer from `BedtimePanel.prayer()` built from the day's facts and journal) with the lullaby, unless the `bedtime_prayer` setting is off. **Rooms:** `RoomRegion` (a `FarRegion`) builds a room indoors (the library, the scriptorium, Captain Mara's cabin) far off the map at x 2000, open at the front like a dollhouse, with a home mood and a higher camera. `RoomRegion.door()` in the place outside travels in (`RoomRegion.cottage_door()` for a `CraftedProps.cottage`); the way out inside moves the child to the door's anchor outside. No grass is grown there, the shaders' `snow_free()` keeps snow off anything beyond x 900, and the level-ground test skips rooms. **HUD delight:** `Hud` shows the prompt as a picture card (`PromptIcons.for_prompt`, or an interactable's own `icon`); `show_caption` hands a "Name: words" line to `SpeechBubbles`, which floats it over the nearest visible node registered with `SpeechBubbles.register` (NPCs, the village friends, the Saturday friends, a guest at home, Tom) and falls back to the caption bar; `caption_text()` reads either. `TodaysWork.next_in()` chooses the first unfinished step for the corner card, the letter, bedtime and `GuideBird`. The child can still do other work early. When the letter or a step is waiting, the HUD waits for a pause before showing unrelated prompts and `HappeningHints` remembers visits without competing for attention. Otherwise the nearest unseen outing gets a single arrow. The bird selects an available interaction by job, activity or fact. `guide_ribbon.gd` samples a walking route against the ground and uses the same curve for flight and the short marked path ahead. `JournalPanel.postcard` (static) draws a day's work and finds as postcards. `ParentPanel` opens through `HoldButton` and shows tabs (`show_tab`); its statics `week_stats`, `week_postcards`, `talk_questions` (ref prefixes in `TALK`) and `about_lines` also feed `WeekSummary`, which builds the page in a `SubViewport` and saves it as a PNG (`JavaScriptBridge.download_buffer` on the web). The map's wider-world view looks low from the south, like the concept's painted map, out to a row of snowy peaks (`Terrain.PEAKS`), with small tags for the places.
- **Regions** (`scripts/world/regions/*.gd`) are independent scenes placed by `content/world/regions.json`. Each builds its geometry in local space, publishes **anchors** (spawn points, NPC spots), **discovery zones**, **interior zones** (which hide the roof and front wall and set the mood) and **camera zones** (e.g. the Bellhaven vista). Streaming regions by distance later only changes how `World` loads them.
- **Navigation:** `World` bakes a navigation mesh at runtime from the static colliders (about half a second), so tap-to-walk goes through doors and gates. Characters use their own physics layer and are left out of the bake.
- **Camera:** `CameraRig` follows at a fixed elevated three-quarter angle. Zones and focus requests reframe it (conversation, activity close-up, chapel, vista); with reduced motion it cuts instead of gliding.
- **Mood:** `World.set_mood()` tweens light and ambience between outdoor, home and chapel, and quiets the HUD in the chapel.

## Look: one style for every source

- **Shaders (`shaders/`):** all world surfaces use the storybook shaders. That covers procedural pieces, KayKit, Quaternius and the characters. `storybook_common.gdshaderinc` is the shared lighting: a soft two-tone terminator, cool-tinted shade and a faint rim light. Variants:
  - `storybook.gdshader`: solid surfaces.
  - `storybook_foliage.gdshader`: alpha-cut, two-sided, wind sway.
  - `ground.gdshader`: patchy meadow greens.
  - `water.gdshader`: drifting ripples.
- **Global uniforms (`project.godot` `[shader_globals]`):** `gg_wind` is set to 0 by "Less motion", `gg_shadow_tint` controls shade colour, and `gg_light_scale` is 1/π because Godot passes LIGHT_COLOR to custom light functions with π folded in.
- **Painted patterns (`patterns.gdshaderinc`):** world-space patterns give procedural pieces texture without photo textures: wood planks, stone blocks, shingles, thatch, plaster, earth paths, cobbles, soil and cloth. `Palette.PATTERNS` maps palette colours to patterns.
- **`Style`:** converts imported glTF materials to the storybook shaders once and caches them. `assets/props.json` `grades` pull each pack toward the shared palette (saturation, tint, light wrap). Quaternius vertex colours are shader masks, not colour, so that pack sets `ignore_vertex_color`. Grass sets `up_normals` and `root_shade` so it lights like the ground it grows from.
- **`GroundCover`:** grass, clover and wildflower meadows instanced with MultiMesh in 10 m chunks (drawn to 34 m, no shadows). It grows everywhere except each region's `clearings` (floors, paths, beds, plaza), clusters by noise, and fringes path edges with tufts and pebbles. "Less scenery detail" lowers density to 40%: about 1.7M → 0.67M triangles map-wide, of which only nearby chunks in view are drawn.

## Landscape and framing (toward the concept mockup)

- **`Terrain`:** one height function. The walkable valley floor (`Terrain.FLOOR`) stays level so play spaces, paths and interiors are predictable. Beyond it the land rolls into hills and, far off, ridged snow-capped mountains. There's a low corridor north so Bellhaven stays visible from the overlook, low ground where the river leaves the valley, and a plateau under the city. The landscape mesh, distant forests and Bellhaven's placement all use it; `ground.gdshader` colours it by height and slope (meadow, forest floor, rock, snow).
- **River, bridge and waterfall:** `Terrain` carves the river channel and raises a western plateau. The river drops off it in `Waterfall` (a streaming sheet using `falls.gdshader`, a foam pool, mist and rocks). `StoneBridge` is one masonry mesh: a cobbled hump deck with a sloped collider, written in both windings so the navmesh baker sees a walkable top, plus an arch, voussoir ring, parapets and pillars. A riverbank camera zone east of the bridge turns the view west so the arch and the falls share the frame.
- **`Forest`:** several thousand cheap low-poly trees on the hills, instanced per 40 m chunk with per-instance greens and no shadows. The detailed Quaternius trees stay near the play area.
- **Camera:** a low over-the-shoulder view (`CameraRig.DEFAULT_FRAMING`, 18° pitch) that shows the horizon, like the mockup's play screens. Interiors push a higher framing. A spring arm moves in when walls block the view, ignoring invisible blockers (`MeshKit.LAYER_INVISIBLE`: river banks, world edge).
- **Light:** golden-afternoon sun with longer shadows and blue aerial haze.
- **HUD:** the place name (from `Discovery.entered`), "Day N • Season" (`Days.season()`), a Today's Invitation card (each invitation's `summary`), and Journal / Map / Settings icon tiles (`scripts/ui/icon.gd`). The serif font is EB Garamond (OFL).

## Characters

`CharacterModel` builds storybook people with big friendly heads and clearly child-sized children.

- **The body is one smooth, skinned mesh** (`BodyMesh`): torso, legs, arms, hands and feet are lofted as continuous tubes with tapering profiles (thigh to knee to calf, shoulder to elbow to wrist) and bound to a 17-bone skeleton.
- **Joints blend:** near each hip, knee, shoulder and elbow, vertex weights cross-fade between the two bones, so limbs bend smoothly rather than hinging like separate parts.
- **Clothing is colour regions on that surface:** trousers, shirt, sleeves with cuffs, belt band, open vest, shoes. So there are no seams. Skirts, aprons, the backpack and the basket ride on bones as separate soft pieces.
- **Head:** eyes with irises and highlights, brows, nose, cheeks and a smile, plus hairstyles, beards, hats and scarves. It rides the head bone.
- **Animation is procedural and drives bone poses:** a walk with knee bend and arm swing, breathing, blinking, idle glances, a mouth that moves while talking, and gestures. NPCs and talking villagers turn toward the child.
- **Looks are data** in `content/world/characters.json` (named characters, the player, and ambient `villagers`); the validator checks every colour they name against the palette.
- **Review tool:** `tools/character_lineup.tscn` renders the cast front-on, close up and mid-stride.

I evaluated Quaternius's free Universal Base Characters (CC0) and didn't use them: they are realistic, muscular adult bodies in underwear, with no children, and would clash with the storybook style. The CC0 Universal Animation Library could drive a rigged custom character later.

## Input

All pointer input is ordinary mouse events (touch is emulated as mouse). `DragPiece` reads positions from the event, not the hardware cursor, so the gamepad's `VirtualCursor` drives every primitive by pushing the same events.

World presses start in unhandled input. The player tracks motion and release in input, so a drag can finish over the HUD. Only a release under the drag threshold can activate a world object. While leading the parade the chalk plane gets first pick. Nearby closed road gates expose their outward direction so a short retreat can bypass an incorrect detour after a clearance check.

Parade length comes from earlier dated parade entries in the Journal. The celebration calendar in `parade_company.gd` also keeps Saturday outings from claiming the same children. A song completion sets a per-garden world fact using the index in `ToyPiano.SONGS`. Append new songs without reordering old ones and supply matching artwork and Listen durations.

## Local family sharing

`scripts/family.gd` pairs garden identities by slot and a random branch ID. Gardens from before this feature use a stable original identity until replaced. New and restored gardens receive new IDs. Each connection has a fresh token. Only the sender writes a card, in a bounded slot in their own save. On opening Family the reader previews linked gardens and accepts only matching tokens and preset gift and note IDs. No other garden is loaded into gameplay services. Tree visibility, relationships and connection tokens live in device settings. These are household controls, not security boundaries between people using the same device.

## Testing

`tests/test_runner.tscn` runs unit tests for facts, conditions, saves and migrations, every primitive's completion and self-correction, observation wording, real pointer-event dragging, and an end-to-end playthrough. In the playthrough the avatar actually walks (navigation included) from the letter to Miriam, through planting, setting the table and the Atrium, then save → title → reload, then resting into day 2 to check the sprouts and Miriam's changed dialogue.

## Known gaps and next steps

- **Headless runs log `Parameter "m" is null`** three times: Godot's dummy renderer can't store the code-built terrain and forest meshes. It is harmless and does not occur with a real renderer.
- **Tablet performance of the lush pass is unmeasured.** Every check so far has used a software renderer. Profile Automatic and Light on a baseline tablet.
- **Art is partly placeholder.** KayKit and Quaternius CC0 props dress the world through `Props` and `assets/props.json`. The Quaternius foliage uses alpha-cut leaf cards, so it is more detailed than the flat-coloured custom buildings; the paid Source edition's stylized shader, or a custom toon shader, would bring them closer together. The custom hero assets named in ART_DIRECTION/ASSET_STRATEGY are still primitive-built: protagonist, Miriam and villagers, cottage shell, Chapel, Scripture figures. The KayKit hex pack's hills and mountains are map tiles with cliff sides, so distant hills stay procedural.
- **Narration** uses system text-to-speech when available. Recorded narration needs an `audio` field (the validator already checks that the file exists) and playback in `AudioService`.
- **Localization:** strings pass through `tr()` but no translation tables exist yet.
- **Performance** has only been checked on a software renderer. Profiling on baseline tablet hardware is still to do.
- **Only two days** are authored; day 0 is the free-day template. The day definitions' `primary_activity` and `free_work` fields are validated, but nothing in the UI reads them yet (Miriam's dialogue drives the day).
- **Gamepad UI navigation** works for buttons (focus rings) and activities (virtual cursor). The map's travel buttons are reachable by focus but not tuned.
