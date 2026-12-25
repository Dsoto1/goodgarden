extends Node
## A development preview of the Garden of the Resurrection, with a small panel
## for its light, its stone and its camera pictures. NEVER part of the game: the
## `tools` folder is left out of every build.
##
##   godot --path . res://tools/resurrection_preview.tscn
##   godot --path . res://tools/resurrection_preview.tscn -- --inside --state=before_dawn
##
## Starts a scratch garden in a save of its own (nobody's real garden is read or
## written) and puts the child before the opening behind the chapel library.
## Keys: P hides the panel; 1-5 the light; Space the stone.

const Gate := preload("res://scripts/world/resurrection/resurrection_gate.gd")
const Garden := preload("res://scripts/world/resurrection/resurrection_garden.gd")
const Light := preload("res://scripts/world/resurrection/easter_light.gd")

var main: Main
var gate: Gate
var panel: PanelContainer
var _share: HSlider
var _words: Label


func _ready() -> void:
	Settings.persist = false
	Settings.set_value("bedtime_prayer", false)
	SaveService.path = "user://resurrection_preview/save.json"
	SaveService.delete_save()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	main.start_new_game()
	while main.world == null or main.world.weather == null:
		await get_tree().process_frame
	for i in 5:
		await get_tree().process_frame
	gate = Gate.new()
	gate.build(main.world)
	main.world.player.teleport(Vector3(-32.4, 0, -28.4), PI * 0.4)
	main.world.settle()
	main.world.rig.arrive()
	_panel()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--state="):
			gate.remembered = {"state": arg.substr(8)}
	if "--inside" in OS.get_cmdline_user_args():
		gate.enter()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_P:
		panel.visible = not panel.visible
	elif gate.inside and key.keycode >= KEY_1 and key.keycode <= KEY_5:
		gate.garden.show_state(Light.ORDER[key.keycode - KEY_1], 6.0)
	elif gate.inside and key.keycode == KEY_SPACE:
		_roll()


func _roll() -> void:
	var stone := gate.garden.stone
	if stone.is_moving():
		stone.hold()
	elif stone.share > 0.0 and stone.share < 1.0:
		stone.go_on()
	elif stone.share >= 1.0:
		gate.garden.rest_stone(false)
	else:
		gate.garden.roll_stone_away()


func _panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(12, 96)
	panel.modulate.a = 0.94
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_words = Label.new()
	_words.add_theme_font_size_override("font_size", 13)
	box.add_child(_words)
	_row(box, [["Walk in", func() -> void: gate.enter()], ["Walk out", func() -> void: gate.leave()]])
	for id: String in Light.ORDER:
		_row(box, [[Light.STATES[id].title, _in(func() -> void: gate.garden.show_state(id))], ["slowly", _in(func() -> void: gate.garden.show_state(id, 12.0, true))]])
	_row(box, [["Roll away", _in(func() -> void: gate.garden.roll_stone_away())], ["Hold", _in(func() -> void: gate.garden.stone.hold())], ["Go on", _in(func() -> void: gate.garden.stone.go_on())]])
	_row(box, [["Closed", _in(func() -> void: gate.garden.rest_stone(false))], ["Open", _in(func() -> void: gate.garden.rest_stone(true))], ["Back to rest", _in(func() -> void: gate.garden.stone.settle_back())]])
	_share = HSlider.new()
	_share.max_value = 1.0
	_share.step = 0.001
	_share.custom_minimum_size.x = 220
	_share.value_changed.connect(func(v: float) -> void:
		if gate.inside and not gate.garden.stone.is_moving():
			gate.garden.stone.seek(v))
	box.add_child(_share)
	var shots := OptionButton.new()
	shots.focus_mode = Control.FOCUS_NONE
	shots.add_item("Play camera")
	for shot: String in Garden.SHOTS:
		shots.add_item(shot)
	shots.item_selected.connect(func(i: int) -> void:
		if gate.inside:
			if i == 0:
				gate.garden.release_frame()
			else:
				gate.garden.frame(shots.get_item_text(i)))
	box.add_child(shots)
	var still := CheckBox.new()
	still.text = "Less motion"
	still.focus_mode = Control.FOCUS_NONE
	still.toggled.connect(func(on: bool) -> void: Settings.set_value("reduced_motion", on))
	box.add_child(still)
	_row(box, [["High", _tier.bind("high")], ["Balanced", _tier.bind("medium")], ["Light", _tier.bind("low")]])


func _tier(which: String) -> void:
	Settings.set_value("scenery_quality", which)
	Quality.apply_viewport(get_viewport())


func _in(what: Callable) -> Callable:
	return func() -> void:
		if gate.inside:
			what.call()


func _row(box: Container, buttons: Array) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	for b: Array in buttons:
		var button := Button.new()
		button.text = b[0]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(b[1])
		row.add_child(button)


func _process(_delta: float) -> void:
	if _words == null:
		return
	if not gate.inside:
		_words.text = "Preview only. Walk up to the opening."
		return
	var g := gate.garden
	if g.stone.is_moving():
		_share.set_value_no_signal(g.stone.share)
	_words.text = "%s · stone %s %d%%\n%d fps · %d draws" % [Light.STATES[g.light.state].title, g.stone.Phase.keys()[g.stone.phase].to_lower(), roundi(g.stone.share * 100), Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
