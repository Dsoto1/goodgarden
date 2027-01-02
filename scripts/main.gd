class_name Main
extends Node
## Top-level flow: title screen, starting or continuing a garden, ending the
## day, and the UI layers. Regions ask for things through the "main" group
## (request_rest, open_invitation, start_activity_here...) so world content
## never needs a direct reference to the UI.

var world: World
var hud: Hud
var title: TitleScreen
const Creator := preload("res://scripts/ui/character_creator.gd")
const Profile := preload("res://scripts/child_profile.gd")
var creator: Creator

var _hud_root: Control
var _activity_root: Control
var _overlay_root: Control
var _fade: ColorRect
var _stand_button: Button
var _activity_focus: Variant = null # Vector3 or null
var _activity_yaw := 0.0 # degrees: from which side it is seen
var _talk_target: Node3D
var _speaker: CharacterModel
var _play_seconds := 0.0
var _rest_reminded := false
var _playtime: PlaytimeGuard
var _theme: Theme
var _save_problem: ConfirmCard
var _handles_close := false
var _opening_garden := false
var _garden_path := ""
var _checkpoint_pending := false
const TrialGarden := preload("res://scripts/trial_garden.gd")
const WALK_SECONDS := 60.0
var _unsaved_walk := 0.0 # seconds outdoors since the garden was last saved
var _saved_at := Vector3.ZERO # where the child stood then
var _cover: LoadingCover # while a garden opens
var _cover_drawn := 0
var _head_start: HeadStart # goes when the title does, or a garden opens
## Gentle tunes now and then, and the lullaby at bedtime.
var music: MusicBox


func _ready() -> void:
	add_to_group("main")
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Only take over closing when running as the app. A host scene (tests,
	# screenshot tools) keeps its own window behaviour.
	if get_parent() == get_tree().root and get_tree().auto_accept_quit:
		_handles_close = true
		get_tree().auto_accept_quit = false
	WorldState.fact_changed.connect(_request_checkpoint.unbind(2))
	Journal.changed.connect(_request_checkpoint)
	Discovery.discovered.connect(_request_checkpoint.unbind(1))
	SaveService.saved.connect(_checkpoint_written.unbind(1))
	SaveService.autosave_failed.connect(func() -> void:
		_checkpoint_pending = false
		_warn_save_failed(SaveService.autosave))
	SaveService.browser_storage_delayed.connect(func() -> void:
		show_caption.call_deferred(tr("Your browser needs extra time to save. Leave the garden open for a moment."), 8.0))
	_apply_theme()
	Settings.changed.connect(func(key: String) -> void:
		if key in ["text_scale", "work_level"]:
			_apply_theme())
	_hud_root = _layer(1, Node.PROCESS_MODE_PAUSABLE)
	_activity_root = _layer(2, Node.PROCESS_MODE_PAUSABLE)
	_overlay_root = _layer(3, Node.PROCESS_MODE_ALWAYS)
	var fade_root := _layer(10, Node.PROCESS_MODE_ALWAYS)
	_fade = ColorRect.new()
	_fade.color = Color(0.06, 0.05, 0.04, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_root.add_child(_fade)
	SaveService.when_leaving(_save_before_sleep)
	const Typing := preload("res://scripts/web_typing.gd")
	if Typing.wanted():
		add_child(Typing.new())
	add_child(preload("res://scripts/ui/near_buttons.gd").new())
	_playtime = PlaytimeGuard.new()
	_playtime.name = "PlaytimeGuard"
	add_child(_playtime)
	ActivityRunner.host = _activity_root
	ActivityRunner.activity_started.connect(_on_activity_started)
	ActivityRunner.activity_finished.connect(_on_activity_finished)
	ActivityRunner.practice_finished.connect(_on_practice_finished)
	Dialogue.conversation_started.connect(_on_conversation_started)
	Dialogue.conversation_ended.connect(_on_conversation_ended)
	Interaction.interacted.connect(func(t: Interactable) -> void: _talk_target = t)
	music = MusicBox.new()
	music.name = "MusicBox"
	add_child(music)
	# A star when a whole "Things I've Found" section is complete.
	var stars := CollectionStars.new()
	stars.name = "CollectionStars"
	add_child(stars)
	# A little bird that shows the way to the next job.
	var bird := GuideBird.new()
	bird.name = "GuideBird"
	add_child(bird)
	show_title()


## In the browser, the page's download picture stays up until the title has
## been drawn, so the child never sees a blank or half-made screen. What can
## be heard, and the head start on the garden, come after that.
func _title_shown() -> void:
	for i in 2:
		await get_tree().process_frame
	WebLoading.title_ready()
	await get_tree().process_frame
	if _opening_garden or not is_instance_valid(title):
		return
	AudioService.set_ambience("outdoor", 1.0)
	if not is_instance_valid(_head_start):
		_head_start = HeadStart.new()
		title.add_child(_head_start)


func _exit_tree() -> void:
	if _handles_close:
		get_tree().auto_accept_quit = true
		_handles_close = false


## A single interaction can change several facts, contribute an entry and
## unlock a place. Save once after those handlers, before the next draw.
## A direct save (letter, activity, etc.) supersedes the queued write.
## Also while the screen fades or the view lingers on finished work: a new
## day and a journey each change everything in one step.
func _can_checkpoint() -> bool:
	return not _opening_garden and is_instance_valid(world) and SaveService.player_provider.is_valid()


func _request_checkpoint() -> void:
	if _checkpoint_pending or _garden_path != SaveService.path or not _can_checkpoint():
		return
	_checkpoint_pending = true
	_flush_checkpoint.call_deferred()


func _checkpoint_written() -> void:
	_checkpoint_pending = false
	_unsaved_walk = 0.0
	if is_instance_valid(world) and is_instance_valid(world.player):
		_saved_at = world.player.global_position


func _flush_checkpoint() -> void:
	if not _checkpoint_pending:
		return
	_checkpoint_pending = false
	if _garden_path == SaveService.path and _can_checkpoint():
		SaveService.autosave()


## Things a child does are saved as they happen. A long walk is not, so
## while one goes on the garden is saved every minute, at the next moment
## the child stands still (or half a minute later, if they never do).
func _save_walk(delta: float) -> void:
	_unsaved_walk += delta
	if _unsaved_walk < WALK_SECONDS or not _can_checkpoint():
		return
	var moved := world.player.global_position.distance_to(_saved_at) > 3.0
	if moved and world.player.velocity.length() > 0.2 and _unsaved_walk < WALK_SECONDS + 30.0:
		return
	_unsaved_walk = 0.0 # also when it fails: the next try is a minute away
	if moved:
		SaveService.autosave()


## Save on a system close too, and before a tablet puts the app to sleep.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _handles_close:
		quit_game()
	elif what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("web")):
		_save_before_sleep()


## The title and the loading screen have no open garden to write.
func _save_before_sleep() -> void:
	if _can_checkpoint():
		if is_instance_valid(_playtime):
			_playtime.flush()
		SaveService.autosave()


func _layer(index: int, mode: Node.ProcessMode) -> Control:
	var layer := CanvasLayer.new()
	layer.layer = index
	layer.process_mode = mode
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_to_group("ui_roots")
	root.theme = _theme
	return root


## Themes don't cross CanvasLayers, so every layer's root gets the theme.
func _apply_theme() -> void:
	_theme = UiStyle.build_theme(UiStyle.text_scale())
	for root in get_tree().get_nodes_in_group("ui_roots"):
		(root as Control).theme = _theme


# --- Title and game start -----------------------------------------------------

func show_title() -> void:
	_teardown_world()
	GameState.reset(GameState.Mode.TITLE)
	title = TitleScreen.new()
	title.continue_pressed.connect(func() -> void: _with_loading(continue_game))
	title.gardens_pressed.connect(_family_gardens)
	title.new_pressed.connect(func() -> void:
		if SaveService.has_save():
			# Starting over erases the garden and everything noticed in it, so
			# a grown-up decides, behind the same gate as their own page.
			var slot := SaveService.active_slot()
			var expected := SaveService.garden_info(slot) if slot > 0 else {}
			if expected.has("unavailable"):
				return
			var child := str(expected.get("name", ""))
			var warning := tr("Start a brand new garden? The old garden will be gone.")
			if not child.is_empty():
				warning = tr("Erase %s’s garden and letters and start again?") % child
			var gate := ParentPanel.new()
			_overlay_root.add_child(gate)
			gate.show_gate(tr("Starting over replaces only this gardener’s progress and notes."), func() -> void:
				var c := ConfirmCard.new()
				_overlay_root.add_child(c)
				c.ask(warning, tr("Yes, start over"), tr("Go back"), _new_gardener.bind(slot, expected, true)))
		else:
			_new_gardener(SaveService.active_slot()))
	title.settings_pressed.connect(open_settings)
	title.close_pressed.connect(quit_game)
	_overlay_root.add_child(title)
	_title_shown()


func _family_gardens() -> void:
	var page := preload("res://scripts/ui/family_gardens.gd").new()
	add_overlay(page)
	page.choose.connect(func(slot: int) -> void:
		SaveService.path = SaveService.garden_path(slot)
		_with_loading(continue_game))
	page.add_gardener.connect(func(slot: int) -> void:
		var gate := ParentPanel.new()
		add_overlay(gate)
		gate.show_gate(tr("Give another child a separate garden. Everyone keeps their progress."), _new_gardener.bind(slot, {}, true)))
	page.restart.connect(func() -> void: title.new_pressed.emit())
	page.any_day.connect(func() -> void:
		var gate := ParentPanel.new()
		add_overlay(gate)
		gate.show_gate(tr("Open any day of the year in a trial garden. Every child’s own garden stays as it is."), open_trial))
	page.show_gardens()


func _new_gardener(slot := 0, expected := {}, parent_present := false) -> void:
	if creator or _opening_garden:
		return
	title.hide()
	_show_creator(true, slot, expected)
	if parent_present:
		creator.choose_level()


func open_mirror() -> void:
	if creator or not GameState.is_exploring() or not world:
		return
	Interaction.clear_focus()
	world.player.stop()
	_show_creator(false)


func _show_creator(fresh: bool, slot := 0, expected := {}) -> void:
	creator = Creator.new()
	add_overlay(creator)
	creator.closed.connect(func() -> void:
		creator = null
		if fresh and is_instance_valid(title):
			title.show()
			title.find_children("*", "Button", true, false)[0].grab_focus())
	creator.accepted.connect(func(choices: Dictionary) -> void:
		var with_family := choices.erase("setup_family")
		if fresh:
			await _with_loading(_begin_garden.bind(slot, choices, expected))
		else:
			Profile.apply(choices)
			world.player.refresh_look()
			SaveService.autosave()
			AudioService.play("pet")
		if with_family and is_instance_valid(world) and not world.is_queued_for_deletion() and GameState.is_exploring():
			open_parents(true))
	creator.open(fresh, slot)


## Builds the world behind a "getting ready" screen, so the wait after
## pressing a button is never a frozen title. What the child is about to see
## is drawn once behind the cover too (DrawAhead).
## The build itself holds the main thread (see docs/ROADMAP.md, opening the
## garden), so the cover's seedling grows as World reports each step.
func _with_loading(work: Callable) -> void:
	if _opening_garden:
		return
	_opening_garden = true
	if is_instance_valid(_head_start):
		_head_start.queue_free()
	_cover = LoadingCover.new()
	_overlay_root.add_child(_cover)
	_cover.show_caption()
	_cover_drawn = Time.get_ticks_msec()
	for i in 3:
		await get_tree().process_frame # let the cover show before the long build
	work.call()
	if is_instance_valid(_cover):
		_cover.set_progress(1.0)
	if is_instance_valid(world) and world.rig and world.player:
		ToyPiano.prepare_players(get_tree())
		AudioService.unpack_ahead()
		preload("res://scripts/ui/storybook.gd").read_ahead()
		JournalPanel.read_ahead()
		await DrawAhead.run(world)
	if is_instance_valid(_cover):
		_cover.queue_free()
	_cover = null
	WebLoading.hide_garden_cover()
	_opening_garden = false


## World reports each finished step of its build. Outside the browser,
## draw the cover once more now and then, so the seedling visibly grows
## during the long build. A browser only shows the page once the build
## returns, so there the page animates the flower and words over the painting.
func _on_world_progress(fraction: float) -> void:
	if not is_instance_valid(_cover):
		return
	_cover.set_progress(fraction)
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	if Time.get_ticks_msec() - _cover_drawn >= 250:
		RenderingServer.force_draw(true, 0.0)
		_cover_drawn = Time.get_ticks_msec()


func _begin_garden(slot: int, choices: Dictionary, expected: Dictionary) -> void:
	# Recheck after the loading frames. Another tab could have claimed
	# this slot while the child was choosing a name.
	if slot > 0:
		if SaveService.garden_info(slot) != expected:
			title.show()
			_family_gardens()
			return
		SaveService.path = SaveService.garden_path(slot)
	var level := str(choices.get("work_level", ""))
	choices.erase("work_level")
	start_new_game(choices, level)


func start_new_game(choices: Dictionary = {}, level := "") -> void:
	SaveService.new_game()
	# Settings still points at the device on the title screen. Write only to
	# the new garden, after rechecking its slot and before the first day.
	if level in LearningRecord.LEVELS:
		WorldState.set_fact("family.settings.work_level", level)
	if SaveService.active_slot() > 0:
		WorldState.set_fact("family.branch", Crypto.new().generate_random_bytes(12).hex_encode())
	if not choices.is_empty():
		Profile.apply(choices)
	_enter_world()
	Days.start_day(1)
	SaveService.autosave()
	show_caption(tr("Good morning!"), 3.0)


## Any day of the year, for a grown-up (or a small tester who has planted the
## first beans often enough). The garden that is open is saved and put away
## first; the trial garden never writes over it.
func open_trial() -> void:
	var page := preload("res://scripts/ui/trial_panel.gd").new()
	add_overlay(page)
	page.go.connect(start_trial)
	page.show_chapters()


## The same with the Learning Orchard open, from the grown-ups' pages.
func open_orchard_preview() -> void:
	start_trial(TrialGarden.ORCHARD_DAY, false, true)
	while _opening_garden:
		await get_tree().process_frame
	open_orchard()


func start_trial(day: int, after_work := false, orchard := false) -> void:
	var kept := TrialGarden.kept_facts()
	if is_instance_valid(world):
		quit_to_title()
		if is_instance_valid(world):
			return # it could not be saved, and says so
	_with_loading(func() -> void:
		SaveService.path = TrialGarden.path()
		SaveService.new_game()
		TrialGarden.grow(day, after_work, kept)
		if orchard:
			TrialGarden.plan_units()
		if SaveService.save_game():
			continue_game()
		else:
			_warn_save_failed(start_trial.bind(day, after_work, orchard)))


func continue_game() -> bool:
	if not SaveService.load_game():
		var card := ConfirmCard.new()
		_overlay_root.add_child(card)
		card.ask(tr("This garden couldn't open. Your saved garden hasn't been changed. Ask a grown-up for help."), tr("Try again"), tr("Go back"), _with_loading.bind(continue_game))
		return false
	_enter_world()
	if SaturdayPlan.available() and SaturdayPlan.saved().is_empty():
		show_caption(tr("Welcome back! Tap Plan Saturday or go exploring."))
	else:
		show_caption(tr("Welcome back. It's %s.") % Days.weekday_name())
	return true


func _enter_world() -> void:
	if is_instance_valid(title):
		title.queue_free()
	_teardown_world()
	Settings.garden_active = true
	LearningPlan.settle()
	Milestones.settle()
	_apply_theme()
	world = World.new()
	world.name = "World"
	world.build_progress.connect(_on_world_progress)
	add_child(world)
	move_child(world, 0)
	hud = Hud.new()
	_hud_root.add_child(hud)
	_hud_root.add_child(DialogueBox.new())
	GameState.reset(GameState.Mode.EXPLORE)
	_garden_path = SaveService.path
	_play_seconds = 0.0
	_rest_reminded = false


func _teardown_world() -> void:
	Settings.garden_active = false
	_garden_path = ""
	_checkpoint_pending = false
	if ActivityRunner.is_running():
		ActivityRunner.set_aside()
	if Dialogue.is_active():
		Dialogue.end()
	for c in _hud_root.get_children() if _hud_root else []:
		c.queue_free()
	if is_instance_valid(world):
		# Pausing at bedtime or while fishing can leave a full-screen card
		# or a button tied to this world. Never carry it into the next one.
		for c in _overlay_root.get_children():
			c.queue_free()
		CameraRig.set_see_through(true)
		remove_child(world)
		world.free()
	world = null
	music.seated = false
	_stand_button = null
	hud = null
	_talk_target = null
	_activity_focus = null
	_activity_yaw = 0.0


func _warn_save_failed(retry: Callable) -> void:
	if is_instance_valid(_save_problem) and not _save_problem.is_queued_for_deletion():
		return
	_save_problem = ConfirmCard.new()
	_overlay_root.add_child(_save_problem)
	var reason := tr("We couldn't save your garden. Ask a grown-up to check for space on this device.")
	if SaveService.changed_elsewhere:
		reason = tr("This garden changed in another tab. Ask a grown-up to return to that tab. Changes here cannot be saved.")
	_save_problem.ask(reason, tr("Try again"), tr("Go back"), retry)


func quit_to_title() -> void:
	if not is_instance_valid(world):
		return
	if not SaveService.save_game():
		_warn_save_failed(quit_to_title)
		return
	show_title()


## Saves (when a garden is open) and closes the game.
func quit_game() -> void:
	if is_instance_valid(_playtime):
		_playtime.flush()
	if is_instance_valid(world) and SaveService.player_provider.is_valid() and not SaveService.save_game():
		_warn_save_failed(quit_game)
		return
	get_tree().quit()


## Whether the game can close itself: on a computer, yes; in a browser tab or
## on a phone or tablet the system closes apps, so there is no button for it.
static func can_close_itself() -> bool:
	return not (OS.has_feature("web") or OS.has_feature("ios") or OS.has_feature("android"))


# --- Requests from the world (via the "main" group) ----------------------------

func request_rest() -> void:
	# The bed reminds the child of anything still waiting today (the letter,
	# or jobs not yet done), but the choice stays theirs: "Keep working" is
	# the answer that starts selected, and "Rest anyway" is still there.
	var question := tr("Rest until morning?")
	var yes := tr("Yes, rest")
	var no := tr("Not yet")
	var next := TodaysWork.next_in(TodaysWork.today())
	if Invitations.has_unread():
		question = tr("Today's letter is still waiting by the door. Rest anyway?")
		yes = tr("Rest anyway")
		no = tr("Read it first")
	elif not next.is_empty():
		question = tr("Still to do today — %s. Rest anyway?") % tr(next.text)
		yes = tr("Rest anyway")
		no = tr("Keep working")
	var c := ConfirmCard.new()
	_overlay_root.add_child(c)
	c.ask(question, yes, no, rest_until_morning)


func rest_until_morning() -> void:
	# A short prayer under the night sky, with the lullaby, before sleep
	# (a grown-up can turn it off in the grown-ups' panel).
	if Settings.get_value("bedtime_prayer"):
		var night := BedtimePanel.new()
		_overlay_root.add_child(night)
		music.play_now("lullaby")
		await night.finished
	GameState.push_mode(GameState.Mode.TRANSITION)
	await _fade_to(1.0)
	Days.end_day()
	world.move_player_to_anchor("home_spawn")
	SaveService.autosave()
	await get_tree().create_timer(0.4).timeout
	await _fade_to(0.0)
	GameState.pop_mode(GameState.Mode.TRANSITION)
	var line := tr("Good morning! It's %s.") % Days.weekday_name()
	if Days.is_sunday():
		line += " " + tr("Sunday is a day of rest. Listen: the chapel bells are ringing.") + " " + tr("After chapel, the neighbours share lunch at the long table in the village square.")
	elif SaturdayPlan.available():
		line += " " + tr("It’s a free day. Tap Plan Saturday to pick a game, or go exploring!")
	# Give the letter the floor. The notes, gifts and new places can be
	# discovered on the way without a second to-do list at wake-up.
	if Invitations.has_unread():
		show_caption(line, 4.0)
		return
	if Days.weekday() not in ["saturday", "sunday"]:
		var hint := world.friendships.morning_line()
		if not hint.is_empty():
			line += " " + hint
	for place in newly_open_places():
		line += " " + tr("Something new: %s is open on the map!") % place
	show_caption(line, 6.0)


## Places in the wider world that opened this morning.
func newly_open_places() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		if not World.is_open(entry) or World.earned_road(entry):
			continue
		for c: Dictionary in entry["open_when"]:
			if int(c.get("day_at_least", -1)) == Days.current_day:
				out.append(tr(str(entry["name"])))
	return out


func open_invitation(invitation_id: String) -> void:
	if invitation_id.is_empty():
		return
	var card := InvitationCard.new()
	_overlay_root.add_child(card)
	card.show_invitation(invitation_id)
	# Keep the first step and the journal together across a browser reload,
	# even if the child has yet to finish an activity or leave the cottage.
	if not Invitations.has_unread() and Journal.has_entry("invitation", invitation_id, Days.current_day):
		SaveService.autosave()


func reread_invitation() -> void:
	var id := Invitations.latest_read()
	if not id.is_empty():
		var card := InvitationCard.new()
		_overlay_root.add_child(card)
		card.show_invitation(id, false)


## A little note from home (LearningPlan.news), tapped in the corner.
func open_home_note() -> void:
	var item := LearningPlan.offer(Days.current_day, TodaysWork.next_in(TodaysWork.today()).is_empty())
	if item.is_empty():
		return
	var card := InvitationCard.new()
	_overlay_root.add_child(card)
	card.show_note(item)
	SaveService.autosave()


## `yaw` (degrees) turns the view of `focus`, for a sign that faces away
## from the south.
func start_activity_here(activity_id: String, focus: Vector3, yaw := 0.0) -> void:
	if not ActivityRunner.can_start(activity_id):
		var def := Content.get_activity(activity_id)
		if def and not def.unavailable_text.is_empty():
			show_caption(tr(def.unavailable_text))
		return
	_activity_focus = focus
	_activity_yaw = yaw
	ActivityRunner.start(activity_id)


## The walking capsule stays beside the furniture. Even an immediate
## browser close saves a safe place to stand, never the bench or table.
func take_seat(seat: Vector3, facing: float, ground: bool, focus: Vector3, distance: float, pitch: float, yaw: float, cutaway: Variant = null, on_stand := Callable()) -> void:
	if not world or not GameState.is_exploring():
		return
	var child := world.player
	child.stop()
	Interaction.clear_focus()
	child.settle_at(seat, facing, ground)
	music.seated = true
	sit_quietly(focus, distance, pitch, yaw, func() -> void:
		music.seated = false
		child.rise()
		if on_stand.is_valid():
			on_stand.call(), cutaway)


func sit_quietly(focus: Vector3, distance := 3.2, pitch := 12.0, yaw := 0.0, on_stand := Callable(), cutaway: Variant = null) -> void:
	# Deliberately unrecorded: quiet time is the child's own.
	GameState.push_mode(GameState.Mode.REFLECTION)
	world.rig.focus_on(focus, distance, pitch, yaw, cutaway)
	var stand := UiStyle.button(tr("Stand up"), false, "up")
	_stand_button = stand
	stand.modulate.a = 0.91
	stand.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stand.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_overlay_root.add_child(stand)
	stand.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	stand.pressed.connect(func() -> void:
		if stand.is_queued_for_deletion() or GameState.mode() != GameState.Mode.REFLECTION:
			return
		_stand_button = null
		stand.queue_free()
		if on_stand.is_valid():
			on_stand.call()
		world.rig.release_focus()
		GameState.pop_mode(GameState.Mode.REFLECTION))
	stand.call_deferred("grab_focus")


## Hide-and-seek: eyes shut while the numbers count up to ten (each with a
## rising note), then `on_done`. The child stays still while counting.
func count_to_ten(on_done: Callable) -> void:
	GameState.push_mode(GameState.Mode.REFLECTION)
	var cover := ColorRect.new()
	cover.color = Color(0.08, 0.06, 0.05, 0.0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(cover)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	cover.add_child(col)
	var eyes := UiStyle.label(tr("Eyes closed! Count to ten..."), "HeadingLabel")
	eyes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyes.add_theme_color_override("font_color", Color("fbf3dc"))
	col.add_child(eyes)
	var number := UiStyle.label("", "TitleLabel")
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_color_override("font_color", Color("ffd86b"))
	number.add_theme_font_size_override("font_size", roundi(150 * UiStyle.text_scale()))
	col.add_child(number)
	var tw := cover.create_tween()
	tw.tween_property(cover, "color:a", 0.9, 0.4)
	const SCALE := [60, 62, 64, 65, 67, 69, 71, 72, 74, 76]
	for n in 10:
		tw.tween_callback(func() -> void:
			number.text = str(n + 1)
			ToyPiano.play_note(get_tree(), SCALE[n], "bells")
			AudioService.narrate(str(n + 1)))
		tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		if on_done.is_valid():
			on_done.call())
	tw.tween_property(cover, "color:a", 0.0, 0.4)
	tw.parallel().tween_property(col, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		cover.queue_free()
		GameState.pop_mode(GameState.Mode.REFLECTION))


## Puts a control over the game (the fishing spot's "Pull it in!" button).
func add_overlay(c: Control) -> void:
	_overlay_root.add_child(c)


func show_caption(text: String, seconds := 4.5) -> void:
	if hud:
		hud.show_caption(text, seconds)


func show_named_caption(text: String, spoken: String, seconds := 4.5) -> void:
	if hud:
		hud.show_named_caption(text, spoken, seconds)


## The chapel library's book shelf.
func open_library() -> void:
	var p := BookPanel.new()
	_overlay_root.add_child(p)
	p.show_shelf()


func open_story_shelf(shelf: String, table: Vector3) -> void:
	var panel := preload("res://scripts/ui/story_shelf.gd").new()
	_overlay_root.add_child(panel)
	panel.browse(shelf, table)


func open_rose_window() -> void:
	var p := preload("res://scripts/ui/rose_window_panel.gd").new()
	_overlay_root.add_child(p)
	p.show_workshop()


func open_garden_window(kind: String, stage: int) -> void:
	if not GameState.is_exploring():
		return
	var view := preload("res://scripts/ui/garden_window.gd").new()
	_overlay_root.add_child(view)
	view.begin(kind, stage, tr(SeedGarden.crop_name(kind)), SeedGarden.icon(kind))


func open_seed_picker(kinds: Array, on_pick: Callable) -> void:
	var p := SeedPickerPanel.new()
	_overlay_root.add_child(p)
	p.show_seeds(kinds, on_pick)


func open_family() -> void:
	var p := preload("res://scripts/ui/family_post.gd").new()
	_overlay_root.add_child(p)
	p.show_family()


func open_family_tree() -> void:
	var p := preload("res://scripts/ui/family_post.gd").new()
	_overlay_root.add_child(p)
	p.show_tree()


func open_saturday() -> void:
	if not GameState.is_exploring() or not SaturdayPlan.available():
		return
	var panel := SaturdayPanel.new()
	_overlay_root.add_child(panel)
	panel.plan()


func open_keyboard() -> void:
	var p := ToyKeyboardPanel.new()
	_overlay_root.add_child(p)
	p.show_keyboard()


func open_dress_up() -> void:
	var p := DressUpPanel.new()
	_overlay_root.add_child(p)
	p.show_peg()


## "My pets", all of them (from the backpack), or the naming page of one (the
## first pat of a new pet).
func open_pets(kind := "") -> void:
	var p := PetCard.new()
	_overlay_root.add_child(p)
	if kind.is_empty():
		p.show_all()
	else:
		p.show_pet(kind)


## Paint a mended pen sign (see PenSign).
func open_sign_paint(sign: PenSign) -> void:
	var p := SignPaintCard.new()
	_overlay_root.add_child(p)
	p.show_sign(sign)


func open_journal() -> void:
	var p := JournalPanel.new()
	_overlay_root.add_child(p)
	p.show_journal(false, {}, true)


## The Learning Orchard, from the tree in the yard, the backpack, a keepsake or
## the grown-ups' page. `at` is a subject, a skill, a story or a lesson to go
## to. Still in preview: nowhere but in the trial garden (orchard_gate.gd).
func open_orchard(at := "") -> void:
	if world == null or not preload("res://scripts/learning/orchard_gate.gd").open():
		return
	Interaction.clear_focus()
	world.player.stop()
	var p := (load("res://scripts/ui/orchard/orchard_page.gd") as GDScript).new() as ModalPanel
	_overlay_root.add_child(p)
	p.show_orchard(at)


## The celebration that waits for the child, opened from the corner.
func open_milestone() -> void:
	var entry := Milestones.waiting()
	if world == null or entry.is_empty():
		return
	var p := (load("res://scripts/ui/milestone_card.gd") as GDScript).new() as ModalPanel
	_overlay_root.add_child(p)
	p.show_for(entry)
	SaveService.autosave()


func open_calendar() -> void:
	var p := CalendarPanel.new()
	_overlay_root.add_child(p)
	p.show_calendar()


func open_map() -> void:
	if Discovery.map_unlocked():
		var p := MapPanel.new()
		_overlay_root.add_child(p)
		p.show_map()


func travel_to(region_id: String) -> void:
	GameState.push_mode(GameState.Mode.TRANSITION)
	await _fade_to(1.0)
	world.travel_to(region_id)
	await _fade_to(0.0)
	GameState.pop_mode(GameState.Mode.TRANSITION)


func return_home() -> void:
	if not is_instance_valid(world) or not GameState.is_exploring():
		return
	world.move_player_to_anchor("home_spawn")
	SaveService.autosave()


func open_pause() -> void:
	var saved := _can_checkpoint() and SaveService.save_game()
	var p := PauseMenu.new()
	_overlay_root.add_child(p)
	p.show_menu(saved)


func open_settings() -> void:
	var p := SettingsPanel.new()
	_overlay_root.add_child(p)
	p.show_settings()


func open_safety() -> void:
	var gate := ParentPanel.new()
	add_overlay(gate)
	gate.show_gate("", show_safety)


func show_safety() -> void:
	var panel := preload("res://scripts/ui/garden_safety.gd").new()
	add_overlay(panel)
	panel.closed.connect(func() -> void:
		if panel.restored and is_instance_valid(title):
			title.queue_free()
			show_title())
	panel.open_garden.connect(func(slot: int) -> void:
		SaveService.path = SaveService.garden_path(slot)
		_with_loading(continue_game))
	panel.show_home()


## A garden can only be brought in from the main menu: save this one, go
## there and open the same page again.
func leave_for_safety() -> void:
	quit_to_title()
	if not is_instance_valid(world):
		show_safety()


func open_parents(family_first := false) -> void:
	var p := ParentPanel.new()
	p.family_first = family_first
	_overlay_root.add_child(p)
	p.show_gate()


func _unhandled_input(event: InputEvent) -> void:
	if world == null or _opening_garden:
		return
	if GameState.mode() == GameState.Mode.REFLECTION and is_instance_valid(_stand_button) and event.is_action_pressed("interact"):
		_stand_button.pressed.emit()
		get_viewport().set_input_as_handled()
		return
	# Pause anywhere outside protected transitions.
	if event.is_action_pressed("pause") and GameState.mode() in [GameState.Mode.EXPLORE, GameState.Mode.ACTIVITY, GameState.Mode.REFLECTION, GameState.Mode.DIALOGUE]:
		open_pause()
		get_viewport().set_input_as_handled()
		return
	if not GameState.is_exploring():
		return
	if event.is_action_pressed("pause"):
		open_pause()
	elif event.is_action_pressed("journal"):
		open_journal()
	elif event.is_action_pressed("map"):
		open_map()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Camera framing for conversations and activities --------------------------

func _on_conversation_started(dialogue_id: String) -> void:
	if world == null or not is_instance_valid(_talk_target):
		return
	var player := world.player
	var actor := _talk_target.get_parent()
	if actor is NPC and actor.dialogue_id == dialogue_id:
		_speaker = actor.model
	elif actor is Wanderer and actor.talk_dialogue_id == dialogue_id:
		_speaker = actor.model as CharacterModel
	var mid := (player.global_position + _talk_target.global_position) / 2.0
	var across := player.global_position - _talk_target.global_position
	across.y = 0.0
	if across.length_squared() > 0.01:
		player.rotation.y = atan2(across.x, across.z)
	var side := 1.0 if across.x >= 0.0 else -1.0
	across *= side
	# Stand square to the pair, even when one started behind the other.
	var yaw := rad_to_deg(atan2(-across.z, across.x))
	if not is_instance_valid(_speaker):
		world.rig.focus_on(mid + Vector3.UP * 0.28, 5.2, 29.0, clampf(yaw, -28, 28), mid + Vector3.UP * 1.5)
		return
	var eyes := _speaker.global_position + Vector3.UP * _speaker.eye_height()
	player.model.look_at_point(eyes)
	player.model.conversation_turn(side * 0.48)
	_speaker.conversation_turn(-side * 0.48)
	# Keep the two faces in the space above the reply card, including when
	# the player approaches at maximum reach on a narrower tablet.
	var viewport := get_viewport().get_visible_rect().size
	var distance := maxf(2.28, (across.length() + 1.04) * viewport.y / viewport.x)
	var face_mid := (eyes + player.global_position + Vector3.UP * player.model.eye_height()) * 0.5
	var aim := face_mid - Vector3.UP * distance * 0.20
	var toward_camera := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	world.rig.focus_on(aim, distance, 11.0, yaw, face_mid + toward_camera * 0.32)


func _on_conversation_ended(_id: String) -> void:
	if is_instance_valid(_speaker):
		_speaker.conversation_turn(0.0)
	_speaker = null
	if world:
		world.player.model.look_at_point(null)
		world.player.model.conversation_turn(0.0)
		if not ActivityRunner.is_running():
			world.rig.release_focus()


func _on_activity_started(_def: ActivityDefinition) -> void:
	if world == null:
		return
	var focus: Vector3 = _activity_focus if _activity_focus != null else world.player.global_position + Vector3(0, 0.5, 0)
	if _activity_focus == null and is_instance_valid(_talk_target):
		# Started from conversation: frame the interactable nearest the speaker (e.g. the bean row).
		focus = _nearest_focus_point()
	world.rig.focus_on(focus, 4.0, 60.0, _activity_yaw)
	_activity_focus = focus


func _on_activity_finished(def: ActivityDefinition, completed: bool) -> void:
	if world == null or _garden_path.is_empty():
		return
	# A solid sign the work is finished (practical work only: stories and
	# prayers are not "done").
	if completed and not def.ends_quietly():
		DoneSeal.show_for(_overlay_root, tr(def.title))
	if completed and _activity_focus != null and not Settings.get_value("reduced_motion"):
		# Briefly reveal the child's work. The seal stays as they walk away.
		GameState.push_mode(GameState.Mode.TRANSITION)
		world.rig.focus_on(_activity_focus, 6.0, 48.0, _activity_yaw)
		var original := world
		await get_tree().create_timer(2.2 if def.is_reflection() else 1.0).timeout
		if not is_instance_valid(original) or world != original:
			return
		GameState.pop_mode(GameState.Mode.TRANSITION)
	if world:
		world.rig.release_focus()
	_activity_focus = null
	_activity_yaw = 0.0
	if hud:
		hud.refresh() # says "Today's work is done!" if that was the last job
	# The at-home idea is kept in the journal for a grown-up, not shown here: in
	# the moment it read like a new task ("set the table" right after setting it).


func _on_practice_finished(def: ActivityDefinition, completed: bool) -> void:
	if world == null:
		return
	if completed and not def.ends_quietly():
		DoneSeal.show_for(_overlay_root, tr(def.title), def)
	world.rig.release_focus()
	_activity_focus = null
	_activity_yaw = 0.0


func _nearest_focus_point() -> Vector3:
	var best := world.player.global_position
	var best_d := INF
	for node in get_tree().get_nodes_in_group("activity_focus"):
		var d: float = node.global_position.distance_to(world.player.global_position)
		if d < best_d:
			best_d = d
			best = node.global_position
	return best


# --- Fades and gentle rest reminder ---------------------------------------------

func _fade_to(alpha: float) -> void:
	var seconds := 0.05 if Settings.get_value("reduced_motion") else 0.6
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, seconds)
	await t.finished


func _process(delta: float) -> void:
	if world == null or _opening_garden or get_tree().paused:
		return
	# Include active work in the family timer, but wait for a natural pause
	# in the work, story or conversation before showing the reminder.
	if GameState.mode() in [GameState.Mode.MENU, GameState.Mode.TRANSITION]:
		return
	_play_seconds += delta
	if not GameState.is_exploring():
		return
	_save_walk(delta)
	var minutes := int(Settings.get_value("session_minutes"))
	if minutes > 0 and not _rest_reminded and _play_seconds >= minutes * 60.0:
		_rest_reminded = true
		if preload("res://scripts/family_controls/playtime_limit.gd").covers_rest_reminder(minutes):
			return
		var c := ConfirmCard.new()
		_overlay_root.add_child(c)
		c.ask(tr("Good work today! Time to rest your eyes and play outside."), tr("Save and rest"), tr("Keep playing"), quit_to_title)
